using System.Net;
using System.Text.Json;
using DataBase.Models;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Services.Ai;
using Xunit;

namespace DevLink.Api.Tests
{
    // P11.3: AI drafts for scope change requests, and the admin's mediation brief once revision rounds run out.
    public class AiChangeTests : IClassFixture<AiApiFactory>
    {
        private readonly AiApiFactory _factory;
        private readonly HttpClient _client;

        public AiChangeTests(AiApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
            factory.Ai.Reset(_ => AddDraft);
        }

        private const string AddDraft = """
            {"kind":"Add","requirementNumber":0,"text":"The owner can print the weekly summary as a PDF.","reason":"We need a printed copy for the accountant.",
             "extraDays":3,"newAmount":240,"impact":"About three more days and 40 USD more."}
            """;

        private const string Brief = """
            {"summary":"Two revision rounds were used; the customer still finds the low-stock list incomplete.",
             "points":[{"number":2,"customerView":"Items under the minimum are not all shown.","programmerView":"The list follows the minimum set per item.","gap":"Which minimum applies."}],
             "options":["Agree the minimum per item and allow one final fix.","Waive the requirement and close the engagement."]}
            """;

        private static async Task<JsonElement> Json(HttpResponseMessage response) =>
            JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;

        private Task<HttpResponseMessage> Draft(int engagementId, Account? caller, string? idea = "We also need the weekly summary printed for our accountant.") =>
            ReviewTests.Send(_client, HttpMethod.Post, $"/api/Ai/engagements/{engagementId}/change-draft", caller, new { idea, language = "en" });

        private Task<HttpResponseMessage> Mediation(int engagementId, Account? caller) =>
            ReviewTests.Send(_client, HttpMethod.Post, $"/api/Ai/engagements/{engagementId}/mediation-brief", caller, new { });

        private async Task<int[]> Criteria(ReviewTests.Done x)
        {
            int[] ids = Array.Empty<int>();
            await _factory.WithDbAsync(async db =>
                ids = await db.EngagementCriteria.Where(c => c.EngagementId == x.EngagementId).OrderBy(c => c.SortOrder).Select(c => c.Id).ToArrayAsync());
            return ids;
        }

        // Two deliveries, each sent back for one requirement: no revision rounds left.
        private async Task<ReviewTests.Done> OutOfRoundsAsync()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            var ids = await Criteria(x);
            for (var round = 0; round < 2; round++)
            {
                var open = round == 0 ? ids : new[] { ids[1] };
                var deliver = await ReviewTests.Send(_client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/deliveries", x.S.Programmer, new
                {
                    note = "Here is the delivery.",
                    items = open.Select(id => new { criterionId = id, claim = "Met", evidence = "https://staging.example.test/stock" }).ToArray()
                });
                Assert.Equal(HttpStatusCode.OK, deliver.StatusCode);
                var review = await ReviewTests.Send(_client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/review", x.S.Owner, new
                {
                    items = open.Select(id => new { criterionId = id, decision = id == ids[1] ? "Revise" : "Accept", note = id == ids[1] ? "Some low items are missing from the list." : null }).ToArray()
                });
                Assert.Equal(HttpStatusCode.OK, review.StatusCode);
            }
            return x;
        }

        [Fact]
        public async Task T_AI_18_either_party_drafts_a_change_while_work_is_in_progress()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            Assert.Equal(HttpStatusCode.Unauthorized, (await Draft(x.EngagementId, null)).StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden, (await Draft(x.EngagementId, x.S.Admin)).StatusCode);
            foreach (var outsider in new[] { x.S.Other, x.S.OtherProgrammer })
                Assert.Equal(HttpStatusCode.Forbidden, (await Draft(x.EngagementId, outsider)).StatusCode);
            Assert.Equal(HttpStatusCode.NotFound, (await Draft(999999, x.S.Owner)).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await Draft(x.EngagementId, x.S.Owner, "short")).StatusCode);
            Assert.Empty(_factory.Ai.Prompts);

            Assert.Equal(HttpStatusCode.OK, (await Draft(x.EngagementId, x.S.Owner)).StatusCode);
            Assert.Equal(HttpStatusCode.OK, (await Draft(x.EngagementId, x.S.Programmer)).StatusCode);

            var done = await ReviewTests.EngagementAsync(_factory, _client);
            Assert.Equal(HttpStatusCode.Conflict, (await Draft(done.EngagementId, done.S.Owner)).StatusCode);
        }

        [Fact]
        public async Task T_AI_19_a_draft_maps_to_a_requirement_and_proposes_nothing()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            var ids = await Criteria(x);
            _factory.Ai.Reply = _ => """
                {"kind":"Edit","requirementNumber":2,"text":"A low-stock list shows every item under its minimum, with the amount to order.","reason":"The list should say how much to order.",
                 "extraDays":0,"newAmount":0,"impact":"No extra time or cost."}
                """;
            var body = await Json(await Draft(x.EngagementId, x.S.Owner, "the low stock list should also say how much to order"));
            Assert.Equal("AI suggestion", body.GetProperty("label").GetString());
            var s = body.GetProperty("suggestion");
            Assert.Equal("Edit", s.GetProperty("kind").GetString());
            Assert.Equal(ids[1], s.GetProperty("criterionId").GetInt32());
            Assert.Equal(2, s.GetProperty("criterionOrder").GetInt32());
            Assert.Equal(JsonValueKind.Null, s.GetProperty("extraDays").ValueKind);
            Assert.Equal(JsonValueKind.Null, s.GetProperty("newAmount").ValueKind);

            var data = JsonDocument.Parse(Assert.Single(_factory.Ai.Prompts).Data).RootElement;
            Assert.Equal("customer", data.GetProperty("requestedBy").GetString());
            Assert.Equal(3, data.GetProperty("requirements").GetArrayLength());
            Assert.Equal(200m, data.GetProperty("agreedAmountUsd").GetDecimal());
            Assert.DoesNotContain(x.S.Owner.Email, _factory.Ai.Prompts.Single().Data);

            await _factory.WithDbAsync(async db => Assert.Equal(0, await db.EngagementChangeRequests.CountAsync(c => c.EngagementId == x.EngagementId)));
        }

        public static IEnumerable<object[]> BadDrafts => new[]
        {
            new object[] { AddDraft.Replace("\"requirementNumber\":0", "\"requirementNumber\":2") },
            new object[] { AddDraft.Replace("The owner can print the weekly summary as a PDF.", "Print it.") },
            new object[] { AddDraft.Replace("\"kind\":\"Add\"", "\"kind\":\"Edit\"") },
            new object[] { AddDraft.Replace("\"kind\":\"Add\"", "\"kind\":\"Accept\"") },
            new object[] { AddDraft.Replace("\"kind\":\"Add\",\"requirementNumber\":0", "\"kind\":\"Terms\",\"requirementNumber\":0").Replace("\"extraDays\":3,\"newAmount\":240", "\"extraDays\":0,\"newAmount\":0") },
            new object[] { AddDraft.Replace("\"impact\"", "\"send\":true,\"impact\"") }
        };

        [Theory]
        [MemberData(nameof(BadDrafts))]
        public async Task T_AI_20_a_draft_the_proposal_route_would_refuse_is_unavailable(string reply)
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            _factory.Ai.Reply = _ => reply;
            Assert.False((await Json(await Draft(x.EngagementId, x.S.Owner))).GetProperty("available").GetBoolean());
        }

        [Fact]
        public async Task T_AI_20b_an_accepted_requirement_cannot_be_drafted_for_editing()
        {
            var x = await OutOfRoundsAsync();
            var other = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            _factory.Ai.Reply = _ => """
                {"kind":"Remove","requirementNumber":1,"text":"","reason":"Not needed any more.","extraDays":0,"newAmount":0,"impact":"Less work."}
                """;
            // Requirement 1 is accepted on x, so removing it is refused; on a fresh engagement it is allowed.
            Assert.False((await Json(await Draft(x.EngagementId, x.S.Owner))).GetProperty("available").GetBoolean());
            Assert.True((await Json(await Draft(other.EngagementId, other.S.Owner))).GetProperty("available").GetBoolean());
        }

        [Fact]
        public async Task T_AI_21_only_admins_get_a_mediation_brief_and_only_when_rounds_ran_out()
        {
            var fresh = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            _factory.Ai.Reply = _ => Brief;
            Assert.Equal(HttpStatusCode.Conflict, (await Mediation(fresh.EngagementId, fresh.S.Admin)).StatusCode);

            var x = await OutOfRoundsAsync();
            Assert.Equal(HttpStatusCode.Unauthorized, (await Mediation(x.EngagementId, null)).StatusCode);
            foreach (var refused in new[] { x.S.Owner, x.S.Programmer, x.S.Other })
                Assert.Equal(HttpStatusCode.Forbidden, (await Mediation(x.EngagementId, refused)).StatusCode);
            Assert.Equal(HttpStatusCode.NotFound, (await Mediation(999999, x.S.Admin)).StatusCode);
            Assert.Empty(_factory.Ai.Prompts);

            var response = await Mediation(x.EngagementId, x.S.Admin);
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            var s = (await Json(response)).GetProperty("suggestion");
            var point = Assert.Single(s.GetProperty("points").EnumerateArray());
            Assert.Equal((await Criteria(x))[1], point.GetProperty("criterionId").GetInt32());
            Assert.Equal(2, s.GetProperty("options").GetArrayLength());

            var data = JsonDocument.Parse(Assert.Single(_factory.Ai.Prompts).Data).RootElement;
            Assert.Equal(2, data.GetProperty("rounds").GetArrayLength());
            Assert.Equal("Some low items are missing from the list.", data.GetProperty("rounds")[0].GetProperty("items")[1].GetProperty("customerNote").GetString());
            foreach (var who in new[] { x.S.Owner, x.S.Programmer })
                Assert.DoesNotContain(who.Email, _factory.Ai.Prompts.Single().Data);
            Assert.Contains("never suggest refunds", _factory.Ai.Prompts.Single().Instructions);
            Assert.Contains("Write every text value in English", _factory.Ai.Prompts.Single().Instructions);

            await _factory.WithDbAsync(async db =>
            {
                var e = await db.Engagements.SingleAsync(c => c.Id == x.EngagementId);
                Assert.Equal(EngagementStatuses.Active, e.Status);
                Assert.Null(e.CancellationRequestedBy);
            });
        }

        [Fact]
        public async Task T_AI_23_admins_list_engagements_that_ran_out_of_rounds_without_emails()
        {
            var x = await OutOfRoundsAsync();
            var fresh = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            foreach (var refused in new[] { x.S.Owner, x.S.Programmer })
                Assert.Equal(HttpStatusCode.Forbidden, (await ReviewTests.Send(_client, HttpMethod.Get, "/api/Admin/engagements", refused)).StatusCode);

            var response = await ReviewTests.Send(_client, HttpMethod.Get, "/api/Admin/engagements", x.S.Admin);
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            var body = await response.Content.ReadAsStringAsync();
            var ids = JsonDocument.Parse(body).RootElement.GetProperty("engagements").EnumerateArray().Select(e => e.GetProperty("id").GetInt32()).ToList();
            Assert.Contains(x.EngagementId, ids);
            Assert.DoesNotContain(fresh.EngagementId, ids);
            foreach (var who in new[] { x.S.Owner, x.S.Programmer })
                Assert.DoesNotContain(who.Email, body);
        }

        [Fact]
        public async Task T_AI_22_a_brief_with_repeated_points_is_unavailable()
        {
            var x = await OutOfRoundsAsync();
            _factory.Ai.Reply = _ => Brief.Replace("\"points\":[{", "\"points\":[{\"number\":2,\"customerView\":\"a\",\"programmerView\":\"b\",\"gap\":\"c\"},{");
            Assert.False((await Json(await Mediation(x.EngagementId, x.S.Admin))).GetProperty("available").GetBoolean());
        }
    }
}
