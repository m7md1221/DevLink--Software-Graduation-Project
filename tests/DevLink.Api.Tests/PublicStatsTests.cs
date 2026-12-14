using System.Net;
using System.Text.Json;
using Controllers;
using DataBase;
using DataBase.Models;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.DependencyInjection;

namespace DevLink.Api.Tests
{
    // Landing page counters: anonymous, counts only, cached.
    public class PublicStatsTests : IClassFixture<SessionApiFactory>
    {
        private readonly SessionApiFactory _factory;
        private readonly HttpClient _client;

        public PublicStatsTests(SessionApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        private void ClearCache() => _factory.Services.GetRequiredService<IMemoryCache>().Remove(PublicController.StatsCacheKey);

        private async Task<JsonElement> GetStats()
        {
            var response = await _client.GetAsync("/api/Public/stats");
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            return JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;
        }

        [Fact]
        public async Task T_PUB_01_stats_are_public_and_match_the_database()
        {
            await WriteRoutes.ScenarioAsync(_factory, _client);
            ClearCache();
            var body = await GetStats();

            int projects = 0, accepted = 0, programmers = 0, completed = 0;
            await _factory.WithDbAsync(async db =>
            {
                projects = await db.Posts.CountAsync(p => !p.IsDeleted && p.Status == "Approved" && p.Title != null);
                accepted = await db.EngagementCriteria.CountAsync(c => c.Status == EngagementCriterionStatuses.Accepted);
                programmers = await db.Users.CountAsync(u => u.UserType == "Programmer" && u.Status == UserStatus.Active);
                completed = await db.Engagements.CountAsync(e => e.Status == EngagementStatuses.Completed);
            });
            Assert.Equal(projects, body.GetProperty("projects").GetInt32());
            Assert.Equal(accepted, body.GetProperty("requirementsAccepted").GetInt32());
            Assert.Equal(programmers, body.GetProperty("programmers").GetInt32());
            Assert.Equal(completed, body.GetProperty("completedEngagements").GetInt32());
            Assert.True(programmers > 0);
        }

        [Fact]
        public async Task T_PUB_02_stats_hold_counts_only()
        {
            ClearCache();
            var body = await GetStats();
            var names = body.EnumerateObject().Select(p => p.Name).OrderBy(n => n).ToArray();
            Assert.Equal(new[] { "completedEngagements", "programmers", "projects", "requirementsAccepted" }, names);
            Assert.All(body.EnumerateObject(), p => Assert.Equal(JsonValueKind.Number, p.Value.ValueKind));
        }

        [Fact]
        public async Task T_PUB_03_a_suspended_programmer_is_not_counted_and_the_answer_is_cached()
        {
            var scenario = await WriteRoutes.ScenarioAsync(_factory, _client);
            ClearCache();
            var before = (await GetStats()).GetProperty("programmers").GetInt32();

            await _factory.WithDbAsync(async db =>
            {
                var user = await db.Users.SingleAsync(u => u.Id == scenario.Programmer.Id);
                user.Status = UserStatus.Suspended;
                await db.SaveChangesAsync();
            });
            // Cached: the change shows only after the cache time.
            Assert.Equal(before, (await GetStats()).GetProperty("programmers").GetInt32());

            ClearCache();
            Assert.Equal(before - 1, (await GetStats()).GetProperty("programmers").GetInt32());

            await _factory.WithDbAsync(async db =>
            {
                (await db.Users.SingleAsync(u => u.Id == scenario.Programmer.Id)).Status = UserStatus.Active;
                await db.SaveChangesAsync();
            });
        }
    }
}
