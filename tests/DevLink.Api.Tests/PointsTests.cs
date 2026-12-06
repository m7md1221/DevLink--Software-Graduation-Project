using DataBase.Models;
using Services;

namespace DevLink.Api.Tests
{
    // P13: one test per point rule, the levels, and the floor at zero. The database-backed parts
    // (visibility of reviews, who cancelled, where points are shown) are in PointsRouteTests.
    public class PointsTests
    {
        private static PointFacts Done(int accepted = 0, int revisions = 1, bool? onTime = false, int? rating = null) =>
            new(EngagementStatuses.Completed, accepted, revisions, onTime, rating, CancelledByProgrammer: false);

        private static PointFacts Cancelled(bool byProgrammer) =>
            new(EngagementStatuses.Cancelled, 0, 0, null, null, byProgrammer);

        private static int Line(PointsSummary s, string rule) => s.Breakdown.SingleOrDefault(l => l.Rule == rule)?.Points ?? 0;

        [Fact]
        public void Nothing_done_is_zero_points_at_the_first_level()
        {
            var s = PointsService.Compute(Array.Empty<PointFacts>());
            Assert.Equal(0, s.Points);
            Assert.Equal("New", s.Level);
            Assert.Equal("Rising", s.NextLevel);
            Assert.Equal(100, s.PointsToNext);
            Assert.Empty(s.Breakdown);
        }

        [Fact]
        public void Each_completed_engagement_earns_its_base_points()
        {
            var s = PointsService.Compute(new[] { Done(), Done() });
            Assert.Equal(2 * PointsService.PerCompletedEngagement, s.Points);
            Assert.Equal(2, s.Breakdown.Single(l => l.Rule == "completed").Count);
        }

        [Fact]
        public void Each_accepted_requirement_earns_points()
        {
            var s = PointsService.Compute(new[] { Done(accepted: 4), Done(accepted: 3) });
            Assert.Equal(7 * PointsService.PerAcceptedRequirement, Line(s, "requirement"));
        }

        [Fact]
        public void Acceptance_in_the_first_round_earns_a_bonus_and_a_revision_round_does_not()
        {
            var s = PointsService.Compute(new[] { Done(revisions: 0), Done(revisions: 1), Done(revisions: 2) });
            Assert.Equal(PointsService.FirstRoundAcceptance, Line(s, "firstRound"));
        }

        [Fact]
        public void On_time_completion_earns_a_bonus_and_late_or_unknown_does_not()
        {
            var s = PointsService.Compute(new[] { Done(onTime: true), Done(onTime: false), Done(onTime: null) });
            Assert.Equal(PointsService.OnTimeCompletion, Line(s, "onTime"));
        }

        [Fact]
        public void Good_reviews_earn_points_and_three_stars_or_less_earn_none()
        {
            var s = PointsService.Compute(new[] { Done(rating: 5), Done(rating: 4), Done(rating: 3), Done(rating: 1), Done(rating: null) });
            Assert.Equal(PointsService.FiveStarReview, Line(s, "fiveStars"));
            Assert.Equal(PointsService.FourStarReview, Line(s, "fourStars"));
            Assert.Equal(5 * PointsService.PerCompletedEngagement + PointsService.FiveStarReview + PointsService.FourStarReview, s.Points);
        }

        [Fact]
        public void A_cancellation_the_programmer_asked_for_costs_points_and_one_the_customer_asked_for_does_not()
        {
            var facts = Enumerable.Range(0, 10).Select(_ => Done(accepted: 2)).Append(Cancelled(byProgrammer: true)).Append(Cancelled(byProgrammer: false));
            var s = PointsService.Compute(facts);
            Assert.Equal(PointsService.CancelledByProgrammer, Line(s, "cancelled"));
            Assert.Equal(1, s.Breakdown.Single(l => l.Rule == "cancelled").Count);
            Assert.Equal(10 * (PointsService.PerCompletedEngagement + 2 * PointsService.PerAcceptedRequirement) + PointsService.CancelledByProgrammer, s.Points);
        }

        [Fact]
        public void Points_never_go_below_zero()
        {
            var s = PointsService.Compute(new[] { Cancelled(true), Cancelled(true) });
            Assert.Equal(0, s.Points);
            Assert.Equal("New", s.Level);
            Assert.Equal(2 * PointsService.CancelledByProgrammer, Line(s, "cancelled"));
        }

        [Fact]
        public void Work_that_is_not_completed_earns_nothing()
        {
            var s = PointsService.Compute(new[]
            {
                new PointFacts(EngagementStatuses.Active, 5, 0, true, 5, false),
                new PointFacts(EngagementStatuses.Delivered, 5, 0, true, 5, false),
            });
            Assert.Equal(0, s.Points);
        }

        [Theory]
        [InlineData(0, "New", "Rising", 100)]
        [InlineData(99, "New", "Rising", 1)]
        [InlineData(100, "Rising", "Trusted", 200)]
        [InlineData(299, "Rising", "Trusted", 1)]
        [InlineData(300, "Trusted", "Expert", 400)]
        [InlineData(699, "Trusted", "Expert", 1)]
        [InlineData(700, "Expert", null, null)]
        [InlineData(5000, "Expert", null, null)]
        public void Levels_follow_the_thresholds(int points, string level, string? next, int? toNext)
        {
            Assert.Equal((level, next, toNext), PointsService.LevelInfo(points));
        }

        [Fact]
        public void The_summary_carries_the_level_of_its_total()
        {
            // 10 completions with 2 accepted requirements each: 10 * (10 + 10) = 200 points.
            var s = PointsService.Compute(Enumerable.Range(0, 10).Select(_ => Done(accepted: 2)));
            Assert.Equal(200, s.Points);
            Assert.Equal("Rising", s.Level);
            Assert.Equal("Trusted", s.NextLevel);
            Assert.Equal(100, s.PointsToNext);
        }

        [Fact]
        public void A_typical_good_project_lands_where_the_how_it_works_page_says()
        {
            // 4 requirements, first round, on time, 5 stars: 10 + 20 + 20 + 15 + 15 = 80.
            var s = PointsService.Compute(new[] { Done(accepted: 4, revisions: 0, onTime: true, rating: 5) });
            Assert.Equal(80, s.Points);
            Assert.Equal(new[] { "completed", "requirement", "firstRound", "onTime", "fiveStars" }, s.Breakdown.Select(l => l.Rule));
        }

        [Fact]
        public void The_rules_sent_to_clients_match_the_constants()
        {
            Assert.Equal(PointsService.Rules.Length, PointsService.Rules.Select(r => r.Rule).Distinct().Count());
            Assert.Contains(PointsService.Rules, r => r.Rule == "cancelled" && r.Points < 0);
            Assert.All(PointsService.Rules.Where(r => r.Rule != "cancelled"), r => Assert.True(r.Points > 0));
            Assert.Equal(new[] { 0, 100, 300, 700 }, PointsService.Levels.Select(l => l.From));
        }
    }
}
