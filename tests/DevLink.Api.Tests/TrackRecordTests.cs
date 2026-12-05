using System.Net;
using System.Text.Json;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace DevLink.Api.Tests
{
    // P7.1: a programmer's track record as counts from completed engagements only.
    public class TrackRecordTests : IClassFixture<SessionApiFactory>
    {
        private readonly SessionApiFactory _factory;
        private readonly HttpClient _client;

        public TrackRecordTests(SessionApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        private static async Task<JsonElement> Json(HttpResponseMessage response) =>
            JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;

        private async Task<JsonElement> ProfileRecord(int programmerId, Account caller)
        {
            var response = await ReviewTests.Send(_client, HttpMethod.Get, $"/api/ProgrammerProfile/{programmerId}", caller);
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            return (await Json(response)).GetProperty("trackRecord");
        }

        private static void AssertRecord(JsonElement r, int completed, int firstRound, int onTime, int onTimeOutOf, int accepted)
        {
            Assert.Equal(completed, r.GetProperty("completed").GetInt32());
            Assert.Equal(firstRound, r.GetProperty("firstRound").GetInt32());
            Assert.Equal(onTime, r.GetProperty("onTime").GetInt32());
            Assert.Equal(onTimeOutOf, r.GetProperty("onTimeOutOf").GetInt32());
            Assert.Equal(accepted, r.GetProperty("requirementsAccepted").GetInt32());
        }

        [Fact]
        public async Task T_TR_01_an_engagement_still_in_progress_does_not_count()
        {
            var done = await ReviewTests.EngagementAsync(_factory, _client, complete: false);

            AssertRecord(await ProfileRecord(done.S.Programmer.Id, done.S.Programmer), 0, 0, 0, 0, 0);
        }

        [Fact]
        public async Task T_TR_02_a_first_round_acceptance_before_the_deadline_counts_everywhere()
        {
            var done = await ReviewTests.EngagementAsync(_factory, _client);

            AssertRecord(await ProfileRecord(done.S.Programmer.Id, done.S.Owner), 1, 1, 1, 1, 3);
        }

        [Fact]
        public async Task T_TR_03_a_revision_round_and_a_late_delivery_are_shown_as_such()
        {
            var done = await ReviewTests.EngagementAsync(_factory, _client);
            await _factory.WithDbAsync(async db =>
            {
                var e = await db.Engagements.SingleAsync(x => x.Id == done.EngagementId);
                e.RevisionsUsed = 1;
                var firstDelivery = await db.EngagementDeliveries.Where(d => d.EngagementId == e.Id).MinAsync(d => d.CreatedAt);
                e.DeadlineAt = firstDelivery.AddHours(-1);
                await db.SaveChangesAsync();
            });

            AssertRecord(await ProfileRecord(done.S.Programmer.Id, done.S.Programmer), 1, 0, 0, 1, 3);
        }

        [Fact]
        public async Task T_TR_04_applicant_comparison_and_details_carry_the_record_and_no_email()
        {
            var done = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            var projectId = 0;
            var applicationId = 0;
            await _factory.WithDbAsync(async db =>
            {
                var e = await db.Engagements.SingleAsync(x => x.Id == done.EngagementId);
                projectId = e.PostId;
                applicationId = e.ApplicationId;
            });

            var list = await ReviewTests.Send(_client, HttpMethod.Get, $"/api/Projects/{projectId}/applicants", done.S.Owner);
            Assert.Equal(HttpStatusCode.OK, list.StatusCode);
            var text = await list.Content.ReadAsStringAsync();
            Assert.Contains("\"trackRecord\"", text);
            Assert.DoesNotContain(done.S.Programmer.Email, text);

            var details = await ReviewTests.Send(_client, HttpMethod.Get, $"/api/Projects/{projectId}/applications/{applicationId}", done.S.Owner);
            Assert.Equal(HttpStatusCode.OK, details.StatusCode);
            AssertRecord((await Json(details)).GetProperty("trackRecord"), 0, 0, 0, 0, 0);
        }
    }
}
