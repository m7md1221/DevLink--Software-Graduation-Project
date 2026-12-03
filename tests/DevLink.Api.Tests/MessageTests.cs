using System.Net;
using System.Text.Json;
using DataBase.Models;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;

namespace DevLink.Api.Tests
{
    public class LowMessageLimitFactory : SessionApiFactory
    {
        protected override IDictionary<string, string?> ExtraSettings => new Dictionary<string, string?>
        {
            ["RateLimits:MessageWrite:PermitLimit"] = "3"
        };
    }

    // One plain-text thread per engagement: participants only, polling, unread counts, limits.
    public class MessageTests : IClassFixture<SessionApiFactory>
    {
        private readonly SessionApiFactory _factory;
        private readonly HttpClient _client;

        public MessageTests(SessionApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        private static async Task<JsonElement> Json(HttpResponseMessage response) =>
            JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;

        private Task<ReviewTests.Done> EngagedAsync() => ReviewTests.EngagementAsync(_factory, _client, complete: false);

        private Task<HttpResponseMessage> Post(ReviewTests.Done x, Account? caller, string? body) =>
            ReviewTests.Send(_client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/messages", caller, new { body });

        private Task<HttpResponseMessage> List(ReviewTests.Done x, Account? caller, int? after = null) =>
            ReviewTests.Send(_client, HttpMethod.Get, $"/api/Engagements/{x.EngagementId}/messages{(after is { } a ? $"?after={a}" : "")}", caller);

        private async Task<int> Unread(Account who) =>
            (await Json(await ReviewTests.Send(_client, HttpMethod.Get, "/api/Engagements/messages/unread", who))).GetProperty("total").GetInt32();

        [Fact]
        public async Task The_two_parties_exchange_messages_and_poll_for_new_ones()
        {
            var x = await EngagedAsync();
            var first = await Post(x, x.S.Owner, "  Hi, can you share the staging link?  ");
            Assert.Equal(HttpStatusCode.OK, first.StatusCode);
            var firstId = (await Json(first)).GetProperty("id").GetInt32();
            Assert.Equal("Hi, can you share the staging link?", (await Json(first)).GetProperty("body").GetString());

            var seen = await Json(await List(x, x.S.Programmer));
            var only = Assert.Single(seen.GetProperty("messages").EnumerateArray());
            Assert.False(only.GetProperty("mine").GetBoolean());
            Assert.True(seen.GetProperty("canSend").GetBoolean());

            Assert.Equal(HttpStatusCode.OK, (await Post(x, x.S.Programmer, "Sure, it is on the usual address.")).StatusCode);
            var poll = await Json(await List(x, x.S.Owner, firstId));
            var reply = Assert.Single(poll.GetProperty("messages").EnumerateArray());
            Assert.Equal("Sure, it is on the usual address.", reply.GetProperty("body").GetString());
            Assert.DoesNotContain("@", poll.GetRawText());
        }

        [Fact]
        public async Task Only_participants_read_or_write_the_thread()
        {
            var x = await EngagedAsync();
            Assert.Equal(HttpStatusCode.OK, (await Post(x, x.S.Owner, "Private note for the programmer.")).StatusCode);

            Assert.Equal(HttpStatusCode.Unauthorized, (await List(x, null)).StatusCode);
            Assert.Equal(HttpStatusCode.Unauthorized, (await Post(x, null, "Hello there")).StatusCode);
            foreach (var outsider in new[] { x.S.Other, x.S.OtherProgrammer, x.S.Admin })
            {
                Assert.Equal(HttpStatusCode.Forbidden, (await List(x, outsider)).StatusCode);
                Assert.Equal(HttpStatusCode.Forbidden, (await Post(x, outsider, "Let me in")).StatusCode);
                Assert.Equal(HttpStatusCode.Forbidden, (await ReviewTests.Send(_client, HttpMethod.Post,
                    $"/api/Engagements/{x.EngagementId}/messages/read", outsider, new { lastSeenId = 1 })).StatusCode);
            }
            Assert.Equal(HttpStatusCode.NotFound, (await ReviewTests.Send(_client, HttpMethod.Get, "/api/Engagements/999999/messages", x.S.Owner)).StatusCode);
            Assert.Equal(0, await Unread(x.S.Other));

            await _factory.WithDbAsync(async db =>
                Assert.Equal(1, await db.EngagementMessages.CountAsync(m => m.EngagementId == x.EngagementId)));
        }

        [Theory]
        [InlineData("")]
        [InlineData("   ")]
        [InlineData("<script>alert(1)</script>")]
        [InlineData("Look at <a href=\"https://x.example.test\">this</a>")]
        public async Task Empty_and_markup_messages_are_refused(string body)
        {
            var x = await EngagedAsync();
            Assert.Equal(HttpStatusCode.BadRequest, (await Post(x, x.S.Owner, body)).StatusCode);
        }

        [Fact]
        public async Task Messages_have_a_length_limit()
        {
            var x = await EngagedAsync();
            Assert.Equal(HttpStatusCode.OK, (await Post(x, x.S.Owner, new string('a', 2000))).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await Post(x, x.S.Owner, new string('a', 2001))).StatusCode);
        }

        [Fact]
        public async Task Plain_text_symbols_and_line_breaks_are_kept()
        {
            var x = await EngagedAsync();
            var sent = await Json(await Post(x, x.S.Owner, "Totals: 3 < 5 and 7 > 2\r\nThanks!"));
            Assert.Equal("Totals: 3 < 5 and 7 > 2\nThanks!", sent.GetProperty("body").GetString());
        }

        [Fact]
        public async Task Unread_counts_follow_what_each_side_has_seen()
        {
            var x = await EngagedAsync();
            await Post(x, x.S.Owner, "First question about the form.");
            var second = await Json(await Post(x, x.S.Owner, "Second question about the list."));
            Assert.Equal(2, await Unread(x.S.Programmer));
            Assert.Equal(0, await Unread(x.S.Owner));

            var mine = await Json(await ReviewTests.Send(_client, HttpMethod.Get, "/api/Engagements/mine", x.S.Programmer));
            var row = mine.GetProperty("engagements").EnumerateArray().Single(e => e.GetProperty("id").GetInt32() == x.EngagementId);
            Assert.Equal(2, row.GetProperty("unreadMessages").GetInt32());

            var read = await ReviewTests.Send(_client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/messages/read", x.S.Programmer,
                new { lastSeenId = second.GetProperty("id").GetInt32() });
            Assert.Equal(HttpStatusCode.OK, read.StatusCode);
            Assert.Equal(0, await Unread(x.S.Programmer));

            // A marker past the newest message can't hide the next one.
            await ReviewTests.Send(_client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/messages/read", x.S.Programmer, new { lastSeenId = int.MaxValue });
            await Post(x, x.S.Owner, "Third question, after the marker.");
            Assert.Equal(1, await Unread(x.S.Programmer));
        }

        [Fact]
        public async Task A_cancelled_engagement_keeps_its_history_but_takes_no_new_messages()
        {
            var x = await EngagedAsync();
            await Post(x, x.S.Owner, "Message before cancelling.");
            await _factory.WithDbAsync(async db =>
            {
                (await db.Engagements.SingleAsync(e => e.Id == x.EngagementId)).Status = EngagementStatuses.Cancelled;
                await db.SaveChangesAsync();
            });
            Assert.Equal(HttpStatusCode.Conflict, (await Post(x, x.S.Programmer, "Message after cancelling.")).StatusCode);
            var list = await Json(await List(x, x.S.Programmer));
            Assert.Single(list.GetProperty("messages").EnumerateArray());
            Assert.False(list.GetProperty("canSend").GetBoolean());
        }

        [Fact]
        public async Task Reading_messages_never_conflicts_with_engagement_actions()
        {
            var x = await EngagedAsync();
            byte[] before = Array.Empty<byte>(), after = Array.Empty<byte>();
            await _factory.WithDbAsync(async db => before = (await db.Engagements.AsNoTracking().SingleAsync(e => e.Id == x.EngagementId)).RowVersion);
            var sent = await Json(await Post(x, x.S.Owner, "Does this touch the engagement row?"));
            await ReviewTests.Send(_client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/messages/read", x.S.Programmer,
                new { lastSeenId = sent.GetProperty("id").GetInt32() });
            await _factory.WithDbAsync(async db => after = (await db.Engagements.AsNoTracking().SingleAsync(e => e.Id == x.EngagementId)).RowVersion);
            Assert.Equal(before, after);
        }
    }

    public class MessageRateLimitTests : IClassFixture<LowMessageLimitFactory>
    {
        private readonly LowMessageLimitFactory _factory;

        public MessageRateLimitTests(LowMessageLimitFactory factory) => _factory = factory;

        [Fact]
        public async Task Sending_messages_is_rate_limited()
        {
            var client = _factory.CreateClient();
            var x = await ReviewTests.EngagementAsync(_factory, client, complete: false);
            var statuses = new List<HttpStatusCode>();
            for (var i = 0; i < 4; i++)
                statuses.Add((await ReviewTests.Send(client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/messages", x.S.Owner,
                    new { body = $"Message number {i}" })).StatusCode);
            Assert.Equal(new[] { HttpStatusCode.OK, HttpStatusCode.OK, HttpStatusCode.OK, (HttpStatusCode)429 }, statuses);
            await _factory.WithDbAsync(async db =>
                Assert.Equal(3, await db.EngagementMessages.CountAsync(m => m.EngagementId == x.EngagementId)));
        }
    }
}
