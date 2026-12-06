using System.Net;
using System.Text.Json;
using DataBase;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Services;

namespace DevLink.Api.Tests
{
    // P12: project domains, programmer specialties, and the domain filter on the feed and search.
    public class DomainTests : IClassFixture<SessionApiFactory>
    {
        private readonly SessionApiFactory _factory;
        private readonly HttpClient _client;

        public DomainTests(SessionApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        private Task<WriteScenario> Scenario() => WriteRoutes.ScenarioAsync(_factory, _client);

        private Task<HttpResponseMessage> Send(HttpMethod method, string path, Account? caller, object? body = null) =>
            WriteRoutes.SendAsync(_client, WriteRoutes.Json(method, path, body), caller?.Token);

        private static async Task<JsonElement> Json(HttpResponseMessage response) =>
            JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;

        private static object Body(string title, string? domain) => new
        {
            title,
            problemStatement = "Clients call to book today, and two people sometimes get the same time slot.",
            budgetMin = 300m,
            budgetMax = 500m,
            deadlineDays = 18,
            domain,
            criteria = new[]
            {
                "A customer can book a 30-minute slot from a phone.",
                "The salon receives a message for every new booking.",
                "Two customers cannot book the same slot at once.",
            }
        };

        private async Task<(int id, JsonElement body)> CreateAsync(Account customer, string title, string? domain, bool approve = true)
        {
            var response = await Send(HttpMethod.Post, "/api/Projects", customer, Body(title, domain));
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            var body = await Json(response);
            var id = body.GetProperty("id").GetInt32();
            if (approve)
                await _factory.WithDbAsync(async db =>
                {
                    (await db.Posts.SingleAsync(p => p.Id == id)).Status = "Approved";
                    await db.SaveChangesAsync();
                });
            return (id, body);
        }

        private static List<string> Codes(JsonElement body, string list) =>
            body.GetProperty("readiness").GetProperty(list).EnumerateArray().Select(i => i.GetProperty("code").GetString()!).ToList();

        [Fact]
        public void Domains_are_normalized_and_unknown_values_refused()
        {
            Assert.Equal("Mobile", ProjectDomains.Normalize(" mobile "));
            Assert.Null(ProjectDomains.Normalize("Desktop"));
            Assert.Null(ProjectDomains.Normalize(""));
            Assert.Equal(new[] { "Web", "Embedded" }, ProjectDomains.NormalizeList(new[] { "embedded, WEB", "web" }));
            Assert.Empty(ProjectDomains.NormalizeList(new[] { "" })!);
            Assert.Null(ProjectDomains.NormalizeList(new[] { "Web,Desktop" }));
            Assert.Equal("Web,Mobile", ProjectDomains.Join(new[] { "Web", "Mobile" }));
            Assert.Null(ProjectDomains.Join(Array.Empty<string>()));
        }

        [Fact]
        public async Task A_project_keeps_its_domain_and_one_without_a_domain_is_filed_under_other_with_a_warning()
        {
            var s = await Scenario();
            var (mobileId, mobile) = await CreateAsync(s.Owner, "Gym membership phone app", "mobile");
            Assert.DoesNotContain("DOMAIN_MISSING", Codes(mobile, "warnings"));
            var details = await Json(await Send(HttpMethod.Get, $"/api/Projects/{mobileId}", s.Programmer));
            Assert.Equal("Mobile", details.GetProperty("domain").GetString());

            var (otherId, other) = await CreateAsync(s.Owner, "Something without a domain", null);
            Assert.Contains("DOMAIN_MISSING", Codes(other, "warnings"));
            Assert.True(other.GetProperty("readiness").GetProperty("ready").GetBoolean());
            await _factory.WithDbAsync(async db => Assert.Equal("Other", (await db.Posts.SingleAsync(p => p.Id == otherId)).Domain));

            var bad = await Send(HttpMethod.Post, "/api/Projects", s.Owner, Body("Desktop accounting tool", "Desktop"));
            Assert.Equal(HttpStatusCode.BadRequest, bad.StatusCode);
            Assert.True((await Json(bad)).GetProperty("errors").TryGetProperty("domain", out _));
        }

        [Fact]
        public async Task The_feed_filters_by_domain_and_refuses_an_unknown_one()
        {
            var s = await Scenario();
            var (web, _) = await CreateAsync(s.Owner, "Bakery ordering website", "Web");
            var (embedded, _) = await CreateAsync(s.Owner, "Greenhouse sensor controller", "Embedded");

            var all = await Json(await Send(HttpMethod.Get, "/api/Posts/feed?pageSize=50", s.Programmer));
            var allIds = all.GetProperty("posts").EnumerateArray().Select(p => p.GetProperty("id").GetInt32()).ToList();
            Assert.Contains(web, allIds);
            Assert.Contains(embedded, allIds);
            Assert.Contains(s.PostId, allIds);  // a social post, no domain

            var filtered = await Json(await Send(HttpMethod.Get, "/api/Posts/feed?pageSize=50&domain=embedded", s.Programmer));
            var posts = filtered.GetProperty("posts").EnumerateArray().ToList();
            Assert.Contains(posts, p => p.GetProperty("id").GetInt32() == embedded);
            Assert.All(posts, p => Assert.Equal("Embedded", p.GetProperty("domain").GetString()));

            Assert.Equal(HttpStatusCode.BadRequest, (await Send(HttpMethod.Get, "/api/Posts/feed?domain=Desktop", s.Programmer)).StatusCode);
            Assert.Equal(HttpStatusCode.Unauthorized, (await Send(HttpMethod.Get, "/api/Posts/feed?domain=Web", null)).StatusCode);
        }

        [Fact]
        public async Task Search_by_domain_finds_approved_projects_and_programmers_with_that_specialty()
        {
            var s = await Scenario();
            var (approved, _) = await CreateAsync(s.Owner, "Irrigation pump timer board", "Embedded");
            var (pending, _) = await CreateAsync(s.Owner, "Irrigation valve firmware", "Embedded", approve: false);
            await _factory.WithDbAsync(async db =>
            {
                (await db.ProgrammerProfiles.SingleAsync(p => p.UserId == s.Programmer.Id)).Domains = "Mobile,Embedded";
                (await db.ProgrammerProfiles.SingleAsync(p => p.UserId == s.OtherProgrammer.Id)).Domains = "Web";
                await db.SaveChangesAsync();
            });

            var body = await Json(await Send(HttpMethod.Get, "/api/Posts/search?domain=Embedded", s.Owner));
            var projectIds = body.GetProperty("projects").EnumerateArray().Select(p => p.GetProperty("id").GetInt32()).ToList();
            Assert.Contains(approved, projectIds);
            Assert.DoesNotContain(pending, projectIds);
            var userIds = body.GetProperty("users").EnumerateArray().Select(u => u.GetProperty("userId").GetInt32()).ToList();
            Assert.Contains(s.Programmer.Id, userIds);
            Assert.DoesNotContain(s.OtherProgrammer.Id, userIds);
            Assert.DoesNotContain(s.Owner.Id, userIds);
            Assert.All(body.GetProperty("users").EnumerateArray(), u => Assert.Equal(JsonValueKind.Null, u.GetProperty("email").ValueKind));

            var byText = await Json(await Send(HttpMethod.Get, "/api/Posts/search?q=pump%20timer&domain=Web", s.Owner));
            Assert.DoesNotContain(approved, byText.GetProperty("projects").EnumerateArray().Select(p => p.GetProperty("id").GetInt32()));
            var match = await Json(await Send(HttpMethod.Get, "/api/Posts/search?q=pump%20timer", s.Owner));
            Assert.Contains(approved, match.GetProperty("projects").EnumerateArray().Select(p => p.GetProperty("id").GetInt32()));

            // The app sends an empty q when only a domain is chosen.
            var emptyText = await Send(HttpMethod.Get, "/api/Posts/search?q=&userType=Project&domain=Embedded", s.Owner);
            Assert.True(emptyText.StatusCode == HttpStatusCode.OK, await emptyText.Content.ReadAsStringAsync());
            Assert.Contains(approved, (await Json(emptyText)).GetProperty("projects").EnumerateArray().Select(p => p.GetProperty("id").GetInt32()));

            Assert.Equal(HttpStatusCode.BadRequest, (await Send(HttpMethod.Get, "/api/Posts/search?domain=Desktop", s.Owner)).StatusCode);
            Assert.Equal(HttpStatusCode.Unauthorized, (await Send(HttpMethod.Get, "/api/Posts/search?domain=Web", null)).StatusCode);
        }

        [Fact]
        public async Task A_programmer_sets_specialties_on_their_own_profile_only()
        {
            var s = await Scenario();
            var path = $"/api/ProgrammerProfile/{s.Programmer.Id}";
            var ok = await WriteRoutes.SendAsync(_client, WriteRoutes.Form(HttpMethod.Put, path, ("Domains", "web, mobile")), s.Programmer.Token);
            Assert.Equal(HttpStatusCode.OK, ok.StatusCode);
            var profile = await Json(await Send(HttpMethod.Get, path, s.Owner));
            Assert.Equal(new[] { "Web", "Mobile" }, profile.GetProperty("domains").EnumerateArray().Select(d => d.GetString()));

            var bad = await WriteRoutes.SendAsync(_client, WriteRoutes.Form(HttpMethod.Put, path, ("Domains", "Web,Desktop")), s.Programmer.Token);
            Assert.Equal(HttpStatusCode.BadRequest, bad.StatusCode);
            var someoneElse = await WriteRoutes.SendAsync(_client, WriteRoutes.Form(HttpMethod.Put, path, ("Domains", "Other")), s.OtherProgrammer.Token);
            Assert.Equal(HttpStatusCode.Forbidden, someoneElse.StatusCode);
            await _factory.WithDbAsync(async db => Assert.Equal("Web,Mobile", (await db.ProgrammerProfiles.SingleAsync(p => p.UserId == s.Programmer.Id)).Domains));

            var cleared = await WriteRoutes.SendAsync(_client, WriteRoutes.Form(HttpMethod.Put, path, ("Domains", "")), s.Programmer.Token);
            Assert.Equal(HttpStatusCode.OK, cleared.StatusCode);
            await _factory.WithDbAsync(async db => Assert.Null((await db.ProgrammerProfiles.SingleAsync(p => p.UserId == s.Programmer.Id)).Domains));
        }
    }
}
