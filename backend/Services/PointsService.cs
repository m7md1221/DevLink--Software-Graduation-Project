using DataBase;
using DataBase.Models;
using Microsoft.EntityFrameworkCore;

namespace Services
{
    /// <summary>One completed or cancelled engagement, reduced to the facts the point rules read.</summary>
    public sealed record PointFacts(
        string Status,
        int RequirementsAccepted,
        int RevisionsUsed,
        bool? OnTime,
        int? CustomerRating,
        bool CancelledByProgrammer);

    public sealed record PointLine(string Rule, int Count, int Points);

    public sealed record PointsSummary(int Points, string Level, string? NextLevel, int? PointsToNext, IReadOnlyList<PointLine> Breakdown)
    {
        public object Dto() => new
        {
            points = Points,
            level = Level,
            nextLevel = NextLevel,
            pointsToNext = PointsToNext,
            breakdown = Breakdown.Select(b => new { rule = b.Rule, count = b.Count, points = b.Points }).ToList()
        };
    }

    /// <summary>
    /// The progressive point system (proposal P13). Points are never stored: they are worked out from the
    /// engagement records each time, so they are always up to date and can be recomputed by anyone with the
    /// same data. Only the server computes them; clients only display the result.
    /// </summary>
    public static class PointsService
    {
        // Rules. The "How points work" page reads these through GET api/Points/rules.
        public const int PerCompletedEngagement = 10;
        public const int PerAcceptedRequirement = 5;
        public const int FirstRoundAcceptance = 20;
        public const int OnTimeCompletion = 15;
        public const int FiveStarReview = 15;
        public const int FourStarReview = 8;
        public const int CancelledByProgrammer = -30;

        public sealed record Level(string Name, int From);

        // Thresholds, lowest first. A programmer is at the highest level whose From they have reached.
        public static readonly Level[] Levels =
        {
            new("New", 0),
            new("Rising", 100),
            new("Trusted", 300),
            new("Expert", 700),
        };

        public static readonly (string Rule, int Points, string Text)[] Rules =
        {
            ("completed", PerCompletedEngagement, "Each completed engagement"),
            ("requirement", PerAcceptedRequirement, "Each requirement the customer accepted"),
            ("firstRound", FirstRoundAcceptance, "Completed without a revision round"),
            ("onTime", OnTimeCompletion, "Last delivery on or before the deadline"),
            ("fiveStars", FiveStarReview, "A 5-star review from the customer"),
            ("fourStars", FourStarReview, "A 4-star review from the customer"),
            ("cancelled", CancelledByProgrammer, "An engagement cancelled at the programmer's request"),
        };

        public static string LevelFor(int points) => Levels.Last(l => points >= l.From).Name;

        /// <summary>The level for a total, the next level and how many points are missing; null next at the top.</summary>
        public static (string Level, string? Next, int? ToNext) LevelInfo(int points)
        {
            var next = Levels.FirstOrDefault(l => l.From > points);
            return (LevelFor(points), next?.Name, next == null ? null : next.From - points);
        }

        /// <summary>The rules applied to a list of facts. Total never goes below 0.</summary>
        public static PointsSummary Compute(IEnumerable<PointFacts> facts)
        {
            var list = facts.ToList();
            var completed = list.Where(f => f.Status == EngagementStatuses.Completed).ToList();
            var counts = new Dictionary<string, int>
            {
                ["completed"] = completed.Count,
                ["requirement"] = completed.Sum(f => Math.Max(0, f.RequirementsAccepted)),
                ["firstRound"] = completed.Count(f => f.RevisionsUsed == 0),
                ["onTime"] = completed.Count(f => f.OnTime == true),
                ["fiveStars"] = completed.Count(f => f.CustomerRating == 5),
                ["fourStars"] = completed.Count(f => f.CustomerRating == 4),
                ["cancelled"] = list.Count(f => f.Status == EngagementStatuses.Cancelled && f.CancelledByProgrammer),
            };

            var lines = Rules
                .Select(r => new PointLine(r.Rule, counts[r.Rule], counts[r.Rule] * r.Points))
                .Where(l => l.Count > 0)
                .ToList();
            var total = Math.Max(0, lines.Sum(l => l.Points));
            var (level, next, toNext) = LevelInfo(total);
            return new PointsSummary(total, level, next, toNext, lines);
        }

        /// <summary>Points for each programmer, from their completed and cancelled engagements.</summary>
        // A review counts only once anyone may see it (both sides reviewed, or the review window ended),
        // so the points can never reveal a rating that is still hidden.
        public static async Task<Dictionary<int, PointsSummary>> ForAsync(AppDbContext context, IReadOnlyCollection<int> programmerIds, DateTime? now = null)
        {
            var cutoff = (now ?? DateTime.UtcNow).AddDays(-ReviewService.WindowDays);
            var ids = programmerIds.Distinct().ToList();
            var result = ids.ToDictionary(id => id, _ => Compute(Array.Empty<PointFacts>()));
            if (ids.Count == 0) return result;

            var rows = await context.Engagements.AsNoTracking()
                .Where(e => ids.Contains(e.ProgrammerId)
                            && (e.Status == EngagementStatuses.Completed || e.Status == EngagementStatuses.Cancelled))
                .Select(e => new
                {
                    e.ProgrammerId,
                    e.Status,
                    e.CustomerId,
                    e.RevisionsUsed,
                    e.DeadlineAt,
                    e.CancellationRequestedBy,
                    Accepted = e.CriteriaMet ?? 0,
                    // As in the track record: the programmer's last delivery, not the customer's review time.
                    LastDelivery = e.Deliveries.Max(d => (DateTime?)d.CreatedAt),
                    Rating = e.CompletedAt <= cutoff || e.Reviews.Count >= 2
                        ? e.Reviews.Where(r => r.ReviewerId == e.CustomerId).Select(r => (int?)r.Rating).FirstOrDefault()
                        : null
                })
                .ToListAsync();

            foreach (var group in rows.GroupBy(r => r.ProgrammerId))
            {
                result[group.Key] = Compute(group.Select(r => new PointFacts(
                    r.Status,
                    r.Accepted,
                    r.RevisionsUsed,
                    r.DeadlineAt == null || r.LastDelivery == null ? null : r.LastDelivery <= r.DeadlineAt,
                    r.Rating,
                    r.CancellationRequestedBy == group.Key)));
            }

            return result;
        }

        public static async Task<PointsSummary> ForAsync(AppDbContext context, int programmerId) =>
            (await ForAsync(context, new[] { programmerId }))[programmerId];

        public static object RulesDto() => new
        {
            rules = Rules.Select(r => new { rule = r.Rule, points = r.Points, text = r.Text }).ToList(),
            levels = Levels.Select((l, i) => new { name = l.Name, from = l.From, to = i + 1 < Levels.Length ? Levels[i + 1].From - 1 : (int?)null }).ToList(),
            note = "Points are worked out by DevLink from completed and cancelled engagements each time they are shown. Nobody can add or remove them by hand."
        };
    }
}
