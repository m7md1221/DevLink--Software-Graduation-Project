using System.Net;
using System.Net.Http.Json;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;

namespace DevLink.Api.Tests
{
    // ---------------- specialised hosts ----------------

    // Low per-IP request limits (the production defaults are higher; values only need to be reachable in a test).
    public class RateLimitApiFactory : SessionApiFactory
    {
        protected override IDictionary<string, string?> ExtraSettings => new Dictionary<string, string?>
        {
            ["RateLimits:Login:PermitLimit"] = "3",
            ["RateLimits:CodeSend:PermitLimit"] = "2",
            ["RateLimits:CodeVerify:PermitLimit"] = "3",
            ["RateLimits:PasswordSet:PermitLimit"] = "2"
        };
    }

    // The production per-IP failure budget for code verification (20 per rolling hour, C6).
    public class IpFailureApiFactory : SessionApiFactory
    {
        protected override IDictionary<string, string?> ExtraSettings => new Dictionary<string, string?>
        {
            ["Auth:CodeFailuresPerIpPerHour"] = "20"
        };
    }

    // Development + loopback client + the removed M2 switch still set to "false": the most permissive setup the
    // development fallback used to accept. Since M2.13 it must behave exactly like the enforced default.
    public class SwitchOffApiFactory : SessionApiFactory
    {
        protected override string? Environment => "Development";
        protected override string RemoteIp => "127.0.0.1";
        protected override IDictionary<string, string?> ExtraSettings => new Dictionary<string, string?> { ["Auth:EnforceAuthorization"] = "false" };
    }

    // Development on loopback, but the switch is not set (the default): enforced.
    public class DevDefaultApiFactory : SessionApiFactory
    {
        protected override string? Environment => "Development";
        protected override string RemoteIp => "127.0.0.1";
    }

    // ---------------- T-RL-01…04: per-IP request limits ----------------

    public class RateLimitTests : IClassFixture<RateLimitApiFactory>
    {
        private readonly RateLimitApiFactory _factory;
        private readonly HttpClient _client;

        public RateLimitTests(RateLimitApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        private async Task AssertLimited(Func<Task<HttpResponseMessage>> call, int allowed)
        {
            for (var i = 0; i < allowed; i++)
            {
                Assert.NotEqual(HttpStatusCode.TooManyRequests, (await call()).StatusCode);
            }

            var limited = await call();
            Assert.Equal(HttpStatusCode.TooManyRequests, limited.StatusCode);
            Assert.Equal("RATE_LIMITED", await SessionApiFactory.ErrorCode(limited));
            Assert.InRange(int.Parse(limited.Headers.GetValues("Retry-After").Single()), 1, 3600);
        }

        [Fact]
        public async Task T_RL_01_login_is_limited_per_ip_and_audited()
        {
            await AssertLimited(() => SessionApiFactory.LoginAsync(_client, ApiTestHelpers.UniqueEmail("rl"), "Wrong-pass1", "Customer"), 3);

            await _factory.WithDbAsync(async db =>
                Assert.Contains(await db.SecurityEvents.AsNoTracking().Where(e => e.EventType == "Auth.RateLimited").ToListAsync(),
                    e => e.IpPrefix == SessionApiFactory.ClientIpPrefix && e.Details!.Contains("api/Auth/login")));
        }

        [Fact]
        public async Task T_RL_02_code_requests_are_limited_per_ip_across_emails()
        {
            await AssertLimited(() => _client.PostAsJsonAsync("/api/Auth/send-code", new { email = ApiTestHelpers.UniqueEmail("rl-send") }), 2);
        }

        [Fact]
        public async Task T_RL_03_code_verification_is_limited_per_ip()
        {
            await AssertLimited(() => _client.PostAsJsonAsync("/api/Auth/verify-reset-code", new { email = ApiTestHelpers.UniqueEmail("rl-verify"), code = "000000" }), 3);
        }

        [Fact]
        public async Task T_RL_04_signup_and_password_reset_are_limited_per_ip()
        {
            await AssertLimited(() => _client.PostAsJsonAsync("/api/Auth/reset-password", new { email = ApiTestHelpers.UniqueEmail("rl-reset"), newPassword = "Kq7#mzpw-ok" }), 2);
        }
    }

    // ---------------- T-CD-10: per-IP failure budget (C6) ----------------

    public class IpFailureBudgetTests : IClassFixture<IpFailureApiFactory>
    {
        private readonly IpFailureApiFactory _factory;

        public IpFailureBudgetTests(IpFailureApiFactory factory)
        {
            _factory = factory;
        }

        [Fact]
        public async Task T_CD_10_twenty_failures_from_one_ip_block_verification_for_every_email()
        {
            var client = _factory.CreateClient();
            for (var i = 0; i < 20; i++)
            {
                var r = await client.PostAsJsonAsync("/api/Auth/verify-code", new { email = ApiTestHelpers.UniqueEmail("ipfail"), code = "000000" });
                Assert.Equal(HttpStatusCode.BadRequest, r.StatusCode);
            }

            var blocked = await client.PostAsJsonAsync("/api/Auth/verify-code", new { email = ApiTestHelpers.UniqueEmail("ipfail-new"), code = "000000" });
            Assert.Equal(HttpStatusCode.TooManyRequests, blocked.StatusCode);
            Assert.Equal("RATE_LIMITED", await SessionApiFactory.ErrorCode(blocked));

            _factory.Time.Advance(TimeSpan.FromMinutes(61));
            try
            {
                var later = await client.PostAsJsonAsync("/api/Auth/verify-code", new { email = ApiTestHelpers.UniqueEmail("ipfail-later"), code = "000000" });
                Assert.Equal(HttpStatusCode.BadRequest, later.StatusCode);
            }
            finally
            {
                _factory.Time.Advance(TimeSpan.FromMinutes(-61));
            }
        }
    }

    // ---------------- T-SW-07: sign-up / reset always need the proof token from verify-code (M2.13) ----------------

    public class SignupProofTests : IClassFixture<SwitchOffApiFactory>
    {
        private readonly SwitchOffApiFactory _factory;

        public SignupProofTests(SwitchOffApiFactory factory)
        {
            _factory = factory;
        }

        // A verified email, then sign-up without the signupToken that verify-code returned.
        internal static async Task<HttpResponseMessage> SignupWithoutProofAsync(HttpClient client, CapturingEmailSender emails, string email, string password)
        {
            await ApiTestHelpers.VerifyEmailAsync(client, emails, email);
            return await client.PostAsJsonAsync("/api/Auth/signup", new { email, password, userType = "Customer" });
        }

        [Fact]
        public async Task T_SW_07_signup_without_the_proof_token_is_refused_even_with_the_old_switch_off()
        {
            var client = _factory.CreateClient();
            var response = await SignupWithoutProofAsync(client, _factory.Emails, ApiTestHelpers.UniqueEmail("proof-switchoff"), "Kq7#mzpw-ok");

            Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
            Assert.False(response.Headers.Contains("X-DevLink-Auth"));
        }
    }

    public class DevDefaultTests : IClassFixture<DevDefaultApiFactory>
    {
        private readonly DevDefaultApiFactory _factory;

        public DevDefaultTests(DevDefaultApiFactory factory)
        {
            _factory = factory;
        }

        [Fact]
        public async Task T_SW_07_signup_without_the_proof_token_is_refused_in_development_on_loopback()
        {
            var client = _factory.CreateClient();
            var response = await SignupProofTests.SignupWithoutProofAsync(client, _factory.Emails, ApiTestHelpers.UniqueEmail("proof-default"), "Kq7#mzpw-ok");

            Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        }
    }

    // ---------------- T-KEY-01: Security:CodeHmacKey start-up validation ----------------

    public class CodeKeyStartupTests
    {
        [Theory]
        [InlineData(null, "Security:CodeHmacKey is not configured")]
        [InlineData("SET-WITH-DOTNET-USER-SECRETS", "placeholder")]
        [InlineData("not base64 !", "not valid base64")]
        [InlineData("AAAAAAAAAAAAAAAAAAAAAA==", "too short: 16 bytes")]
        public void T_KEY_01_missing_or_weak_code_key_stops_startup_without_revealing_it(string? key, string expected)
        {
            using var factory = new HostOnlyApiFactory(overrides: new Dictionary<string, string?> { ["Security:CodeHmacKey"] = key });

            var failure = factory.StartupFailure();

            Assert.Contains(expected, failure);
            if (key != null) Assert.DoesNotContain(key, failure);
        }
    }
}
