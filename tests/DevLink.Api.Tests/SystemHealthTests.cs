using System.Net;
using System.Text.Json;
using DataBase;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Services.Security;

namespace DevLink.Api.Tests
{
    // The admin's system health view (proposal: "comprehensive system monitoring"). Admins only; counts, no identities.
    public class SystemHealthTests : IClassFixture<SessionApiFactory>
    {
        private readonly SessionApiFactory _factory;
        private readonly HttpClient _client;

        public SystemHealthTests(SessionApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        private Task<HttpResponseMessage> Get(Account? caller) => ReviewTests.Send(_client, HttpMethod.Get, "/api/Admin/health", caller);

        private static async Task<JsonElement> Json(HttpResponseMessage response)
        {
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            return JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;
        }

        [Fact]
        public async Task T_SH_01_only_admins_see_health_and_it_holds_no_identities()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            var admin = await AdminRoutes.AccountAsync(_factory, _client, "Admin");

            Assert.Equal(HttpStatusCode.Unauthorized, (await Get(null)).StatusCode);
            foreach (var member in new[] { x.S.Owner, x.S.Programmer })
                Assert.Equal(HttpStatusCode.Forbidden, (await Get(member)).StatusCode);

            await using var live = await HubTestClient.ConnectAsync(_factory, x.S.Owner.Token);
            var raw = await (await Get(admin)).Content.ReadAsStringAsync();
            var health = JsonDocument.Parse(raw).RootElement;

            Assert.True(health.GetProperty("database").GetProperty("ok").GetBoolean());
            Assert.True(health.GetProperty("live").GetProperty("connections").GetInt32() >= 1);
            Assert.True(health.GetProperty("sessions").GetProperty("active").GetInt32() >= 3);
            Assert.True(health.GetProperty("api").GetProperty("uptimeMinutes").GetInt32() >= 0);
            Assert.True(health.GetProperty("email").GetProperty("waiting").GetInt32() >= 0);
            foreach (var key in new[] { "failedLogins", "lockouts", "tokenReuse", "rateLimited", "csrfRejected" })
                Assert.True(health.GetProperty("security24h").GetProperty(key).GetInt32() >= 0);
            Assert.DoesNotContain("@", raw);
        }

        [Fact]
        public async Task Email_shows_as_working_not_configured_or_failing()
        {
            var admin = await AdminRoutes.AccountAsync(_factory, _client, "Admin");
            async Task<string?> Status() => (await Json(await Get(admin))).GetProperty("email").GetProperty("status").GetString();
            try
            {
                Assert.Equal("working", await Status());
                _factory.EmailStatus.State = Services.EmailState.NotConfigured;
                Assert.Equal("notConfigured", await Status());
                _factory.EmailStatus.State = Services.EmailState.Failing;
                Assert.Equal("failing", await Status());

                // The server answers again, but it refused our last email.
                _factory.EmailStatus.State = Services.EmailState.Working;
                _factory.EmailStatus.Report(sent: false);
                Assert.Equal("failing", await Status());
            }
            finally
            {
                _factory.EmailStatus.State = Services.EmailState.Working;
                _factory.EmailStatus.Report(sent: true);
            }
        }

        [Fact]
        public async Task T_SH_02_security_counts_cover_the_last_24_hours_only()
        {
            var admin = await AdminRoutes.AccountAsync(_factory, _client, "Admin");
            var target = await AdminRoutes.AccountAsync(_factory, _client, "Customer");
            var before = (await Json(await Get(admin))).GetProperty("security24h").GetProperty("failedLogins").GetInt32();
            var lockedBefore = (await Json(await Get(admin))).GetProperty("accounts").GetProperty("lockedNow").GetInt32();

            await _factory.WithDbAsync(async db =>
            {
                var now = DateTime.UtcNow;
                db.SecurityEvents.AddRange(
                    new SecurityEvent { OccurredAt = now.AddMinutes(-5), EventType = SecurityEventTypes.LoginFailed, Outcome = SecurityEventOutcome.Failure },
                    new SecurityEvent { OccurredAt = now.AddHours(-23), EventType = SecurityEventTypes.LoginFailed, Outcome = SecurityEventOutcome.Failure },
                    new SecurityEvent { OccurredAt = now.AddHours(-30), EventType = SecurityEventTypes.LoginFailed, Outcome = SecurityEventOutcome.Failure });
                var someone = await db.Users.SingleAsync(u => u.Id == target.Id);
                someone.LockoutEndAt = now.AddMinutes(10);
                await db.SaveChangesAsync();
            });

            var after = await Json(await Get(admin));
            Assert.Equal(before + 2, after.GetProperty("security24h").GetProperty("failedLogins").GetInt32());
            Assert.Equal(lockedBefore + 1, after.GetProperty("accounts").GetProperty("lockedNow").GetInt32());
        }
    }
}
