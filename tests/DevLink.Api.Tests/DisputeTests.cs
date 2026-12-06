using System.Net;
using System.Text.Json;
using DataBase.Models;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;

namespace DevLink.Api.Tests
{
    // P15: admin dispute tools on an engagement. Private notes, a message to both parties, recorded decisions,
    // and a record of every admin action.
    public class DisputeTests : IClassFixture<SessionApiFactory>
    {
        private readonly SessionApiFactory _factory;
        private readonly HttpClient _client;

        public DisputeTests(SessionApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        private static async Task<JsonElement> Json(HttpResponseMessage response) =>
            JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;

        private Task<HttpResponseMessage> Send(HttpMethod method, string path, Account? caller, object? body = null) =>
            ReviewTests.Send(_client, method, path, caller, body);

        private async Task<(ReviewTests.Done X, Account Admin)> CaseAsync()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            var admin = await AdminRoutes.AccountAsync(_factory, _client, "Admin");
            return (x, admin);
        }

        private async Task<JsonElement> Case(int id, Account admin)
        {
            var response = await Send(HttpMethod.Get, $"/api/Admin/engagements/{id}/case", admin);
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            return await Json(response);
        }

        private async Task<int> CriterionId(int engagementId, int order)
        {
            var id = 0;
            await _factory.WithDbAsync(async db =>
                id = await db.EngagementCriteria.Where(c => c.EngagementId == engagementId && c.SortOrder == order).Select(c => c.Id).SingleAsync());
            return id;
        }

        [Fact]
        public async Task T_DS_01_only_admins_reach_the_tools()
        {
            var (x, _) = await CaseAsync();
            var routes = new (HttpMethod, string, object?)[]
            {
                (HttpMethod.Get, "case", null),
                (HttpMethod.Post, "notes", new { text = "A note from a party." }),
                (HttpMethod.Post, "message", new { text = "A message from a party." }),
                (HttpMethod.Post, "decisions", new { kind = "ScopeChange", text = "We decided this ourselves." })
            };
            foreach (var (method, tail, body) in routes)
            {
                var path = $"/api/Admin/engagements/{x.EngagementId}/{tail}";
                Assert.Equal(HttpStatusCode.Unauthorized, (await Send(method, path, null, body)).StatusCode);
                foreach (var party in new[] { x.S.Owner, x.S.Programmer, x.S.OtherProgrammer })
                    Assert.Equal(HttpStatusCode.Forbidden, (await Send(method, path, party, body)).StatusCode);
            }

            await _factory.WithDbAsync(async db =>
                Assert.Equal(0, await db.EngagementAdminEntries.CountAsync(a => a.EngagementId == x.EngagementId)));
        }

        [Fact]
        public async Task T_DS_02_notes_stay_private_to_admins()
        {
            var (x, admin) = await CaseAsync();
            var note = "Customer says requirement 2 was never discussed.";
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"/api/Admin/engagements/{x.EngagementId}/notes", admin, new { text = note })).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await Send(HttpMethod.Post, $"/api/Admin/engagements/{x.EngagementId}/notes", admin, new { text = "hi" })).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await Send(HttpMethod.Post, $"/api/Admin/engagements/{x.EngagementId}/notes", admin, new { text = "<b>bold</b> claim" })).StatusCode);

            var entry = (await Case(x.EngagementId, admin)).GetProperty("entries").EnumerateArray().Single();
            Assert.Equal("Note", entry.GetProperty("kind").GetString());
            Assert.Equal(note, entry.GetProperty("text").GetString());
            Assert.Equal(admin.Email, entry.GetProperty("adminEmail").GetString());

            foreach (var party in new[] { x.S.Owner, x.S.Programmer })
            {
                foreach (var path in new[] { $"/api/Engagements/{x.EngagementId}", $"/api/Engagements/{x.EngagementId}/messages", "/api/Notifications" })
                {
                    var text = await (await Send(HttpMethod.Get, path, party)).Content.ReadAsStringAsync();
                    Assert.DoesNotContain("never discussed", text);
                    Assert.DoesNotContain(admin.Email, text);
                }
            }
        }

        [Fact]
        public async Task T_DS_03_a_message_reaches_both_parties_as_from_the_team()
        {
            var (x, admin) = await CaseAsync();
            var sent = await Send(HttpMethod.Post, $"/api/Admin/engagements/{x.EngagementId}/message", admin,
                new { text = "Please both confirm what 'export' means in requirement 3." });
            Assert.Equal(HttpStatusCode.OK, sent.StatusCode);

            foreach (var party in new[] { x.S.Owner, x.S.Programmer })
            {
                var thread = await Json(await Send(HttpMethod.Get, $"/api/Engagements/{x.EngagementId}/messages", party));
                var m = thread.GetProperty("messages").EnumerateArray().Single();
                Assert.True(m.GetProperty("fromTeam").GetBoolean());
                Assert.False(m.GetProperty("mine").GetBoolean());
                var unread = await Json(await Send(HttpMethod.Get, "/api/Engagements/messages/unread", party));
                Assert.Equal(1, unread.GetProperty("total").GetInt32());
            }

            await _factory.WithDbAsync(async db =>
            {
                foreach (var party in new[] { x.S.Owner.Id, x.S.Programmer.Id })
                    Assert.True(await db.Notifications.AnyAsync(n => n.UserId == party && n.ReferenceId == x.EngagementId && n.Title == "Message from the DevLink team"));
                Assert.Equal(AdminEntryKinds.Message, (await db.EngagementAdminEntries.SingleAsync(a => a.EngagementId == x.EngagementId)).Kind);
            });

            // A party's own messages are not marked as from the team.
            await Send(HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/messages", x.S.Owner, new { body = "Export means a CSV file." });
            var own = (await Json(await Send(HttpMethod.Get, $"/api/Engagements/{x.EngagementId}/messages", x.S.Programmer)))
                .GetProperty("messages").EnumerateArray().Last();
            Assert.False(own.GetProperty("fromTeam").GetBoolean());
        }

        [Fact]
        public async Task T_DS_04_a_decision_is_checked_shown_in_the_timeline_and_notified()
        {
            var (x, admin) = await CaseAsync();
            var path = $"/api/Admin/engagements/{x.EngagementId}/decisions";

            Assert.Equal(HttpStatusCode.BadRequest, (await Send(HttpMethod.Post, path, admin, new { kind = "Refund", text = "Give the money back to the customer." })).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await Send(HttpMethod.Post, path, admin, new { kind = "AgreedWording", text = "A weekly summary is a PDF file." })).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await Send(HttpMethod.Post, path, admin, new { kind = "AgreedWording", criterionId = 999999, text = "A weekly summary is a PDF file." })).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await Send(HttpMethod.Post, path, admin, new { kind = "ScopeChange", text = "short" })).StatusCode);

            var third = await CriterionId(x.EngagementId, 3);
            var ok = await Send(HttpMethod.Post, path, admin, new { kind = "agreedwording", criterionId = third, text = "A weekly summary is a PDF file sent by email." });
            Assert.Equal(HttpStatusCode.OK, ok.StatusCode);

            foreach (var party in new[] { x.S.Owner, x.S.Programmer })
            {
                var engagement = await Json(await Send(HttpMethod.Get, $"/api/Engagements/{x.EngagementId}", party));
                var last = engagement.GetProperty("timeline").EnumerateArray().Last();
                Assert.Equal("AdminDecision", last.GetProperty("type").GetString());
                Assert.EndsWith("requirement 3 means \"A weekly summary is a PDF file sent by email.\"", last.GetProperty("message").GetString());
                Assert.Equal("DevLink admin", last.GetProperty("actorName").GetString());
            }

            var entry = (await Case(x.EngagementId, admin)).GetProperty("entries").EnumerateArray().Single();
            Assert.Equal("Decision", entry.GetProperty("kind").GetString());
            Assert.Equal("AgreedWording", entry.GetProperty("decisionKind").GetString());
            Assert.Equal(3, entry.GetProperty("requirement").GetInt32());
            await _factory.WithDbAsync(async db =>
            {
                foreach (var party in new[] { x.S.Owner.Id, x.S.Programmer.Id })
                    Assert.True(await db.Notifications.AnyAsync(n => n.UserId == party && n.ReferenceId == x.EngagementId && n.Title == "Decision recorded"));
                // A recorded decision does not change the engagement's requirements or status.
                var e = await db.Engagements.Include(z => z.Criteria).SingleAsync(z => z.Id == x.EngagementId);
                Assert.Equal(EngagementStatuses.Active, e.Status);
                Assert.DoesNotContain(e.Criteria, c => c.Waived || c.Text.Contains("PDF"));
            });
        }

        [Fact]
        public async Task T_DS_05_a_cancellation_decision_cancels_once_without_a_penalty()
        {
            var (x, admin) = await CaseAsync();
            var path = $"/api/Admin/engagements/{x.EngagementId}/decisions";
            var cancel = await Send(HttpMethod.Post, path, admin, new { kind = "Cancellation", text = "Both parties agreed to stop the work." });
            Assert.Equal(HttpStatusCode.OK, cancel.StatusCode);
            Assert.Equal(HttpStatusCode.Conflict, (await Send(HttpMethod.Post, path, admin, new { kind = "ScopeChange", text = "Add a page with photos." })).StatusCode);
            Assert.Equal(HttpStatusCode.Conflict, (await Send(HttpMethod.Post, $"/api/Admin/engagements/{x.EngagementId}/message", admin, new { text = "Anything else?" })).StatusCode);
            // Notes are still allowed on a closed engagement.
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"/api/Admin/engagements/{x.EngagementId}/notes", admin, new { text = "Closed after a call with both." })).StatusCode);

            await _factory.WithDbAsync(async db =>
            {
                var e = await db.Engagements.SingleAsync(z => z.Id == x.EngagementId);
                Assert.Equal(EngagementStatuses.Cancelled, e.Status);
                Assert.Null(e.CancellationRequestedBy);
            });
            var points = await Json(await Send(HttpMethod.Get, $"/api/ProgrammerProfile/{x.S.Programmer.Id}", x.S.Owner));
            Assert.Equal(0, points.GetProperty("points").GetProperty("breakdown").GetArrayLength());

            var kinds = (await Case(x.EngagementId, admin)).GetProperty("entries").EnumerateArray()
                .Select(e => $"{e.GetProperty("kind").GetString()}/{(e.GetProperty("decisionKind").ValueKind == JsonValueKind.Null ? "-" : e.GetProperty("decisionKind").GetString())}")
                .ToList();
            Assert.Equal(new[] { "Note/-", "Decision/Cancellation" }, kinds);
        }

        [Fact]
        public async Task T_DS_06_every_action_records_who_and_when_and_the_old_admin_cancel_too()
        {
            var (x, admin) = await CaseAsync();
            var other = await AdminRoutes.AccountAsync(_factory, _client, "Admin");
            var before = DateTime.UtcNow.AddSeconds(-5);
            await Send(HttpMethod.Post, $"/api/Admin/engagements/{x.EngagementId}/notes", admin, new { text = "First look at the case." });
            await Send(HttpMethod.Post, $"/api/Admin/engagements/{x.EngagementId}/message", other, new { text = "We are looking at this today." });
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/admin-cancel", other, new { reason = "No answer from either party." })).StatusCode);

            await _factory.WithDbAsync(async db =>
            {
                var rows = await db.EngagementAdminEntries.Where(a => a.EngagementId == x.EngagementId).OrderBy(a => a.Id).ToListAsync();
                Assert.Equal(new[] { admin.Id, other.Id, other.Id }, rows.Select(r => r.AdminId));
                Assert.Equal(new[] { "Note", "Message", "Decision" }, rows.Select(r => r.Kind));
                Assert.All(rows, r => Assert.True(r.CreatedAt >= before && r.CreatedAt <= DateTime.UtcNow.AddSeconds(5)));
            });
        }
    }
}
