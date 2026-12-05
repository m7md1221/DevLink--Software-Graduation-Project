using DataBase;
using DataBase.Models;
using Microsoft.EntityFrameworkCore;

namespace Services
{
    /// <summary>
    /// A programmer's record on DevLink as plain counts, computed from completed engagements only:
    /// how many were accepted without a revision round, how many were delivered by the deadline, and
    /// how many requirements customers accepted. Counts, not a score, so a client can read them as facts.
    /// </summary>
    public sealed record TrackRecord(int Completed, int FirstRound, int OnTime, int OnTimeOutOf, int RequirementsAccepted)
    {
        public static readonly TrackRecord Empty = new(0, 0, 0, 0, 0);

        public object Dto() => new
        {
            completed = Completed,
            firstRound = FirstRound,
            onTime = OnTime,
            onTimeOutOf = OnTimeOutOf,
            requirementsAccepted = RequirementsAccepted
        };
    }

    public static class TrackRecordService
    {
        public static async Task<Dictionary<int, TrackRecord>> ForAsync(AppDbContext context, IReadOnlyCollection<int> programmerIds)
        {
            var result = programmerIds.Distinct().ToDictionary(id => id, _ => TrackRecord.Empty);
            if (result.Count == 0) return result;

            var rows = await context.Engagements.AsNoTracking()
                .Where(e => programmerIds.Contains(e.ProgrammerId) && e.Status == EngagementStatuses.Completed)
                .Select(e => new
                {
                    e.ProgrammerId,
                    e.RevisionsUsed,
                    e.DeadlineAt,
                    Accepted = e.CriteriaMet ?? 0,
                    // The programmer's last delivery: a slow review by the customer does not count against them.
                    LastDelivery = e.Deliveries.Max(d => (DateTime?)d.CreatedAt)
                })
                .ToListAsync();

            foreach (var group in rows.GroupBy(r => r.ProgrammerId))
            {
                var timed = group.Where(r => r.DeadlineAt != null && r.LastDelivery != null).ToList();
                result[group.Key] = new TrackRecord(
                    Completed: group.Count(),
                    FirstRound: group.Count(r => r.RevisionsUsed == 0),
                    OnTime: timed.Count(r => r.LastDelivery <= r.DeadlineAt),
                    OnTimeOutOf: timed.Count,
                    RequirementsAccepted: group.Sum(r => r.Accepted));
            }

            return result;
        }

        public static async Task<TrackRecord> ForAsync(AppDbContext context, int programmerId) =>
            (await ForAsync(context, new[] { programmerId }))[programmerId];
    }
}
