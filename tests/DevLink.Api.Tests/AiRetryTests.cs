using System.Diagnostics;
using System.Net;
using System.Text.Json;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Services.Ai;
using Xunit;

namespace DevLink.Api.Tests
{
    // The real 10 s budget, a short per-attempt cap and a fallback model, so retries can be seen.
    public class AiRetryApiFactory : SessionApiFactory
    {
        public const string Fallback = "test-fallback-model";

        public FakeAiClient Ai { get; } = new();

        protected override IDictionary<string, string?> ExtraSettings => new Dictionary<string, string?>
        {
            ["AI:TimeoutSeconds"] = "10",
            ["AI:AttemptSeconds"] = "2",
            ["AI:FallbackModel"] = Fallback,
            ["AI:CallsPerHour"] = "3"
        };

        protected override void ConfigureWebHost(IWebHostBuilder builder)
        {
            base.ConfigureWebHost(builder);
            builder.ConfigureTestServices(services =>
            {
                services.RemoveAll<IAiClient>();
                services.AddSingleton<IAiClient>(Ai);
            });
        }
    }

    // Temporary model errors (429, 5xx, timeouts, network) are retried inside one user action.
    public class AiRetryTests : IClassFixture<AiRetryApiFactory>
    {
        private const string Idea = "I want customers of my barber shop to book a haircut online instead of calling me all day.";

        private readonly AiRetryApiFactory _factory;
        private readonly HttpClient _client;

        public AiRetryTests(AiRetryApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
            factory.Ai.Reset(_ => AiScopeCoachTests.GoodCoach);
        }

        private async Task<string> Token() => (await AdminRoutes.AccountAsync(_factory, _client, "Customer")).Token;

        private async Task<(HttpStatusCode Status, JsonElement Body)> Coach(string token)
        {
            var response = await WriteRoutes.SendAsync(_client, WriteRoutes.Json(HttpMethod.Post, "/api/Ai/scope-coach", new { idea = Idea, language = "en" }), token);
            return (response.StatusCode, JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement);
        }

        private string?[] Models() => _factory.Ai.Prompts.Select(p => p.Model).ToArray();

        [Theory]
        [InlineData(FakeAiClient.Mode.Busy)]
        [InlineData(FakeAiClient.Mode.Throw)]
        [InlineData(FakeAiClient.Mode.Timeout)]
        public async Task T_AI_R1_one_temporary_error_is_retried_and_the_user_gets_the_answer(FakeAiClient.Mode first)
        {
            _factory.Ai.Script.Enqueue(first);
            var (status, body) = await Coach(await Token());

            Assert.Equal(HttpStatusCode.OK, status);
            Assert.True(body.GetProperty("available").GetBoolean());
            Assert.Equal(new string?[] { null, null }, Models());
        }

        [Fact]
        public async Task T_AI_R2_the_fallback_model_is_used_only_after_the_main_model_fails()
        {
            _factory.Ai.Script.Enqueue(FakeAiClient.Mode.Busy);
            _factory.Ai.Script.Enqueue(FakeAiClient.Mode.Busy);
            var (_, body) = await Coach(await Token());

            Assert.True(body.GetProperty("available").GetBoolean());
            Assert.Equal(new string?[] { null, null, AiRetryApiFactory.Fallback }, Models());
        }

        [Fact]
        public async Task T_AI_R3_when_every_attempt_is_busy_the_answer_says_so_within_the_budget()
        {
            _factory.Ai.Behaviour = FakeAiClient.Mode.Busy;
            var watch = Stopwatch.StartNew();
            var (status, body) = await Coach(await Token());

            Assert.True(watch.Elapsed < TimeSpan.FromSeconds(10));
            Assert.Equal(HttpStatusCode.OK, status);
            Assert.False(body.GetProperty("available").GetBoolean());
            Assert.Equal(AiOutcome.BusyMessage, body.GetProperty("message").GetString());
            Assert.Equal(3, _factory.Ai.Prompts.Count);
        }

        [Fact]
        public async Task T_AI_R4_hung_calls_stop_at_the_ten_second_budget()
        {
            _factory.Ai.Behaviour = FakeAiClient.Mode.Timeout;
            var watch = Stopwatch.StartNew();
            var (_, body) = await Coach(await Token());

            Assert.True(watch.Elapsed < TimeSpan.FromSeconds(10.5), $"took {watch.Elapsed}");
            Assert.Equal(AiOutcome.BusyMessage, body.GetProperty("message").GetString());
        }

        [Theory]
        [InlineData(FakeAiClient.Mode.Fail)]
        public async Task T_AI_R5_permanent_errors_and_bad_replies_are_not_retried(FakeAiClient.Mode mode)
        {
            _factory.Ai.Behaviour = mode;
            var (_, body) = await Coach(await Token());
            Assert.Single(_factory.Ai.Prompts);
            Assert.Equal(AiOutcome.UnavailableMessage, body.GetProperty("message").GetString());

            _factory.Ai.Reset(_ => "not json");
            await Coach(await Token());
            Assert.Single(_factory.Ai.Prompts);
        }

        [Fact]
        public async Task T_AI_R6_a_retried_action_counts_once_against_the_hourly_limit()
        {
            var token = await Token();
            for (var i = 0; i < 3; i++)
            {
                _factory.Ai.Script.Enqueue(FakeAiClient.Mode.Busy);
                var (status, body) = await Coach(token);
                Assert.Equal(HttpStatusCode.OK, status);
                Assert.True(body.GetProperty("available").GetBoolean());
            }
            Assert.Equal(6, _factory.Ai.Prompts.Count);
            Assert.Equal(HttpStatusCode.TooManyRequests, (await Coach(token)).Status);
        }

        [Fact]
        public async Task T_AI_R7_the_log_line_lists_each_attempt_without_content()
        {
            _factory.Ai.Script.Enqueue(FakeAiClient.Mode.Busy);
            _factory.Ai.Script.Enqueue(FakeAiClient.Mode.Busy);
            await Coach(await Token());
            Assert.Contains(_factory.Logs.Entries, e => e.Category == "DevLink.Ai" && e.Message.EndsWith(": busy, busy, fallback ok"));
            Assert.DoesNotContain("barber shop", _factory.Logs.AllText);
        }
    }
}
