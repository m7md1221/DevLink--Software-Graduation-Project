using System.Net;
using System.Text.Json;
using DataBase.Models;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;

namespace DevLink.Api.Tests
{
    public class LowReviewLimitFactory : SessionApiFactory
    {
        protected override IDictionary<string, string?> ExtraSettings => new Dictionary<string, string?>
        {
            ["RateLimits:ReviewWrite:PermitLimit"] = "2"
        };
    }

    // Double-blind reviews of completed engagements, under enforced authorization.
    public class ReviewTests : IClassFixture<SessionApiFactory>
    {
        private readonly SessionApiFactory _factory;
        private readonly HttpClient _client;

        public ReviewTests(SessionApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        internal sealed record Done(WriteScenario S, int EngagementId);

        private static async Task<JsonElement> Json(HttpResponseMessage response) =>
            JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;

        internal static Task<HttpResponseMessage> Send(HttpClient client, HttpMethod method, string path, Account? caller, object? body = null) =>
            WriteRoutes.SendAsync(client, WriteRoutes.Json(method, path, body), caller?.Token);

        // A project, an accepted application and, unless told otherwise, a delivery accepted in full.
        internal static async Task<Done> EngagementAsync(DevLinkApiFactory factory, HttpClient client, bool complete = true)
        {
            var s = await WriteRoutes.ScenarioAsync(factory, client);
            var create = await Send(client, HttpMethod.Post, "/api/Projects", s.Owner, new
            {
                title = "Stock sheet for a bakery",
                problemStatement = "We count flour and sugar on paper and often run out before the supplier comes.",
                budgetMin = 150m,
                budgetMax = 300m,
                deadlineDays = 14,
                criteria = new[] { "Staff can record stock from a phone.", "A low-stock list shows what to order.", "The owner can export a weekly summary." }
            });
            Assert.Equal(HttpStatusCode.OK, create.StatusCode);
            var projectId = (await Json(create)).GetProperty("id").GetInt32();
            int[] ids = Array.Empty<int>();
            await factory.WithDbAsync(async db =>
            {
                (await db.Posts.SingleAsync(p => p.Id == projectId)).Status = "Approved";
                await db.SaveChangesAsync();
                ids = await db.AcceptanceCriteria.Where(c => c.PostId == projectId).OrderBy(c => c.SortOrder).Select(c => c.Id).ToArrayAsync();
            });
            var apply = await Send(client, HttpMethod.Post, $"/api/Posts/{projectId}/apply", s.Programmer, new
            {
                proposal = "I will build the stock form first, then the low-stock list, and test both on a phone before delivery.",
                price = 200m,
                durationDays = 10,
                responses = ids.Select(id => new { criterionId = id, response = "WillMeet" }).ToArray()
            });
            Assert.Equal(HttpStatusCode.OK, apply.StatusCode);
            var applicationId = (await Json(apply)).GetProperty("applicationId").GetInt32();
            var accept = await Send(client, HttpMethod.Post, $"/api/Posts/{projectId}/applications/{applicationId}/accept", s.Owner);
            Assert.Equal(HttpStatusCode.OK, accept.StatusCode);
            var engagementId = (await Json(accept)).GetProperty("engagementId").GetInt32();
            if (!complete) return new Done(s, engagementId);

            int[] criteria = Array.Empty<int>();
            await factory.WithDbAsync(async db =>
                criteria = await db.EngagementCriteria.Where(c => c.EngagementId == engagementId).OrderBy(c => c.SortOrder).Select(c => c.Id).ToArrayAsync());
            var deliver = await Send(client, HttpMethod.Post, $"/api/Engagements/{engagementId}/deliveries", s.Programmer, new
            {
                note = "Everything is on the staging link.",
                items = criteria.Select(id => new { criterionId = id, claim = "Met", evidence = "https://staging.example.test/stock" }).ToArray()
            });
            Assert.Equal(HttpStatusCode.OK, deliver.StatusCode);
            var review = await Send(client, HttpMethod.Post, $"/api/Engagements/{engagementId}/review", s.Owner, new
            {
                items = criteria.Select(id => new { criterionId = id, decision = "Accept" }).ToArray()
            });
            Assert.Equal(HttpStatusCode.OK, review.StatusCode);
            return new Done(s, engagementId);
        }

        private Task<Done> CompletedAsync(bool complete = true) => EngagementAsync(_factory, _client, complete);

        private Task<HttpResponseMessage> Submit(Done x, Account? caller, int? rating = 5, string? comment = "Clear brief and quick answers throughout.") =>
            Send(_client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/reviews", caller, new { rating, comment });

        private async Task<JsonElement> Reviews(Done x, Account caller)
        {
            var response = await Send(_client, HttpMethod.Get, $"/api/Engagements/{x.EngagementId}", caller);
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            return (await Json(response)).GetProperty("reviews");
        }

        private async Task<JsonElement> ProgrammerProfile(Done x, Account viewer)
        {
            var response = await Send(_client, HttpMethod.Get, $"/api/ProgrammerProfile/{x.S.Programmer.Id}", viewer);
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            return (await Json(response)).GetProperty("reviews");
        }

        [Fact]
        public async Task Reviews_stay_hidden_until_both_sides_review_then_show_together()
        {
            var x = await CompletedAsync();

            var first = await Submit(x, x.S.Owner, 4, "Delivered what was agreed, with good notes.");
            Assert.Equal(HttpStatusCode.OK, first.StatusCode);
            Assert.False((await Json(first)).GetProperty("revealed").GetBoolean());

            var mine = await Reviews(x, x.S.Owner);
            Assert.False(mine.GetProperty("revealed").GetBoolean());
            Assert.Equal(4, mine.GetProperty("fromCustomer").GetProperty("rating").GetInt32());
            Assert.Equal(JsonValueKind.Null, mine.GetProperty("fromProgrammer").ValueKind);
            Assert.False(mine.GetProperty("canReview").GetBoolean());

            var theirs = await Reviews(x, x.S.Programmer);
            Assert.Equal(JsonValueKind.Null, theirs.GetProperty("fromCustomer").ValueKind);
            Assert.True(theirs.GetProperty("otherSubmitted").GetBoolean());
            Assert.True(theirs.GetProperty("canReview").GetBoolean());

            // Not on the profile yet: hidden reviews don't count.
            var before = await ProgrammerProfile(x, x.S.Other);
            Assert.Equal(0, before.GetProperty("count").GetInt32());
            Assert.Equal(JsonValueKind.Null, before.GetProperty("average").ValueKind);

            var second = await Submit(x, x.S.Programmer, 5, "Answered every question within a day.");
            Assert.Equal(HttpStatusCode.OK, second.StatusCode);
            Assert.True((await Json(second)).GetProperty("revealed").GetBoolean());

            foreach (var party in new[] { x.S.Owner, x.S.Programmer })
            {
                var both = await Reviews(x, party);
                Assert.True(both.GetProperty("revealed").GetBoolean());
                Assert.Equal(4, both.GetProperty("fromCustomer").GetProperty("rating").GetInt32());
                Assert.Equal(5, both.GetProperty("fromProgrammer").GetProperty("rating").GetInt32());
            }

            var profile = await ProgrammerProfile(x, x.S.Other);
            Assert.Equal(1, profile.GetProperty("count").GetInt32());
            Assert.Equal(4.0, profile.GetProperty("average").GetDouble());
            var shown = Assert.Single(profile.GetProperty("reviews").EnumerateArray());
            Assert.Equal(3, shown.GetProperty("criteriaMet").GetInt32());
            Assert.Equal(3, shown.GetProperty("criteriaTotal").GetInt32());
            Assert.Equal("Owner", shown.GetProperty("reviewerName").GetString());
            Assert.DoesNotContain("@", shown.GetRawText());
        }

        [Fact]
        public async Task The_admin_verification_list_shows_the_rating_from_visible_reviews()
        {
            var x = await CompletedAsync();
            async Task<JsonElement> Row()
            {
                var response = await Send(_client, HttpMethod.Get, "/api/Admin/programmers", x.S.Admin);
                Assert.Equal(HttpStatusCode.OK, response.StatusCode);
                return (await Json(response)).EnumerateArray().Single(p => p.GetProperty("userId").GetInt32() == x.S.Programmer.Id);
            }

            Assert.Equal(HttpStatusCode.OK, (await Submit(x, x.S.Owner, 4)).StatusCode);
            var hidden = await Row();
            Assert.Equal(JsonValueKind.Null, hidden.GetProperty("rating").ValueKind);
            Assert.Equal(0, hidden.GetProperty("ratingCount").GetInt32());

            Assert.Equal(HttpStatusCode.OK, (await Submit(x, x.S.Programmer)).StatusCode);
            var shown = await Row();
            Assert.Equal(4.0, shown.GetProperty("rating").GetDouble());
            Assert.Equal(1, shown.GetProperty("ratingCount").GetInt32());
        }

        [Fact]
        public async Task Each_side_reviews_once()
        {
            var x = await CompletedAsync();
            Assert.Equal(HttpStatusCode.OK, (await Submit(x, x.S.Programmer)).StatusCode);
            Assert.Equal(HttpStatusCode.Conflict, (await Submit(x, x.S.Programmer, 1)).StatusCode);

            await _factory.WithDbAsync(async db =>
                Assert.Equal(1, await db.EngagementReviews.CountAsync(r => r.EngagementId == x.EngagementId)));
        }

        [Fact]
        public async Task An_engagement_that_is_not_completed_cannot_be_reviewed()
        {
            var x = await CompletedAsync(complete: false);
            Assert.Equal(HttpStatusCode.Conflict, (await Submit(x, x.S.Owner)).StatusCode);
            var engagement = await Send(_client, HttpMethod.Get, $"/api/Engagements/{x.EngagementId}", x.S.Owner);
            Assert.Equal(JsonValueKind.Null, (await Json(engagement)).GetProperty("reviews").ValueKind);
        }

        [Fact]
        public async Task Only_the_two_parties_can_review()
        {
            var x = await CompletedAsync();
            Assert.Equal(HttpStatusCode.Unauthorized, (await Submit(x, null)).StatusCode);
            foreach (var outsider in new[] { x.S.Other, x.S.OtherProgrammer, x.S.Admin })
                Assert.Equal(HttpStatusCode.Forbidden, (await Submit(x, outsider)).StatusCode);
            Assert.Equal(HttpStatusCode.NotFound, (await Send(_client, HttpMethod.Post, "/api/Engagements/999999/reviews", x.S.Owner,
                new { rating = 5, comment = "A comment long enough." })).StatusCode);

            await _factory.WithDbAsync(async db =>
                Assert.Equal(0, await db.EngagementReviews.CountAsync(r => r.EngagementId == x.EngagementId)));
        }

        [Theory]
        [InlineData(0, "A fair comment about the work.")]
        [InlineData(6, "A fair comment about the work.")]
        [InlineData(null, "A fair comment about the work.")]
        [InlineData(5, "Too short")]
        [InlineData(5, "Great work <script>alert(1)</script>")]
        [InlineData(5, "Nice <b>bold</b> delivery overall")]
        public async Task Invalid_ratings_comments_and_markup_are_refused(int? rating, string comment)
        {
            var x = await CompletedAsync();
            Assert.Equal(HttpStatusCode.BadRequest, (await Submit(x, x.S.Owner, rating, comment)).StatusCode);
        }

        [Fact]
        public async Task Plain_text_with_angle_brackets_used_as_symbols_is_accepted()
        {
            var x = await CompletedAsync();
            Assert.Equal(HttpStatusCode.OK, (await Submit(x, x.S.Owner, 5, "Load time went from > 3 s to < 1 s, great.")).StatusCode);
        }

        [Fact]
        public async Task After_the_window_a_single_review_shows_and_no_new_review_is_taken()
        {
            var x = await CompletedAsync();
            Assert.Equal(HttpStatusCode.OK, (await Submit(x, x.S.Owner, 3, "Good work, a little late on the second item.")).StatusCode);
            await _factory.WithDbAsync(async db =>
            {
                (await db.Engagements.SingleAsync(e => e.Id == x.EngagementId)).CompletedAt = DateTime.UtcNow.AddDays(-15);
                await db.SaveChangesAsync();
            });

            var theirs = await Reviews(x, x.S.Programmer);
            Assert.True(theirs.GetProperty("revealed").GetBoolean());
            Assert.Equal(3, theirs.GetProperty("fromCustomer").GetProperty("rating").GetInt32());
            Assert.False(theirs.GetProperty("canReview").GetBoolean());
            Assert.Equal(HttpStatusCode.Conflict, (await Submit(x, x.S.Programmer)).StatusCode);

            var profile = await ProgrammerProfile(x, x.S.Other);
            Assert.Equal(1, profile.GetProperty("count").GetInt32());
            Assert.Equal(3.0, profile.GetProperty("average").GetDouble());
        }

        [Fact]
        public async Task My_engagements_flag_a_review_that_is_waiting_for_me()
        {
            var x = await CompletedAsync();
            async Task<JsonElement> Row(Account who)
            {
                var mine = await Json(await Send(_client, HttpMethod.Get, "/api/Engagements/mine", who));
                return mine.GetProperty("engagements").EnumerateArray().Single(e => e.GetProperty("id").GetInt32() == x.EngagementId);
            }

            Assert.True((await Row(x.S.Owner)).GetProperty("reviewPending").GetBoolean());
            Assert.Equal(HttpStatusCode.OK, (await Submit(x, x.S.Owner)).StatusCode);
            Assert.False((await Row(x.S.Owner)).GetProperty("reviewPending").GetBoolean());
            Assert.True((await Row(x.S.Programmer)).GetProperty("reviewPending").GetBoolean());
        }

        [Fact]
        public async Task The_other_side_is_told_without_seeing_the_review()
        {
            var x = await CompletedAsync();
            const string comment = "A distinctive phrase about the delivery.";
            Assert.Equal(HttpStatusCode.OK, (await Submit(x, x.S.Owner, 2, comment)).StatusCode);
            await _factory.WithDbAsync(async db =>
            {
                var notes = await db.Notifications.Where(n => n.UserId == x.S.Programmer.Id && n.ReferenceId == x.EngagementId).ToListAsync();
                Assert.Contains(notes, n => n.Title == "You have a review waiting");
                Assert.DoesNotContain(notes, n => n.Message.Contains(comment) || n.Message.Contains("2"));
                var events = await db.EngagementEvents.Where(e => e.EngagementId == x.EngagementId && e.Type == "Reviewed").ToListAsync();
                Assert.DoesNotContain(events, e => e.Message.Contains(comment));
            });
        }

        [Fact]
        public async Task Applicant_comparison_uses_the_visible_average()
        {
            var x = await CompletedAsync();
            Assert.Equal(HttpStatusCode.OK, (await Submit(x, x.S.Owner, 4, "Delivered what was agreed, with good notes.")).StatusCode);
            Assert.Equal(HttpStatusCode.OK, (await Submit(x, x.S.Programmer, 5, "Answered every question within a day.")).StatusCode);

            var application = await Send(_client, HttpMethod.Get, $"/api/Engagements/{x.EngagementId}", x.S.Owner);
            var projectId = (await Json(application)).GetProperty("projectId").GetInt32();
            var applicants = await Json(await Send(_client, HttpMethod.Get, $"/api/Projects/{projectId}/applicants?sort=rating", x.S.Owner));
            var row = applicants.GetProperty("applicants").EnumerateArray().Single(a => a.GetProperty("programmerId").GetInt32() == x.S.Programmer.Id);
            Assert.Equal(4.0, row.GetProperty("rating").GetDouble());
            Assert.Equal(1, row.GetProperty("ratingCount").GetInt32());

            Dictionary<int, Services.ReviewSummary> summaries = new();
            await _factory.WithDbAsync(async db => summaries = await Services.ReviewService.SummariesAsync(db,
                new[] { x.S.Programmer.Id, x.S.Owner.Id, x.S.OtherProgrammer.Id }, DateTime.UtcNow));
            Assert.Equal(5.0, summaries[x.S.Owner.Id].Average);
            Assert.Null(summaries[x.S.OtherProgrammer.Id].Average);
        }
    }

    public class ReviewRateLimitTests : IClassFixture<LowReviewLimitFactory>
    {
        private readonly LowReviewLimitFactory _factory;

        public ReviewRateLimitTests(LowReviewLimitFactory factory) => _factory = factory;

        [Fact]
        public async Task Review_writes_are_rate_limited()
        {
            var client = _factory.CreateClient();
            var x = await ReviewTests.EngagementAsync(_factory, client);
            var statuses = new List<HttpStatusCode>();
            for (var i = 0; i < 3; i++)
                statuses.Add((await ReviewTests.Send(client, HttpMethod.Post, $"/api/Engagements/{x.EngagementId}/reviews", x.S.Other,
                    new { rating = 5, comment = "A comment long enough." })).StatusCode);
            Assert.Equal(new[] { HttpStatusCode.Forbidden, HttpStatusCode.Forbidden, (HttpStatusCode)429 }, statuses);
        }
    }
}
