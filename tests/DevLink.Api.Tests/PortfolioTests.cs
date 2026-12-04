using System.Net;
using System.Text.Json;
using DataBase.Models;
using DevLink.Api.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace DevLink.Api.Tests
{
    // P7.4: a programmer lists completed engagements on their profile; the customer's identity never shows.
    public class PortfolioTests : IClassFixture<SessionApiFactory>
    {
        private readonly SessionApiFactory _factory;
        private readonly HttpClient _client;

        public PortfolioTests(SessionApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        private static async Task<JsonElement> Json(HttpResponseMessage response) =>
            JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;

        private Task<HttpResponseMessage> Show(ReviewTests.Done x, Account? caller, string? note = null) =>
            ReviewTests.Send(_client, HttpMethod.Put, $"/api/Engagements/{x.EngagementId}/portfolio", caller, new { note });

        private Task<HttpResponseMessage> Hide(ReviewTests.Done x, Account? caller) =>
            ReviewTests.Send(_client, HttpMethod.Delete, $"/api/Engagements/{x.EngagementId}/portfolio", caller);

        private async Task<JsonElement> Portfolio(ReviewTests.Done x, Account caller) =>
            (await Json(await ReviewTests.Send(_client, HttpMethod.Get, $"/api/ProgrammerProfile/{x.S.Programmer.Id}", caller))).GetProperty("portfolio");

        [Fact]
        public async Task T_PF_01_only_the_engagements_programmer_lists_or_hides_it()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client);

            Assert.Equal(HttpStatusCode.Unauthorized, (await Show(x, null)).StatusCode);
            Assert.Equal(HttpStatusCode.Unauthorized, (await Hide(x, null)).StatusCode);
            foreach (var outsider in new[] { x.S.Owner, x.S.Other, x.S.Admin })
            {
                Assert.Equal(HttpStatusCode.Forbidden, (await Show(x, outsider)).StatusCode);
                Assert.Equal(HttpStatusCode.Forbidden, (await Hide(x, outsider)).StatusCode);
            }
            Assert.Equal(HttpStatusCode.Forbidden, (await Show(x, x.S.OtherProgrammer)).StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden, (await Hide(x, x.S.OtherProgrammer)).StatusCode);
            Assert.Equal(HttpStatusCode.NotFound, (await ReviewTests.Send(_client, HttpMethod.Put, "/api/Engagements/999999/portfolio", x.S.Programmer, new { })).StatusCode);
            Assert.Equal(0, (await Portfolio(x, x.S.Owner)).GetArrayLength());
        }

        [Fact]
        public async Task T_PF_02_a_listed_engagement_shows_accepted_requirements_and_no_customer_details()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client);
            var shown = await Show(x, x.S.Programmer, "  Built the stock form and the low-stock list.  ");
            Assert.Equal(HttpStatusCode.OK, shown.StatusCode);

            var portfolio = await Portfolio(x, x.S.Other);
            var entry = Assert.Single(portfolio.EnumerateArray());
            Assert.Equal("Stock sheet for a bakery", entry.GetProperty("projectTitle").GetString());
            Assert.Equal("Built the stock form and the low-stock list.", entry.GetProperty("note").GetString());
            Assert.Equal(3, entry.GetProperty("requirements").GetArrayLength());
            Assert.Equal("Staff can record stock from a phone.", entry.GetProperty("requirements")[0].GetString());

            var raw = portfolio.GetRawText();
            Assert.DoesNotContain(x.S.Owner.Email, raw);
            Assert.DoesNotContain("customer", raw, StringComparison.OrdinalIgnoreCase);
            Assert.DoesNotContain("amount", raw, StringComparison.OrdinalIgnoreCase);

            var state = (await Json(await ReviewTests.Send(_client, HttpMethod.Get, $"/api/Engagements/{x.EngagementId}", x.S.Programmer))).GetProperty("portfolio");
            Assert.True(state.GetProperty("listed").GetBoolean());
            Assert.Equal(JsonValueKind.Null, (await Json(await ReviewTests.Send(_client, HttpMethod.Get, $"/api/Engagements/{x.EngagementId}", x.S.Owner))).GetProperty("portfolio").ValueKind);

            Assert.Equal(HttpStatusCode.OK, (await Hide(x, x.S.Programmer)).StatusCode);
            Assert.Equal(0, (await Portfolio(x, x.S.Other)).GetArrayLength());
        }

        [Fact]
        public async Task T_PF_03_waived_requirements_are_not_shown_and_unfinished_work_cannot_be_listed()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client);
            await _factory.WithDbAsync(async db =>
            {
                var c = await db.EngagementCriteria.Where(c => c.EngagementId == x.EngagementId).OrderBy(c => c.SortOrder).FirstAsync();
                c.Waived = true;
                await db.SaveChangesAsync();
            });
            Assert.Equal(HttpStatusCode.OK, (await Show(x, x.S.Programmer)).StatusCode);
            var entry = Assert.Single((await Portfolio(x, x.S.Programmer)).EnumerateArray());
            Assert.Equal(2, entry.GetProperty("requirements").GetArrayLength());
            Assert.Equal(JsonValueKind.Null, entry.GetProperty("note").ValueKind);

            var active = await ReviewTests.EngagementAsync(_factory, _client, complete: false);
            Assert.Equal(HttpStatusCode.Conflict, (await Show(active, active.S.Programmer)).StatusCode);
        }

        [Fact]
        public async Task T_PF_04_notes_are_plain_text_and_short()
        {
            var x = await ReviewTests.EngagementAsync(_factory, _client);
            Assert.Equal(HttpStatusCode.BadRequest, (await Show(x, x.S.Programmer, new string('a', 301))).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await Show(x, x.S.Programmer, "<script>alert(1)</script>")).StatusCode);
            Assert.Equal(HttpStatusCode.OK, (await Show(x, x.S.Programmer, "First note")).StatusCode);
            Assert.Equal(HttpStatusCode.OK, (await Show(x, x.S.Programmer, "Second note")).StatusCode);
            await _factory.WithDbAsync(async db =>
                Assert.Equal("Second note", (await db.EngagementPortfolioEntries.SingleAsync(p => p.EngagementId == x.EngagementId)).Note));
        }
    }
}
