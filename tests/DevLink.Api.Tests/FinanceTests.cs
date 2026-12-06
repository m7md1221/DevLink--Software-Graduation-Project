using System.Net;
using System.Text.Json;
using DataBase.Models;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;

namespace DevLink.Api.Tests
{
    // P16: reporting on agreed amounts. Admins see platform totals; members see only their own.
    public class FinanceTests : IClassFixture<SessionApiFactory>
    {
        private readonly SessionApiFactory _factory;
        private readonly HttpClient _client;

        public FinanceTests(SessionApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        private static async Task<JsonElement> Json(HttpResponseMessage response)
        {
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            return JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;
        }

        private Task<HttpResponseMessage> Get(string path, Account? caller) => ReviewTests.Send(_client, HttpMethod.Get, path, caller);

        private Task Set(int engagementId, decimal? amount, string? status = null, string domain = "Embedded") =>
            _factory.WithDbAsync(async db =>
            {
                var e = await db.Engagements.Include(x => x.Post).SingleAsync(x => x.Id == engagementId);
                e.AgreedAmount = amount;
                if (status != null) e.Status = status;
                e.Post!.Domain = domain;
                await db.SaveChangesAsync();
            });

        private static decimal Value(JsonElement bucket) => bucket.GetProperty("value").GetDecimal();
        private static int Count(JsonElement bucket) => bucket.GetProperty("count").GetInt32();
        private static JsonElement Domain(JsonElement overview, string d) =>
            overview.GetProperty("byDomain").EnumerateArray().Single(x => x.GetProperty("domain").GetString() == d);
        private static JsonElement ThisMonth(JsonElement overview) => overview.GetProperty("byMonth").EnumerateArray().Last();

        [Fact]
        public async Task T_FN_01_admins_see_platform_figures_and_members_only_their_own()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            var admin = await AdminRoutes.AccountAsync(_factory, _client, "Admin");

            Assert.Equal(HttpStatusCode.Unauthorized, (await Get("/api/Admin/finance", null)).StatusCode);
            foreach (var member in new[] { x.S.Owner, x.S.Programmer })
                Assert.Equal(HttpStatusCode.Forbidden, (await Get("/api/Admin/finance", member)).StatusCode);
            await Json(await Get("/api/Admin/finance", admin));

            Assert.Equal(HttpStatusCode.Unauthorized, (await Get("/api/Engagements/totals", null)).StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden, (await Get("/api/Engagements/totals", admin)).StatusCode);
            await Json(await Get("/api/Engagements/totals", x.S.Owner));
        }

        [Fact]
        public async Task T_FN_02_overview_splits_amounts_by_state_domain_and_month()
        {
            var admin = await AdminRoutes.AccountAsync(_factory, _client, "Admin");
            var before = await Json(await Get("/api/Admin/finance", admin));

            var active = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            var unpriced = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            var completed = await ReviewTests.EngagementAsync(_factory, _client, complete: true);
            var cancelled = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            await Set(active.EngagementId, 1200m);
            await Set(unpriced.EngagementId, null);
            await Set(completed.EngagementId, 300.50m);
            await Set(cancelled.EngagementId, 999m, EngagementStatuses.Cancelled);

            var after = await Json(await Get("/api/Admin/finance", admin));
            Assert.Contains("does not process payments", after.GetProperty("note").GetString());
            Assert.Equal(4, after.GetProperty("engagements").GetInt32() - before.GetProperty("engagements").GetInt32());
            Assert.Equal(1, after.GetProperty("withoutAmount").GetInt32() - before.GetProperty("withoutAmount").GetInt32());

            Assert.Equal(2, Count(after.GetProperty("active")) - Count(before.GetProperty("active")));
            Assert.Equal(1200m, Value(after.GetProperty("active")) - Value(before.GetProperty("active")));
            Assert.Equal(1, Count(after.GetProperty("completed")) - Count(before.GetProperty("completed")));
            Assert.Equal(300.50m, Value(after.GetProperty("completed")) - Value(before.GetProperty("completed")));
            Assert.Equal(999m, Value(after.GetProperty("cancelled")) - Value(before.GetProperty("cancelled")));

            Assert.Equal(2, Count(Domain(after, "Embedded").GetProperty("active")) - Count(Domain(before, "Embedded").GetProperty("active")));
            Assert.Equal(300.50m, Value(Domain(after, "Embedded").GetProperty("completed")) - Value(Domain(before, "Embedded").GetProperty("completed")));
            Assert.Equal(new[] { "Web", "Mobile", "Embedded", "Other" },
                after.GetProperty("byDomain").EnumerateArray().Select(d => d.GetProperty("domain").GetString()));

            // Twelve months, oldest first; the current month gains the three live engagements, not the cancelled one.
            var months = after.GetProperty("byMonth").EnumerateArray().ToList();
            Assert.Equal(12, months.Count);
            Assert.Equal($"{DateTime.UtcNow:yyyy-MM}", months[^1].GetProperty("month").GetString());
            Assert.Equal(3, ThisMonth(after).GetProperty("started").GetInt32() - ThisMonth(before).GetProperty("started").GetInt32());
            Assert.Equal(1500.50m, ThisMonth(after).GetProperty("value").GetDecimal() - ThisMonth(before).GetProperty("value").GetDecimal());
        }

        [Fact]
        public async Task T_FN_03_members_see_only_their_own_totals()
        {
            var first = await ReviewTests.EngagementAsync(_factory, _client, complete: true);
            var second = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            await Set(first.EngagementId, 400m);
            await Set(second.EngagementId, 250m);

            foreach (var party in new[] { first.S.Owner, first.S.Programmer })
            {
                var mine = await Json(await Get("/api/Engagements/totals", party));
                Assert.Equal(1, Count(mine.GetProperty("completed")));
                Assert.Equal(400m, Value(mine.GetProperty("completed")));
                Assert.Equal(400m, mine.GetProperty("averageCompleted").GetDecimal());
                Assert.Equal(0, Count(mine.GetProperty("active")));
                Assert.Contains("does not process payments", mine.GetProperty("note").GetString());
            }

            var other = await Json(await Get("/api/Engagements/totals", second.S.Programmer));
            Assert.Equal(250m, Value(other.GetProperty("active")));
            Assert.Equal(0, Count(other.GetProperty("completed")));
            Assert.Equal(JsonValueKind.Null, other.GetProperty("averageCompleted").ValueKind);

            var outsider = await Json(await Get("/api/Engagements/totals", first.S.OtherProgrammer));
            Assert.Equal(0m, Value(outsider.GetProperty("active")) + Value(outsider.GetProperty("completed")));
        }
    }
}
