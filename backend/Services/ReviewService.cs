using DataBase;
using DataBase.Models;
using Microsoft.EntityFrameworkCore;
using Services.Security;

namespace Services
{
    public sealed class EngagementReviewInput
    {
        public int? Rating { get; set; }
        public string? Comment { get; set; }
    }

    public sealed record ReviewSummary(double? Average, int Count);

    /// <summary>
    /// Double-blind reviews of completed engagements: each side reviews once, and neither sees the
    /// other's review until both have reviewed or the review window has ended.
    /// </summary>
    public class ReviewService
    {
        public const int WindowDays = 14;
        public const int CommentMin = 10;
        public const int CommentMax = 1000;

        private readonly AppDbContext _context;

        public ReviewService(AppDbContext context)
        {
            _context = context;
        }

        public static DateTime? WindowEnd(Engagement e) => e.CompletedAt?.AddDays(WindowDays);

        public static bool Revealed(Engagement e, int reviewCount, DateTime now) =>
            reviewCount >= 2 || (WindowEnd(e) is { } end && now >= end);

        public async Task<EngagementOutcome> Submit(int engagementId, int callerId, EngagementReviewInput input)
        {
            var e = await _context.Engagements.Include(x => x.Reviews).FirstOrDefaultAsync(x => x.Id == engagementId);
            if (e == null) return EngagementOutcome.NotFound;
            if (e.CustomerId != callerId && e.ProgrammerId != callerId) return EngagementOutcome.Forbidden;
            if (e.Status != EngagementStatuses.Completed) return EngagementOutcome.Conflict("You can review once the engagement is completed.");

            var now = DateTime.UtcNow;
            if (now >= WindowEnd(e)) return EngagementOutcome.Conflict($"Reviews close {WindowDays} days after completion.");
            if (e.Reviews.Any(r => r.ReviewerId == callerId)) return EngagementOutcome.Conflict("You already reviewed this engagement.");

            if (input.Rating is not (>= 1 and <= 5)) return EngagementOutcome.Invalid("Choose a rating from 1 to 5.");
            var comment = PlainText.Clean(input.Comment);
            if (comment.Length < CommentMin || comment.Length > CommentMax)
                return EngagementOutcome.Invalid($"Write a comment of {CommentMin}–{CommentMax} characters.");
            if (PlainText.LooksLikeMarkup(comment)) return EngagementOutcome.Invalid("Use plain text; HTML isn't allowed.");

            var isCustomer = callerId == e.CustomerId;
            var other = isCustomer ? e.ProgrammerId : e.CustomerId;
            e.Reviews.Add(new EngagementReview
            {
                ReviewerId = callerId,
                RevieweeId = other,
                Rating = input.Rating.Value,
                Comment = comment,
                CreatedAt = now
            });
            var who = isCustomer ? "The customer" : "The programmer";
            e.Events.Add(new EngagementEvent { ActorId = callerId, Type = "Reviewed", Message = $"{who} left a review.", CreatedAt = now });

            var both = e.Reviews.Count >= 2;
            if (both)
            {
                foreach (var party in new[] { e.CustomerId, e.ProgrammerId })
                    Notify(party, "Reviews are visible", $"Both reviews of \"{e.ProjectTitle}\" are now visible.", e.Id, now);
            }
            else
            {
                Notify(other, "You have a review waiting",
                    $"{who} reviewed \"{e.ProjectTitle}\". Leave yours to see it; both show together, or after {WindowDays} days.", e.Id, now);
            }

            try
            {
                await _context.SaveChangesAsync();
            }
            catch (DbUpdateException)
            {
                // The unique index on (engagement, reviewer) stops a second review sent at the same moment.
                _context.ChangeTracker.Clear();
                return EngagementOutcome.Conflict("You already reviewed this engagement.");
            }

            var message = both ? "Thanks. Both reviews are now visible." : "Thanks. Your review shows once the other side reviews, or when the window ends.";
            return EngagementOutcome.Ok(message, new { message, revealed = both });
        }

        private void Notify(int userId, string title, string message, int engagementId, DateTime now) =>
            _context.Notifications.Add(new Notification
            {
                UserId = userId,
                Title = title,
                Message = message,
                Type = "engagement",
                ReferenceId = engagementId,
                CreatedAt = now
            });

        private static object Dto(EngagementReview r, string reviewerName) => new
        {
            rating = r.Rating,
            comment = r.Comment,
            reviewerName,
            createdAt = r.CreatedAt
        };

        /// <summary>The review block of an engagement for one viewer; null until the engagement is completed.</summary>
        public static object? Section(Engagement e, int callerId, bool isParty, Func<int, string> nameOf, DateTime now)
        {
            if (e.Status != EngagementStatuses.Completed) return null;
            var revealed = Revealed(e, e.Reviews.Count, now);
            var byCustomer = e.Reviews.FirstOrDefault(r => r.ReviewerId == e.CustomerId);
            var byProgrammer = e.Reviews.FirstOrDefault(r => r.ReviewerId == e.ProgrammerId);
            var mine = isParty ? e.Reviews.FirstOrDefault(r => r.ReviewerId == callerId) : null;
            object? Visible(EngagementReview? r) => r != null && (revealed || r == mine) ? Dto(r, nameOf(r.ReviewerId)) : null;

            return new
            {
                windowEndsAt = WindowEnd(e),
                revealed,
                canReview = isParty && mine == null && !revealed,
                mineSubmitted = mine != null,
                otherSubmitted = isParty && e.Reviews.Any(r => r.ReviewerId != callerId),
                fromCustomer = Visible(byCustomer),
                fromProgrammer = Visible(byProgrammer)
            };
        }

        public static bool Pending(Engagement e, int callerId, DateTime now) =>
            e.Status == EngagementStatuses.Completed &&
            (e.CustomerId == callerId || e.ProgrammerId == callerId) &&
            !Revealed(e, e.Reviews.Count, now) &&
            e.Reviews.All(r => r.ReviewerId != callerId);

        // Reviews about a user that anyone may see: both sides reviewed, or the window ended.
        private static IQueryable<EngagementReview> VisibleAbout(AppDbContext context, DateTime now)
        {
            var cutoff = now.AddDays(-WindowDays);
            return context.EngagementReviews.AsNoTracking()
                .Where(r => r.Engagement!.CompletedAt <= cutoff || context.EngagementReviews.Count(o => o.EngagementId == r.EngagementId) >= 2);
        }

        public static async Task<Dictionary<int, ReviewSummary>> SummariesAsync(AppDbContext context, IReadOnlyCollection<int> userIds, DateTime now)
        {
            if (userIds.Count == 0) return new Dictionary<int, ReviewSummary>();
            var rows = await VisibleAbout(context, now)
                .Where(r => userIds.Contains(r.RevieweeId))
                .GroupBy(r => r.RevieweeId)
                .Select(g => new { UserId = g.Key, Average = g.Average(r => (double)r.Rating), Count = g.Count() })
                .ToListAsync();
            var result = userIds.Distinct().ToDictionary(id => id, _ => new ReviewSummary(null, 0));
            foreach (var row in rows) result[row.UserId] = new ReviewSummary(Math.Round(row.Average, 1), row.Count);
            return result;
        }

        public static async Task<ReviewSummary> SummaryAsync(AppDbContext context, int userId, DateTime now) =>
            (await SummariesAsync(context, new[] { userId }, now))[userId];

        /// <summary>Visible reviews about a user, newest first, each with the engagement's "criteria met n/m".</summary>
        public static async Task<object> ProfileAsync(AppDbContext context, int userId, DateTime now, int take = 20)
        {
            var summary = await SummaryAsync(context, userId, now);
            var rows = await VisibleAbout(context, now)
                .Where(r => r.RevieweeId == userId)
                .OrderByDescending(r => r.CreatedAt)
                .Take(take)
                .Select(r => new
                {
                    r.ReviewerId,
                    r.Rating,
                    r.Comment,
                    r.CreatedAt,
                    r.Engagement!.ProjectTitle,
                    CriteriaMet = r.Engagement.CriteriaMet ?? 0,
                    r.Engagement.CriteriaTotal
                })
                .ToListAsync();
            var ids = rows.Select(r => r.ReviewerId).Distinct().ToList();
            var names = await context.CustomerProfiles.AsNoTracking().Where(p => ids.Contains(p.UserId)).Select(p => new { p.UserId, p.Nickname })
                .Concat(context.ProgrammerProfiles.AsNoTracking().Where(p => ids.Contains(p.UserId)).Select(p => new { p.UserId, p.Nickname }))
                .ToListAsync();
            string NameOf(int id) => names.FirstOrDefault(n => n.UserId == id && !string.IsNullOrWhiteSpace(n.Nickname))?.Nickname ?? "DevLink member";

            return new
            {
                average = summary.Average,
                count = summary.Count,
                reviews = rows.Select(r => new
                {
                    rating = r.Rating,
                    comment = r.Comment,
                    createdAt = r.CreatedAt,
                    reviewerName = NameOf(r.ReviewerId),
                    projectTitle = r.ProjectTitle,
                    criteriaMet = r.CriteriaMet,
                    criteriaTotal = r.CriteriaTotal
                }).ToList()
            };
        }
    }
}
