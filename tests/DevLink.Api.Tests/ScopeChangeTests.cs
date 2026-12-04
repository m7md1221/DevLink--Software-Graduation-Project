using System.Net;
using System.Text.Json;
using DataBase.Models;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace DevLink.Api.Tests
{
    public class LowScopeChangeLimitFactory : SessionApiFactory
    {
        protected override IDictionary<string, string?> ExtraSettings => new Dictionary<string, string?>
        {
            ["RateLimits:ScopeChangeWrite:PermitLimit"] = "2"
        };
    }

    // P7.3: scope change requests on an active engagement, agreed by both parties.
    public class ScopeChangeTests : IClassFixture<SessionApiFactory>
    {
        private readonly SessionApiFactory _factory;
        private readonly HttpClient _client;

        public ScopeChangeTests(SessionApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        private static async Task<JsonElement> Json(HttpResponseMessage response) =>
            JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;

        private Task<ReviewTests.Done> EngagedAsync() => ReviewTests.EngagementAsync(_factory, _client, complete: false);

        private Task<HttpResponseMessage> Propose(ReviewTests.Done x, Account? caller, object body) =>
            ReviewTests.Send(_client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/changes", caller, body);

        private Task<HttpResponseMessage> Changes(ReviewTests.Done x, Account? caller) =>
            ReviewTests.Send(_client, HttpMethod.Get, $"/api/Engagements/{x.EngagementId}/changes", caller);

        private Task<HttpResponseMessage> Act(ReviewTests.Done x, int changeId, string action, Account? caller) =>
            ReviewTests.Send(_client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/changes/{changeId}/{action}", caller);

        private async Task<JsonElement> Engagement(ReviewTests.Done x, Account caller) =>
            await Json(await ReviewTests.Send(_client, HttpMethod.Get, $"/api/Engagements/{x.EngagementId}", caller));

        private static object AddRequirement(string text = "Staff can print the stock list as a PDF.") =>
            new { kind = "Add", text, newAmount = 260m, extraDays = 4, reason = "The owner also wants a printed copy for the storeroom." };

        private async Task<int> ProposedId(HttpResponseMessage response)
        {
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            return (await Json(response)).GetProperty("id").GetInt32();
        }

        [Fact]
        public async Task T_SC_01_only_the_two_parties_propose_or_answer_and_admins_only_read()
        {
            var x = await EngagedAsync();
            var id = await ProposedId(await Propose(x, x.S.Programmer, AddRequirement()));

            Assert.Equal(HttpStatusCode.Unauthorized, (await Changes(x, null)).StatusCode);
            Assert.Equal(HttpStatusCode.Unauthorized, (await Propose(x, null, AddRequirement())).StatusCode);
            Assert.Equal(HttpStatusCode.Unauthorized, (await Act(x, id, "accept", null)).StatusCode);
            foreach (var outsider in new[] { x.S.Other, x.S.OtherProgrammer })
            {
                Assert.Equal(HttpStatusCode.Forbidden, (await Changes(x, outsider)).StatusCode);
                Assert.Equal(HttpStatusCode.Forbidden, (await Propose(x, outsider, AddRequirement())).StatusCode);
                foreach (var action in new[] { "accept", "decline", "withdraw" })
                    Assert.Equal(HttpStatusCode.Forbidden, (await Act(x, id, action, outsider)).StatusCode);
            }

            // Admins can read the history but never change the scope.
            Assert.Equal(HttpStatusCode.OK, (await Changes(x, x.S.Admin)).StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden, (await Propose(x, x.S.Admin, AddRequirement())).StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden, (await Act(x, id, "accept", x.S.Admin)).StatusCode);

            Assert.Equal(HttpStatusCode.NotFound, (await ReviewTests.Send(_client, HttpMethod.Get, "/api/Engagements/999999/changes", x.S.Owner)).StatusCode);
            Assert.Equal(HttpStatusCode.NotFound, (await Act(x, 999999, "accept", x.S.Owner)).StatusCode);

            var text = await (await Changes(x, x.S.Owner)).Content.ReadAsStringAsync();
            Assert.DoesNotContain("@", text);
        }

        [Fact]
        public async Task T_SC_02_an_accepted_addition_changes_requirements_amount_and_deadline_and_raises_the_version()
        {
            var x = await EngagedAsync();
            var before = await Engagement(x, x.S.Owner);
            var deadline = before.GetProperty("deadlineAt").GetDateTime();
            Assert.Equal(1, before.GetProperty("scopeVersion").GetInt32());

            var id = await ProposedId(await Propose(x, x.S.Programmer, AddRequirement()));
            var seen = await Json(await Changes(x, x.S.Owner));
            var pending = Assert.Single(seen.GetProperty("changes").EnumerateArray());
            Assert.True(pending.GetProperty("canDecide").GetBoolean());
            Assert.False(seen.GetProperty("canPropose").GetBoolean());

            Assert.Equal(HttpStatusCode.Forbidden, (await Act(x, id, "accept", x.S.Programmer)).StatusCode);
            var accepted = await Act(x, id, "accept", x.S.Owner);
            Assert.Equal(HttpStatusCode.OK, accepted.StatusCode);
            Assert.Equal(2, (await Json(accepted)).GetProperty("scopeVersion").GetInt32());

            var after = await Engagement(x, x.S.Programmer);
            Assert.Equal(2, after.GetProperty("scopeVersion").GetInt32());
            Assert.Equal(4, after.GetProperty("criteria").GetArrayLength());
            Assert.Equal(4, after.GetProperty("criteriaTotal").GetInt32());
            Assert.Equal(260m, after.GetProperty("agreedAmount").GetDecimal());
            Assert.Equal(14, after.GetProperty("durationDays").GetInt32());
            Assert.Equal(deadline.AddDays(4), after.GetProperty("deadlineAt").GetDateTime());
            Assert.Contains(after.GetProperty("timeline").EnumerateArray(), e => e.GetProperty("type").GetString() == "ScopeChanged");

            Assert.Equal(HttpStatusCode.Conflict, (await Act(x, id, "decline", x.S.Owner)).StatusCode);
        }

        [Fact]
        public async Task T_SC_03_one_pending_change_at_a_time_and_only_its_author_withdraws_it()
        {
            var x = await EngagedAsync();
            var id = await ProposedId(await Propose(x, x.S.Owner, new { kind = "Terms", extraDays = 3, reason = "The opening of the shop moved by three days." }));

            Assert.Equal(HttpStatusCode.Conflict, (await Propose(x, x.S.Programmer, AddRequirement())).StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden, (await Act(x, id, "withdraw", x.S.Programmer)).StatusCode);
            Assert.Equal(HttpStatusCode.OK, (await Act(x, id, "withdraw", x.S.Owner)).StatusCode);
            Assert.Equal(HttpStatusCode.Conflict, (await Act(x, id, "accept", x.S.Programmer)).StatusCode);

            await ProposedId(await Propose(x, x.S.Programmer, AddRequirement()));
            Assert.Equal(1, (await Engagement(x, x.S.Owner)).GetProperty("scopeVersion").GetInt32());
        }

        [Fact]
        public async Task T_SC_04_edits_and_removals_keep_the_old_wording_and_delivery_follows_the_new_scope()
        {
            var x = await EngagedAsync();
            var criteria = (await Engagement(x, x.S.Owner)).GetProperty("criteria").EnumerateArray().Select(c => c.GetProperty("id").GetInt32()).ToArray();

            var edit = await ProposedId(await Propose(x, x.S.Owner, new
            {
                kind = "Edit",
                criterionId = criteria[0],
                text = "Staff can record stock from a phone, including the expiry date.",
                reason = "Expiry dates matter for the dairy products."
            }));
            Assert.Equal(HttpStatusCode.OK, (await Act(x, edit, "accept", x.S.Programmer)).StatusCode);

            var remove = await ProposedId(await Propose(x, x.S.Programmer, new { kind = "Remove", criterionId = criteria[2], newAmount = 170m, reason = "The weekly export is no longer needed." }));
            Assert.Equal(HttpStatusCode.OK, (await Act(x, remove, "accept", x.S.Owner)).StatusCode);

            var e = await Engagement(x, x.S.Owner);
            var live = e.GetProperty("criteria").EnumerateArray().ToList();
            Assert.Equal(2, live.Count);
            Assert.Equal("Staff can record stock from a phone, including the expiry date.", live[0].GetProperty("text").GetString());
            Assert.DoesNotContain(live, c => c.GetProperty("id").GetInt32() == criteria[2]);
            Assert.Equal(2, e.GetProperty("criteriaTotal").GetInt32());
            Assert.Equal(3, e.GetProperty("scopeVersion").GetInt32());

            var history = (await Json(await Changes(x, x.S.Programmer))).GetProperty("changes").EnumerateArray().ToList();
            Assert.Equal("Staff can record stock from a phone.", history.Single(h => h.GetProperty("kind").GetString() == "Edit").GetProperty("oldText").GetString());
            Assert.Equal("The owner can export a weekly summary.", history.Single(h => h.GetProperty("kind").GetString() == "Remove").GetProperty("oldText").GetString());

            // A removed requirement is neither asked for nor accepted in a delivery.
            var withRemoved = await ReviewTests.Send(_client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/deliveries", x.S.Programmer, new
            {
                note = "Both requirements are on the staging link.",
                items = criteria.Select(id => new { criterionId = id, claim = "Met", evidence = "https://staging.example.test/stock" }).ToArray()
            });
            Assert.Equal(HttpStatusCode.BadRequest, withRemoved.StatusCode);
            var deliver = await ReviewTests.Send(_client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/deliveries", x.S.Programmer, new
            {
                note = "Both requirements are on the staging link.",
                items = criteria.Take(2).Select(id => new { criterionId = id, claim = "Met", evidence = "https://staging.example.test/stock" }).ToArray()
            });
            Assert.Equal(HttpStatusCode.OK, deliver.StatusCode);
            var review = await ReviewTests.Send(_client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/review", x.S.Owner, new
            {
                items = criteria.Take(2).Select(id => new { criterionId = id, decision = "Accept" }).ToArray()
            });
            Assert.Equal(HttpStatusCode.OK, review.StatusCode);
            var done = await Engagement(x, x.S.Owner);
            Assert.Equal("Completed", done.GetProperty("status").GetString());
            Assert.Equal(2, done.GetProperty("criteriaMet").GetInt32());
        }

        [Fact]
        public async Task T_SC_05_invalid_or_untimely_changes_are_refused()
        {
            var x = await EngagedAsync();
            var criteria = (await Engagement(x, x.S.Owner)).GetProperty("criteria").EnumerateArray().Select(c => c.GetProperty("id").GetInt32()).ToArray();

            Assert.Equal(HttpStatusCode.BadRequest, (await Propose(x, x.S.Owner, new { kind = "Rewrite", reason = "Something else entirely." })).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await Propose(x, x.S.Owner, new { kind = "Add", text = "Staff can print the list.", reason = "ok" })).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await Propose(x, x.S.Owner, new { kind = "Add", text = "<b>Print</b> the stock list", reason = "Printing is needed." })).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await Propose(x, x.S.Owner, new { kind = "Terms", reason = "Nothing actually changes." })).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await Propose(x, x.S.Owner, new { kind = "Terms", newAmount = -5m, reason = "A negative amount." })).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await Propose(x, x.S.Owner, new { kind = "Remove", criterionId = 999999, reason = "Not part of this work." })).StatusCode);

            await _factory.WithDbAsync(async db =>
            {
                (await db.EngagementCriteria.SingleAsync(c => c.Id == criteria[0])).Status = EngagementCriterionStatuses.Accepted;
                await db.SaveChangesAsync();
            });
            Assert.Equal(HttpStatusCode.BadRequest, (await Propose(x, x.S.Owner, new { kind = "Remove", criterionId = criteria[0], reason = "Already done anyway." })).StatusCode);

            await _factory.WithDbAsync(async db =>
            {
                (await db.Engagements.SingleAsync(e => e.Id == x.EngagementId)).Status = EngagementStatuses.Delivered;
                await db.SaveChangesAsync();
            });
            Assert.Equal(HttpStatusCode.Conflict, (await Propose(x, x.S.Owner, AddRequirement())).StatusCode);

            var completed = await ReviewTests.EngagementAsync(_factory, _client);
            Assert.Equal(HttpStatusCode.Conflict, (await Propose(completed, completed.S.Owner, AddRequirement())).StatusCode);
            Assert.False((await Json(await Changes(completed, completed.S.Owner))).GetProperty("canPropose").GetBoolean());
        }

        [Fact]
        public async Task T_SC_06_a_declined_change_leaves_the_scope_as_it_was()
        {
            var x = await EngagedAsync();
            var id = await ProposedId(await Propose(x, x.S.Programmer, AddRequirement()));
            Assert.Equal(HttpStatusCode.OK, (await Act(x, id, "decline", x.S.Owner)).StatusCode);

            var e = await Engagement(x, x.S.Programmer);
            Assert.Equal(1, e.GetProperty("scopeVersion").GetInt32());
            Assert.Equal(3, e.GetProperty("criteria").GetArrayLength());
            Assert.Equal(200m, e.GetProperty("agreedAmount").GetDecimal());
            Assert.Equal("Declined", (await Json(await Changes(x, x.S.Programmer))).GetProperty("changes")[0].GetProperty("status").GetString());
            await _factory.WithDbAsync(async db =>
                Assert.True(await db.Notifications.AnyAsync(n => n.UserId == x.S.Programmer.Id && n.Title == "Scope change declined")));
        }
    }

    public class ScopeChangeLimitTests : IClassFixture<LowScopeChangeLimitFactory>
    {
        private readonly LowScopeChangeLimitFactory _factory;
        private readonly HttpClient _client;

        public ScopeChangeLimitTests(LowScopeChangeLimitFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        [Fact]
        public async Task T_SC_07_proposing_and_answering_changes_is_rate_limited()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            var path = $"/api/Engagements/{x.EngagementId}/changes";
            var body = new { kind = "Terms", extraDays = 2, reason = "Two more days for testing." };

            Assert.Equal(HttpStatusCode.OK, (await ReviewTests.Send(_client, HttpMethod.Post, path, x.S.Owner, body)).StatusCode);
            Assert.Equal(HttpStatusCode.Conflict, (await ReviewTests.Send(_client, HttpMethod.Post, path, x.S.Owner, body)).StatusCode);
            Assert.Equal((HttpStatusCode)429, (await ReviewTests.Send(_client, HttpMethod.Post, path, x.S.Owner, body)).StatusCode);
        }
    }
}
