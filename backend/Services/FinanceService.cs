using DataBase;
using Microsoft.EntityFrameworkCore;
using DataBase.Models;

namespace Services
{
    /// <summary>
    /// Reporting on the amounts parties agree in their engagements (P16). No money passes through DevLink: the
    /// figures are what customer and programmer agreed, and they pay each other directly.
    /// </summary>
    public class FinanceService
    {
        public const string PaymentNote = "DevLink does not process payments. Amounts are what the two parties agreed; they pay each other directly.";
        public const int Months = 12;

        private readonly AppDbContext _context;

        public FinanceService(AppDbContext context) => _context = context;

        private static bool IsActive(string status) => status is EngagementStatuses.Active or EngagementStatuses.Delivered;

        private sealed record Group(string Status, string? Domain, int Year, int Month, int Count, int WithAmount, decimal Value);

        private static object Bucket(IEnumerable<Group> groups) => new
        {
            count = groups.Sum(g => g.Count),
            value = groups.Sum(g => g.Value)
        };

        private static decimal? Average(IEnumerable<Group> groups)
        {
            var priced = groups.Sum(g => g.WithAmount);
            return priced == 0 ? null : Math.Round(groups.Sum(g => g.Value) / priced, 2);
        }

        /// <summary>Platform-wide figures for admins: totals by state, averages, and breakdowns by domain and start month.</summary>
        public async Task<object> Overview(DateTime? asOf = null)
        {
            // Grouped in the database, so the result stays small however many engagements there are.
            var groups = (await _context.Engagements.AsNoTracking()
                    .GroupBy(e => new { e.Status, e.Post!.Domain, e.CreatedAt.Year, e.CreatedAt.Month })
                    .Select(g => new
                    {
                        g.Key.Status,
                        g.Key.Domain,
                        g.Key.Year,
                        g.Key.Month,
                        Count = g.Count(),
                        WithAmount = g.Count(e => e.AgreedAmount != null),
                        Value = g.Sum(e => e.AgreedAmount ?? 0m)
                    })
                    .ToListAsync())
                .Select(g => new Group(g.Status, g.Domain, g.Year, g.Month, g.Count, g.WithAmount, g.Value))
                .ToList();

            var active = groups.Where(g => IsActive(g.Status)).ToList();
            var completed = groups.Where(g => g.Status == EngagementStatuses.Completed).ToList();
            var cancelled = groups.Where(g => g.Status == EngagementStatuses.Cancelled).ToList();
            var live = active.Concat(completed).ToList();

            var byDomain = ProjectDomains.All.Select(d =>
            {
                bool inDomain(Group g) => (ProjectDomains.Normalize(g.Domain) ?? ProjectDomains.Other) == d;
                return new
                {
                    domain = d,
                    active = Bucket(active.Where(inDomain)),
                    completed = Bucket(completed.Where(inDomain)),
                    average = Average(live.Where(inDomain))
                };
            }).ToList();

            // The last twelve months by the month work started, cancelled engagements left out, oldest first.
            var now = asOf ?? DateTime.UtcNow;
            var first = new DateTime(now.Year, now.Month, 1).AddMonths(-(Months - 1));
            var byMonth = Enumerable.Range(0, Months).Select(i =>
            {
                var m = first.AddMonths(i);
                var inMonth = live.Where(g => g.Year == m.Year && g.Month == m.Month).ToList();
                return new { month = $"{m:yyyy-MM}", started = inMonth.Sum(g => g.Count), value = inMonth.Sum(g => g.Value) };
            }).ToList();

            return new
            {
                note = PaymentNote,
                engagements = groups.Sum(g => g.Count),
                withoutAmount = groups.Sum(g => g.Count - g.WithAmount),
                active = Bucket(active),
                completed = Bucket(completed),
                cancelled = Bucket(cancelled),
                averageAgreed = Average(live),
                averageCompleted = Average(completed),
                byDomain,
                byMonth
            };
        }

        /// <summary>The caller's own totals, as customer or programmer. Nobody else's figures are ever included.</summary>
        public async Task<object> Mine(int userId)
        {
            var rows = await _context.Engagements.AsNoTracking()
                .Where(e => e.CustomerId == userId || e.ProgrammerId == userId)
                .GroupBy(e => e.Status)
                .Select(g => new { Status = g.Key, Count = g.Count(), WithAmount = g.Count(e => e.AgreedAmount != null), Value = g.Sum(e => e.AgreedAmount ?? 0m) })
                .ToListAsync();
            var groups = rows.Select(r => new Group(r.Status, null, 0, 0, r.Count, r.WithAmount, r.Value)).ToList();
            var completed = groups.Where(g => g.Status == EngagementStatuses.Completed).ToList();

            return new
            {
                note = PaymentNote,
                active = Bucket(groups.Where(g => IsActive(g.Status))),
                completed = Bucket(completed),
                averageCompleted = Average(completed)
            };
        }
    }
}
