using System.Net;
using System.Text.Json;
using DataBase.Models;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Services;

namespace DevLink.Api.Tests
{
    // P13: points worked out from real engagement rows, where they are shown, and who may read the rules.
    public class PointsRouteTests : IClassFixture<SessionApiFactory>
    {
        private readonly SessionApiFactory _factory;
        private readonly HttpClient _client;

        public PointsRouteTests(SessionApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        private static async Task<JsonElement> Json(HttpResponseMessage response) =>
            JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;

        private async Task<JsonElement> Points(int programmerId, Account caller)
        {
            var response = await ReviewTests.Send(_client, HttpMethod.Get, $"/api/ProgrammerProfile/{programmerId}", caller);
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            return (await Json(response)).GetProperty("points");
        }

        private static int Line(JsonElement points, string rule) =>
            points.GetProperty("breakdown").EnumerateArray().Where(l => l.GetProperty("rule").GetString() == rule).Select(l => l.GetProperty("points").GetInt32()).SingleOrDefault();

        [Fact]
        public async Task T_PT_01_the_rules_need_a_signed_in_member_and_match_the_server()
        {
            Assert.Equal(HttpStatusCode.Unauthorized, (await ReviewTests.Send(_client, HttpMethod.Get, "/api/Points/rules", null)).StatusCode);
            var s = await WriteRoutes.ScenarioAsync(_factory, _client);
            foreach (var who in new[] { s.Owner, s.Programmer })
            {
                var response = await ReviewTests.Send(_client, HttpMethod.Get, "/api/Points/rules", who);
                Assert.Equal(HttpStatusCode.OK, response.StatusCode);
                var body = await Json(response);
                Assert.Equal(PointsService.Rules.Length, body.GetProperty("rules").GetArrayLength());
                var levels = body.GetProperty("levels").EnumerateArray().ToList();
                Assert.Equal(new[] { "New", "Rising", "Trusted", "Expert" }, levels.Select(l => l.GetProperty("name").GetString()));
                Assert.Equal(99, levels[0].GetProperty("to").GetInt32());
                Assert.Equal(JsonValueKind.Null, levels[3].GetProperty("to").ValueKind);
            }
        }

        [Fact]
        public async Task T_PT_02_a_completed_first_round_on_time_engagement_earns_its_points()
        {
            var done = await ReviewTests.EngagementAsync(_factory, _client);
            var p = await Points(done.S.Programmer.Id, done.S.Owner);

            // 10 completed + 3 requirements x 5 + 20 first round + 15 on time.
            Assert.Equal(60, p.GetProperty("points").GetInt32());
            Assert.Equal("New", p.GetProperty("level").GetString());
            Assert.Equal(40, p.GetProperty("pointsToNext").GetInt32());
            Assert.Equal(15, Line(p, "requirement"));
        }

        [Fact]
        public async Task T_PT_03_a_review_counts_only_once_it_is_visible()
        {
            var done = await ReviewTests.EngagementAsync(_factory, _client);
            var customer = await ReviewTests.Send(_client, HttpMethod.Post, $"/api/Engagements/{done.EngagementId}/reviews", done.S.Owner,
                new { rating = 5, comment = "Clear work and quick answers throughout." });
            Assert.Equal(HttpStatusCode.OK, customer.StatusCode);
            // Only the customer has reviewed: the rating is still hidden, so it must not show through the points.
            Assert.Equal(60, (await Points(done.S.Programmer.Id, done.S.Programmer)).GetProperty("points").GetInt32());

            var programmer = await ReviewTests.Send(_client, HttpMethod.Post, $"/api/Engagements/{done.EngagementId}/reviews", done.S.Programmer,
                new { rating = 4, comment = "A clear brief and fast replies to every question." });
            Assert.Equal(HttpStatusCode.OK, programmer.StatusCode);
            var p = await Points(done.S.Programmer.Id, done.S.Owner);
            Assert.Equal(75, p.GetProperty("points").GetInt32());
            Assert.Equal(PointsService.FiveStarReview, Line(p, "fiveStars"));
        }

        [Fact]
        public async Task T_PT_04_only_a_cancellation_the_programmer_asked_for_costs_points()
        {
            var byProgrammer = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            var byCustomer = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            await _factory.WithDbAsync(async db =>
            {
                foreach (var (done, requester) in new[] { (byProgrammer, byProgrammer.S.Programmer.Id), (byCustomer, byCustomer.S.Owner.Id) })
                {
                    var e = await db.Engagements.SingleAsync(x => x.Id == done.EngagementId);
                    e.Status = EngagementStatuses.Cancelled;
                    e.CancellationRequestedBy = requester;
                    e.CancelledAt = DateTime.UtcNow;
                }
                await db.SaveChangesAsync();
            });

            var penalised = await Points(byProgrammer.S.Programmer.Id, byProgrammer.S.Owner);
            Assert.Equal(PointsService.CancelledByProgrammer, Line(penalised, "cancelled"));
            Assert.Equal(0, penalised.GetProperty("points").GetInt32());  // never below zero

            var untouched = await Points(byCustomer.S.Programmer.Id, byCustomer.S.Owner);
            Assert.Equal(0, untouched.GetProperty("breakdown").GetArrayLength());
        }

        [Fact]
        public async Task T_PT_05_points_are_shown_on_applicants_details_and_the_public_profile_without_emails()
        {
            var done = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            int projectId = 0, applicationId = 0;
            await _factory.WithDbAsync(async db =>
            {
                var e = await db.Engagements.SingleAsync(x => x.Id == done.EngagementId);
                projectId = e.PostId;
                applicationId = e.ApplicationId;
            });

            var list = await ReviewTests.Send(_client, HttpMethod.Get, $"/api/Projects/{projectId}/applicants?sort=points", done.S.Owner);
            Assert.Equal(HttpStatusCode.OK, list.StatusCode);
            var text = await list.Content.ReadAsStringAsync();
            Assert.Contains("\"points\"", text);
            Assert.DoesNotContain(done.S.Programmer.Email, text);
            var row = (await Json(list)).GetProperty("applicants").EnumerateArray().Single();
            Assert.Equal("New", row.GetProperty("points").GetProperty("level").GetString());

            var details = await ReviewTests.Send(_client, HttpMethod.Get, $"/api/Projects/{projectId}/applications/{applicationId}", done.S.Owner);
            Assert.Equal(0, (await Json(details)).GetProperty("points").GetProperty("points").GetInt32());

            var profile = await ReviewTests.Send(_client, HttpMethod.Get, $"/api/Posts/profile/{done.S.Programmer.Id}", done.S.Owner);
            var body = await Json(profile);
            Assert.Equal("New", body.GetProperty("points").GetProperty("level").GetString());
            Assert.Equal(JsonValueKind.Null, body.GetProperty("email").ValueKind);
        }

        [Fact]
        public async Task T_PT_06_clients_cannot_set_points()
        {
            var done = await ReviewTests.EngagementAsync(_factory, _client);
            var path = $"/api/ProgrammerProfile/{done.S.Programmer.Id}";
            var attempt = await WriteRoutes.SendAsync(_client, WriteRoutes.Form(HttpMethod.Put, path, ("Points", "9999"), ("Level", "Expert"), ("City", "Nablus")), done.S.Programmer.Token);
            Assert.Equal(HttpStatusCode.OK, attempt.StatusCode);
            Assert.Equal(60, (await Points(done.S.Programmer.Id, done.S.Programmer)).GetProperty("points").GetInt32());
        }
    }
}
