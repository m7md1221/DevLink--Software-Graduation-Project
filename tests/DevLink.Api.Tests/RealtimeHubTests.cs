using System.Net;
using System.Text.Json;
using DataBase;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace DevLink.Api.Tests
{
    public class LowHubLimitFactory : SessionApiFactory
    {
        protected override IDictionary<string, string?> ExtraSettings => new Dictionary<string, string?>
        {
            ["RateLimits:MessageWrite:PermitLimit"] = "2"
        };
    }

    // P14: the live connection. Who may connect, who receives what, and the same rules as the HTTP message routes.
    public class RealtimeHubTests : IClassFixture<SessionApiFactory>
    {
        private readonly SessionApiFactory _factory;
        private readonly HttpClient _client;

        public RealtimeHubTests(SessionApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        private static string? Error(JsonElement completion) =>
            completion.TryGetProperty("error", out var e) ? e.GetString() : null;

        private static async Task<int> RefusedStatus(Func<Task> connect)
        {
            var ex = await Assert.ThrowsAnyAsync<Exception>(connect);
            var match = System.Text.RegularExpressions.Regex.Match(ex.Message, @"status code: (\d+)");
            Assert.True(match.Success, ex.Message);
            return int.Parse(match.Groups[1].Value);
        }

        [Fact]
        public async Task T_RT_01_connecting_needs_a_valid_token_and_a_listed_origin()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            Assert.Equal(401, await RefusedStatus(() => HubTestClient.ConnectAsync(_factory, null)));
            Assert.Equal(401, await RefusedStatus(() => HubTestClient.ConnectAsync(_factory, x.S.Programmer.Token + "x")));
            Assert.Equal(403, await RefusedStatus(() => HubTestClient.ConnectAsync(_factory, x.S.Programmer.Token, origin: "https://evil.example")));

            await using var fromApp = await HubTestClient.ConnectAsync(_factory, x.S.Programmer.Token);
            await using var fromWeb = await HubTestClient.ConnectAsync(_factory, x.S.Programmer.Token, origin: TestSecuritySettings.Origin);
        }

        [Fact]
        public async Task T_RT_02_the_query_token_works_only_on_the_hub_path()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            var response = await _client.GetAsync($"/api/Engagements/messages/unread?access_token={Uri.EscapeDataString(x.S.Programmer.Token)}");
            Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
        }

        [Fact]
        public async Task T_RT_03_a_message_reaches_both_parties_and_nobody_else()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            await using var customer = await HubTestClient.ConnectAsync(_factory, x.S.Owner.Token);
            await using var programmer = await HubTestClient.ConnectAsync(_factory, x.S.Programmer.Token);
            await using var outsider = await HubTestClient.ConnectAsync(_factory, x.S.OtherProgrammer.Token);

            var sent = await programmer.InvokeAsync("SendMessage", x.EngagementId, "The first screen is ready to test.");
            Assert.Null(Error(sent));
            var id = sent.GetProperty("result").GetProperty("id").GetInt32();

            var toCustomer = await customer.WaitForEventAsync("message", m => m.GetProperty("id").GetInt32() == id);
            var message = toCustomer.GetProperty("arguments")[0];
            Assert.False(message.GetProperty("mine").GetBoolean());
            Assert.Equal(x.EngagementId, message.GetProperty("engagementId").GetInt32());
            Assert.Equal("The first screen is ready to test.", message.GetProperty("body").GetString());
            await customer.WaitForEventAsync("unread");

            var toSender = await programmer.WaitForEventAsync("message", m => m.GetProperty("id").GetInt32() == id);
            Assert.True(toSender.GetProperty("arguments")[0].GetProperty("mine").GetBoolean());

            // A message sent over HTTP is pushed the same way.
            var http = await ReviewTests.Send(_client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/messages", x.S.Owner, new { body = "Thanks, I will try it tonight." });
            Assert.Equal(HttpStatusCode.OK, http.StatusCode);
            await programmer.WaitForEventAsync("message", m => m.GetProperty("body").GetString() == "Thanks, I will try it tonight.");

            await Task.Delay(300);
            Assert.Empty(outsider.Events("message"));
            Assert.Empty(outsider.Events("unread"));
            var text = JsonSerializer.Serialize(customer.Events("message"));
            Assert.DoesNotContain(x.S.Programmer.Email, text);
            Assert.DoesNotContain(x.S.Owner.Email, text);
        }

        [Fact]
        public async Task T_RT_04_only_participants_may_send_or_mark_read()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            await using var outsider = await HubTestClient.ConnectAsync(_factory, x.S.OtherProgrammer.Token);

            Assert.Contains("Only the customer and the programmer", Error(await outsider.InvokeAsync("SendMessage", x.EngagementId, "Hello from someone else.")));
            Assert.Contains("Only the customer and the programmer", Error(await outsider.InvokeAsync("MarkRead", x.EngagementId, 999)));
            Assert.Contains("Engagement not found", Error(await outsider.InvokeAsync("SendMessage", int.MaxValue, "Hello.")));
            await _factory.WithDbAsync(async db =>
                Assert.Equal(0, await db.EngagementMessages.CountAsync(m => m.EngagementId == x.EngagementId)));
        }

        [Fact]
        public async Task T_RT_05_the_same_length_and_plain_text_rules_apply()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            await using var programmer = await HubTestClient.ConnectAsync(_factory, x.S.Programmer.Token);

            Assert.Contains("at most 2000 characters", Error(await programmer.InvokeAsync("SendMessage", x.EngagementId, new string('a', 2001))));
            Assert.Contains("plain text", Error(await programmer.InvokeAsync("SendMessage", x.EngagementId, "<script>alert(1)</script>")));
            Assert.Contains("Write a message first.", Error(await programmer.InvokeAsync("SendMessage", x.EngagementId, "   ")));
            Assert.Null(Error(await programmer.InvokeAsync("SendMessage", x.EngagementId, new string('a', 2000))));
        }

        [Fact]
        public async Task T_RT_06_unknown_methods_are_refused()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            await using var programmer = await HubTestClient.ConnectAsync(_factory, x.S.Programmer.Token);
            Assert.NotNull(Error(await programmer.InvokeAsync("OnConnectedAsync")));
            Assert.NotNull(Error(await programmer.InvokeAsync("Dispose")));
        }

        [Fact]
        public async Task T_RT_07_reading_updates_the_readers_badges_and_a_notification_is_pushed_to_its_user()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client);
            await using var customer = await HubTestClient.ConnectAsync(_factory, x.S.Owner.Token);
            await using var programmer = await HubTestClient.ConnectAsync(_factory, x.S.Programmer.Token);

            var sent = await customer.InvokeAsync("SendMessage", x.EngagementId, "Thank you for the quick work.");
            var id = sent.GetProperty("result").GetProperty("id").GetInt32();
            await programmer.WaitForEventAsync("unread");
            var before = programmer.Events("unread").Count;
            var read = await programmer.InvokeAsync("MarkRead", x.EngagementId, id);
            Assert.Equal(0, read.GetProperty("result").GetProperty("unread").GetInt32());
            for (var i = 0; i < 50 && programmer.Events("unread").Count == before; i++) await Task.Delay(100);
            Assert.True(programmer.Events("unread").Count > before);

            // The customer's review creates a notification for the programmer.
            var review = await ReviewTests.Send(_client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/reviews", x.S.Owner,
                new { rating = 5, comment = "Clear work and quick answers throughout." });
            Assert.Equal(HttpStatusCode.OK, review.StatusCode);
            await programmer.WaitForEventAsync("notification");
            await Task.Delay(300);
            Assert.Empty(customer.Events("notification"));
        }

        [Fact]
        public async Task T_RT_11_support_requests_reach_admins_live_and_replies_reach_the_asker()
        {
            var s = await AdminRoutes.ScenarioAsync(_factory, _client);
            await using var admin = await HubTestClient.ConnectAsync(_factory, s.Admin.Token);
            await using var asker = await HubTestClient.ConnectAsync(_factory, s.Other.Token);
            await using var outsider = await HubTestClient.ConnectAsync(_factory, s.Programmer.Token);

            var sent = await ReviewTests.Send(_client, HttpMethod.Post, "/api/Support", s.Other,
                new { subject = "Cannot upload my logo", message = "The upload button does nothing on my laptop." });
            Assert.Equal(HttpStatusCode.OK, sent.StatusCode);
            var ticketId = JsonDocument.Parse(await sent.Content.ReadAsStringAsync()).RootElement.GetProperty("ticketId").GetInt32();
            await admin.WaitForEventAsync("support");

            var reply = await ReviewTests.Send(_client, HttpMethod.Post, $"/api/Support/{ticketId}/reply", s.Admin,
                new { reply = "Thanks, please try a PNG under 2 MB." });
            Assert.Equal(HttpStatusCode.OK, reply.StatusCode);
            await asker.WaitForEventAsync("support");

            await Task.Delay(300);
            Assert.Empty(outsider.Events("support"));
            // A hint only: the push carries no text, so nothing about the request can leak.
            Assert.All(asker.Events("support"), e => Assert.Equal(0, e.GetProperty("arguments").GetArrayLength()));
        }

        [Fact]
        public async Task T_RT_08_a_suspended_account_is_cut_off_at_its_next_call()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            await using var programmer = await HubTestClient.ConnectAsync(_factory, x.S.Programmer.Token);
            Assert.Null(Error(await programmer.InvokeAsync("SendMessage", x.EngagementId, "Before the suspension.")));

            await _factory.WithDbAsync(async db =>
            {
                (await db.Users.SingleAsync(u => u.Id == x.S.Programmer.Id)).Status = UserStatus.Suspended;
                await db.SaveChangesAsync();
            });
            _factory.Services.GetRequiredService<Services.Auth.SessionStateCache>().Invalidate(x.S.Programmer.Id);

            // The call is refused and the connection closed (the refusal may not arrive before the close).
            Assert.NotNull(Error(await programmer.InvokeAsync("SendMessage", x.EngagementId, "After the suspension.")));
            await programmer.Closed.Task.WaitAsync(TimeSpan.FromSeconds(5));
            await _factory.WithDbAsync(async db =>
                Assert.Equal(1, await db.EngagementMessages.CountAsync(m => m.EngagementId == x.EngagementId)));
            Assert.Equal(403, await RefusedStatus(() => HubTestClient.ConnectAsync(_factory, x.S.Programmer.Token)));
        }

        [Fact]
        public async Task T_RT_09_the_token_never_reaches_the_logs()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            await using (var programmer = await HubTestClient.ConnectAsync(_factory, x.S.Programmer.Token))
            {
                await programmer.InvokeAsync("SendMessage", x.EngagementId, "Checking the logs.");
                await programmer.InvokeAsync("SendMessage", x.EngagementId, new string('b', 2001));
            }

            await RefusedStatus(() => HubTestClient.ConnectAsync(_factory, x.S.Programmer.Token + "broken"));
            var logs = _factory.Logs.AllText;
            Assert.DoesNotContain(x.S.Programmer.Token, logs);
            Assert.DoesNotContain("access_token", logs);
            Assert.DoesNotContain("Checking the logs.", logs);
        }
    }

    public class RealtimeHubLimitTests : IClassFixture<LowHubLimitFactory>
    {
        private readonly LowHubLimitFactory _factory;
        private readonly HttpClient _client;

        public RealtimeHubLimitTests(LowHubLimitFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        [Fact]
        public async Task T_RT_10_hub_sends_use_the_message_write_limit()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            await using var programmer = await HubTestClient.ConnectAsync(_factory, x.S.Programmer.Token);
            for (var i = 0; i < 2; i++)
                Assert.False((await programmer.InvokeAsync("SendMessage", x.EngagementId, $"Message {i}.")).TryGetProperty("error", out _));

            var third = await programmer.InvokeAsync("SendMessage", x.EngagementId, "One too many.");
            Assert.Contains("Too many requests", third.GetProperty("error").GetString());
            await _factory.WithDbAsync(async db =>
                Assert.Equal(2, await db.EngagementMessages.CountAsync(m => m.EngagementId == x.EngagementId)));
        }
    }
}
