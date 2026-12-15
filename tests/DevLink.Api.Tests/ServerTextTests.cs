using System.Net;
using System.Text.Json;
using System.Text.RegularExpressions;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Services;
using Xunit;

namespace DevLink.Api.Tests
{
    // Timeline and notification text follows the reader's language (Accept-Language), including stored rows.
    public class ServerTextTests : IClassFixture<SessionApiFactory>
    {
        private readonly SessionApiFactory _factory;
        private readonly HttpClient _client;

        public ServerTextTests(SessionApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        [Theory]
        [InlineData("Delivery 2 submitted: 1 of 2 requirements marked met.", "أُرسل التسليم 2: عُلِّم 1 من 2 متطلبات كمتحققة.")]
        [InlineData("All requirements accepted. Engagement completed: criteria met 4/5.", "قُبلت كل المتطلبات. اكتمل التعاقد: المعايير المتحققة 4/5.")]
        [InlineData("The customer left a review.", "العميل كتب تقييمه.")]
        [InlineData("Delivery submitted", "تسليم جديد")]
        public void T_TXT_01_known_sentences_are_rendered_in_arabic(string english, string arabic)
        {
            Assert.Equal(arabic, Strip(ServerText.Localize(english, "ar")));
            Assert.Equal(english, ServerText.Localize(english, null));
            Assert.Equal(english, ServerText.Localize(english, "en"));
        }

        [Fact]
        public void T_TXT_02_people_text_stays_as_written_inside_its_own_direction()
        {
            const string english = "The customer proposed a scope change: add a requirement: \"The system sends a reminder; by SMS.\"; amount $420 → $480; 2 more days. Reason: Fewer missed visits.";
            var arabic = ServerText.Localize(english, "ar");

            Assert.StartsWith("العميل اقترح تغيير النطاق: إضافة متطلب: «⁨The system sends a reminder; by SMS.⁩»", arabic);
            Assert.Contains("المبلغ ⁨$420⁩ ← ⁨$480⁩", arabic);
            Assert.Contains("⁨2⁩ أيام إضافية", arabic);
            Assert.EndsWith("السبب: ⁨Fewer missed visits.⁩", arabic);
        }

        [Fact]
        public async Task T_TXT_06_answer_messages_and_readiness_items_follow_the_language()
        {
            var s = await WriteRoutes.ScenarioAsync(_factory, _client);
            var missing = await GetArabicRaw("/api/Engagements/987654", s.Owner);
            Assert.Contains("لم يُعثر على التعاقد", missing);

            var request = WriteRoutes.Json(HttpMethod.Post, "/api/Projects/readiness", new { title = "Site", problemStatement = "Short", criteria = new[] { "Make it fast and modern." } });
            request.Headers.AcceptLanguage.ParseAdd("ar");
            var arabic = JsonDocument.Parse(await (await WriteRoutes.SendAsync(_client, request, s.Owner.Token)).Content.ReadAsStringAsync()).RootElement.GetProperty("readiness");
            var items = arabic.GetProperty("blocking").EnumerateArray().Concat(arabic.GetProperty("warnings").EnumerateArray()).ToList();
            Assert.NotEmpty(items);
            foreach (var item in items) AssertArabic(item.GetProperty("message").GetString()!, "readiness");

            var english = JsonDocument.Parse(await (await Send(HttpMethod.Post, "/api/Projects/readiness", s.Owner, new { title = "Site" })).Content.ReadAsStringAsync()).RootElement;
            Assert.StartsWith("Give the project a title", english.GetProperty("readiness").GetProperty("blocking")[0].GetProperty("message").GetString());
        }

        private async Task<string> GetArabicRaw(string path, Account caller)
        {
            var request = new HttpRequestMessage(HttpMethod.Get, path);
            request.Headers.AcceptLanguage.ParseAdd("ar");
            return await (await WriteRoutes.SendAsync(_client, request, caller.Token)).Content.ReadAsStringAsync();
        }

        // Every answer sentence in the server code has an Arabic entry, except the few only an API client can trigger.
        [Fact]
        public void T_TXT_07_every_server_message_has_an_arabic_entry()
        {
            var root = AppContext.BaseDirectory;
            while (!Directory.Exists(Path.Combine(root, "backend", "Services"))) root = Path.GetDirectoryName(root)!;
            var shapes = new Regex(@"(?:Ok|Invalid|Conflict|Forbidden|NotFound|BadRequest|Problem|EngagementOutcome\([^,]+,|\((?:true|false|PostActionStatus\.\w+),|message =|new\(""[A-Z_]+"", ""[a-zA-Z\[\]{}.]+"",)\s*\(?\s*\$?""([A-Z][^""]{8,})""");
            // Only an API client sending a malformed request, a setup script or a log line can produce these.
            var apiOnly = new[]
            {
                "ProgrammerId is required", "Invalid user id", "Invalid userId", "Use either limit and before", "limit, before, page and pageSize",
                "A non-admin account already uses this email", "Could not find city coordinates", "Failed to fetch weather",
                "Access token lifetime", "You can only view your own weather"
            };
            var missing = new List<string>();
            var seen = 0;
            foreach (var file in Directory.EnumerateFiles(Path.Combine(root, "backend"), "*.cs", SearchOption.AllDirectories))
            {
                if (file.Contains($"{Path.DirectorySeparatorChar}obj{Path.DirectorySeparatorChar}") || file.Contains("ServerText")) continue;
                foreach (Match m in shapes.Matches(File.ReadAllText(file)))
                {
                    seen++;
                    // Interpolated holes become sample values so the sentence can be matched like real output.
                    var sample = Regex.Replace(m.Groups[1].Value, @"\{[^}]+\}", "7");
                    if (apiOnly.Any(sample.StartsWith)) continue;
                    if (ServerText.Localize(sample, "ar") == sample) missing.Add($"{Path.GetFileName(file)}: {m.Groups[1].Value}");
                }
            }
            Assert.True(seen > 150, $"only {seen} messages found; the scan pattern is broken");
            Assert.True(missing.Count == 0, string.Join("\n", missing.Distinct()));
        }

        [Fact]
        public void T_TXT_03_unknown_text_is_returned_unchanged()
        {
            Assert.Equal("Something a person wrote.", ServerText.Localize("Something a person wrote.", "ar"));
            Assert.Equal("", ServerText.Localize(null, "ar"));
        }

        // Any Latin letters left outside the isolated values a person wrote mean an English sentence slipped through.
        private static string Strip(string text) => Regex.Replace(text, "⁨[^⁩]*⁩", m => m.Value.Trim('⁨', '⁩'));

        private static void AssertArabic(string text, string where)
        {
            var outside = Regex.Replace(text, "⁨[^⁩]*⁩", "").Replace("DevLink", "");
            Assert.False(Regex.IsMatch(outside, "[A-Za-z]"), $"{where}: {text}");
        }

        private Task<HttpResponseMessage> Send(HttpMethod method, string path, Account caller, object? body = null) =>
            WriteRoutes.SendAsync(_client, WriteRoutes.Json(method, path, body), caller.Token);

        private async Task<JsonElement> GetArabic(string path, Account caller)
        {
            var request = new HttpRequestMessage(HttpMethod.Get, path);
            request.Headers.AcceptLanguage.ParseAdd("ar");
            var response = await WriteRoutes.SendAsync(_client, request, caller.Token);
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            return JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;
        }

        // The shared scenario inserts one placeholder notification ("T"/"M") straight into the database.
        private static bool Real(JsonElement n) => n.GetProperty("title").GetString() != "T";

        private static async Task<JsonElement> Json(HttpResponseMessage response) =>
            JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;

        private async Task<(int EngagementId, int[] Criteria)> EngagedAsync(WriteScenario s)
        {
            var create = await Send(HttpMethod.Post, "/api/Projects", s.Owner, new
            {
                title = "Booking site for a salon",
                problemStatement = "Clients call to book today, and two people sometimes get the same time slot.",
                budgetMin = 300m, budgetMax = 500m, deadlineDays = 18,
                criteria = new[] { "A customer can book a 30-minute slot from a phone.", "The salon receives a message for every new booking.", "Two customers cannot book the same slot at once." }
            });
            Assert.Equal(HttpStatusCode.OK, create.StatusCode);
            var projectId = (await Json(create)).GetProperty("id").GetInt32();
            int[] ids = Array.Empty<int>();
            await _factory.WithDbAsync(async db =>
            {
                (await db.Posts.SingleAsync(p => p.Id == projectId)).Status = "Approved";
                await db.SaveChangesAsync();
                ids = await db.AcceptanceCriteria.Where(c => c.PostId == projectId).OrderBy(c => c.SortOrder).Select(c => c.Id).ToArrayAsync();
            });
            var apply = await Send(HttpMethod.Post, $"/api/Posts/{projectId}/apply", s.Programmer, new
            {
                proposal = "I will build the booking flow first, then notifications, and test double bookings with parallel requests before delivery.",
                price = 420m, durationDays = 12,
                responses = ids.Select(id => new { criterionId = id, response = "WillMeet" }).ToArray()
            });
            Assert.Equal(HttpStatusCode.OK, apply.StatusCode);
            var applicationId = (await Json(apply)).GetProperty("applicationId").GetInt32();
            var accept = await Send(HttpMethod.Post, $"/api/Posts/{projectId}/applications/{applicationId}/accept", s.Owner);
            Assert.Equal(HttpStatusCode.OK, accept.StatusCode);
            var engagementId = (await Json(accept)).GetProperty("engagementId").GetInt32();
            await _factory.WithDbAsync(async db =>
                ids = await db.EngagementCriteria.Where(c => c.EngagementId == engagementId).OrderBy(c => c.SortOrder).Select(c => c.Id).ToArrayAsync());
            return (engagementId, ids);
        }

        private static object Delivery(IEnumerable<int> ids, Func<int, string>? claim = null) => new
        {
            note = "Everything is deployed to the staging link.",
            items = ids.Select((id, i) => new { criterionId = id, claim = claim?.Invoke(i) ?? "Met", evidence = "https://staging.example.test/booking" }).ToArray()
        };

        private static object Review(IEnumerable<int> ids, Func<int, (string Decision, string? Note, bool Waive)>? pick = null) => new
        {
            items = ids.Select((id, i) =>
            {
                var (decision, note, waive) = pick?.Invoke(i) ?? ("Accept", null, false);
                return new { criterionId = id, decision, note, waive };
            }).ToArray()
        };

        [Fact]
        public async Task T_TXT_04_a_whole_engagement_reads_in_arabic_for_both_people()
        {
            var s = await WriteRoutes.ScenarioAsync(_factory, _client);
            var (id, criteria) = await EngagedAsync(s);
            var e = $"/api/Engagements/{id}";

            // Round 1: one requirement needs a revision.
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"{e}/deliveries", s.Programmer, Delivery(criteria))).StatusCode);
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"{e}/review", s.Owner,
                Review(criteria, i => i == 2 ? ("Revise", "Two phones could still book 10:00 together.", false) : ("Accept", null, false)))).StatusCode);

            // Scope changes: one declined, one withdrawn, one accepted.
            var change = new { kind = "Add", text = "The system sends a reminder to the customer the day before.", newAmount = 480m, extraDays = 2, reason = "Fewer missed visits." };
            var declined = (await Json(await Send(HttpMethod.Post, $"{e}/changes", s.Owner, change))).GetProperty("id").GetInt32();
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"{e}/changes/{declined}/decline", s.Programmer)).StatusCode);
            var withdrawn = (await Json(await Send(HttpMethod.Post, $"{e}/changes", s.Owner, change))).GetProperty("id").GetInt32();
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"{e}/changes/{withdrawn}/withdraw", s.Owner)).StatusCode);
            var accepted = (await Json(await Send(HttpMethod.Post, $"{e}/changes", s.Owner, new { kind = "Terms", extraDays = 1, reason = "One more day to test." }))).GetProperty("id").GetInt32();
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"{e}/changes/{accepted}/accept", s.Programmer)).StatusCode);

            // Cancellation asked and declined.
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"{e}/cancellation", s.Programmer, new { reason = "I may need more time than planned." })).StatusCode);
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"{e}/cancellation/decline", s.Owner)).StatusCode);

            // Round 2: the last requirement is waived, which completes the engagement; then both reviews.
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"{e}/deliveries", s.Programmer, Delivery(new[] { criteria[2] }, _ => "NotMet"))).StatusCode);
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"{e}/review", s.Owner, Review(new[] { criteria[2] }, _ => ("Accept", null, true)))).StatusCode);
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"{e}/reviews", s.Owner, new { rating = 5, comment = "Clear steps and quick fixes." })).StatusCode);
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"{e}/reviews", s.Programmer, new { rating = 5, comment = "Clear requirements." })).StatusCode);

            var timeline = (await GetArabic(e, s.Owner)).GetProperty("timeline").EnumerateArray().Select(x => x.GetProperty("message").GetString()!).ToList();
            Assert.True(timeline.Count >= 10, string.Join("\n", timeline));
            foreach (var line in timeline) AssertArabic(line, "timeline");

            foreach (var who in new[] { s.Owner, s.Programmer })
            {
                var notes = (await GetArabic($"/api/Notifications/{who.Id}?limit=50", who)).EnumerateArray().Where(Real).ToList();
                Assert.NotEmpty(notes);
                foreach (var n in notes)
                {
                    AssertArabic(n.GetProperty("title").GetString()!, "notification title");
                    AssertArabic(n.GetProperty("message").GetString()!, "notification");
                }
            }

            // The same rows still read in English without the header.
            var english = await Send(HttpMethod.Get, e, s.Owner);
            Assert.Contains("Application accepted and work started.", await english.Content.ReadAsStringAsync());
        }

        [Fact]
        public async Task T_TXT_05_agreed_and_admin_cancellations_read_in_arabic()
        {
            var s = await WriteRoutes.ScenarioAsync(_factory, _client);
            var (first, _) = await EngagedAsync(s);
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"/api/Engagements/{first}/cancellation", s.Owner, new { reason = "The salon closed for the season." })).StatusCode);
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"/api/Engagements/{first}/cancellation/agree", s.Programmer)).StatusCode);

            var s2 = await WriteRoutes.ScenarioAsync(_factory, _client);
            var (second, _) = await EngagedAsync(s2);
            Assert.Equal(HttpStatusCode.OK, (await Send(HttpMethod.Post, $"/api/Engagements/{second}/admin-cancel", s2.Admin, new { reason = "Reported as a duplicate." })).StatusCode);

            foreach (var (id, who) in new[] { (first, s.Owner), (second, s2.Programmer) })
                foreach (var x in (await GetArabic($"/api/Engagements/{id}", who)).GetProperty("timeline").EnumerateArray())
                    AssertArabic(x.GetProperty("message").GetString()!, "timeline");
            // The Scope changes section of a closed engagement shows why it takes no changes.
            Assert.Contains("هذا التعاقد مغلق.", await GetArabicRaw($"/api/Engagements/{first}/changes", s.Owner));
            foreach (var who in new[] { s.Owner, s.Programmer, s2.Programmer })
                foreach (var n in (await GetArabic($"/api/Notifications/{who.Id}?limit=50", who)).EnumerateArray().Where(Real))
                    AssertArabic(n.GetProperty("message").GetString()!, "notification");
        }
    }
}
