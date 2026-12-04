using DataBase;
using DataBase.Models;
using Microsoft.EntityFrameworkCore;
using Services.Security;

namespace Services
{
    public sealed class PortfolioInput
    {
        public string? Note { get; set; }
    }

    /// <summary>
    /// Verified portfolio: a programmer opts a completed engagement in, and its accepted requirements show on
    /// their profile. Entries can't be written by hand, so they show only work a customer accepted on DevLink.
    /// The customer's name, the amount and the messages are never part of an entry.
    /// </summary>
    public class PortfolioService
    {
        public const int NoteMax = 300;

        private readonly AppDbContext _context;

        public PortfolioService(AppDbContext context)
        {
            _context = context;
        }

        private async Task<(Engagement? E, EngagementOutcome? Refusal)> OwnCompletedAsync(int id, int callerId)
        {
            var e = await _context.Engagements.AsNoTracking().FirstOrDefaultAsync(x => x.Id == id);
            if (e == null) return (null, EngagementOutcome.NotFound);
            if (e.ProgrammerId != callerId)
                return (null, new EngagementOutcome(EngagementResult.Forbidden, "Only the programmer of this engagement can list it in a portfolio."));
            if (e.Status != EngagementStatuses.Completed)
                return (null, EngagementOutcome.Conflict("Only completed engagements can be listed in a portfolio."));
            return (e, null);
        }

        public async Task<EngagementOutcome> Show(int id, int callerId, PortfolioInput input)
        {
            var (e, refusal) = await OwnCompletedAsync(id, callerId);
            if (refusal != null) return refusal;

            var note = PlainText.Clean(input.Note);
            if (note.Length > NoteMax) return EngagementOutcome.Invalid($"Keep the note to {NoteMax} characters.");
            if (PlainText.LooksLikeMarkup(note)) return EngagementOutcome.Invalid("Use plain text; HTML isn't allowed.");

            var entry = await _context.EngagementPortfolioEntries.FirstOrDefaultAsync(p => p.EngagementId == id);
            if (entry == null)
            {
                entry = new EngagementPortfolioEntry { EngagementId = id, ProgrammerId = e!.ProgrammerId, CreatedAt = DateTime.UtcNow };
                _context.EngagementPortfolioEntries.Add(entry);
            }
            entry.Note = note.Length == 0 ? null : note;
            try
            {
                await _context.SaveChangesAsync();
            }
            catch (DbUpdateException)
            {
                return EngagementOutcome.Conflict("This engagement was just listed. Reload and try again.");
            }
            return EngagementOutcome.Ok("", new { message = "Shown on your profile.", listed = true, note = entry.Note });
        }

        public async Task<EngagementOutcome> Hide(int id, int callerId)
        {
            var (_, refusal) = await OwnCompletedAsync(id, callerId);
            if (refusal != null) return refusal;

            await _context.EngagementPortfolioEntries.Where(p => p.EngagementId == id).ExecuteDeleteAsync();
            return EngagementOutcome.Ok("", new { message = "Removed from your profile.", listed = false });
        }

        /// <summary>The caller's own listing state for one engagement, or null when it can't be listed.</summary>
        public static async Task<object?> StateAsync(AppDbContext context, Engagement e, int callerId)
        {
            if (e.ProgrammerId != callerId || e.Status != EngagementStatuses.Completed) return null;
            var entry = await context.EngagementPortfolioEntries.AsNoTracking().FirstOrDefaultAsync(p => p.EngagementId == e.Id);
            return new { listed = entry != null, note = entry?.Note };
        }

        /// <summary>A programmer's listed engagements with the requirements the customer accepted, newest first.</summary>
        public static async Task<List<object>> ForAsync(AppDbContext context, int programmerId)
        {
            var rows = await context.EngagementPortfolioEntries.AsNoTracking()
                .Where(p => p.ProgrammerId == programmerId && p.Engagement!.Status == EngagementStatuses.Completed && p.Engagement.ProgrammerId == programmerId)
                .Select(p => new
                {
                    p.EngagementId,
                    p.Engagement!.ProjectTitle,
                    p.Engagement.CompletedAt,
                    p.Engagement.CriteriaMet,
                    p.Engagement.CriteriaTotal,
                    p.Note,
                    Requirements = p.Engagement.Criteria
                        .Where(c => c.Status == EngagementCriterionStatuses.Accepted && !c.Waived)
                        .OrderBy(c => c.SortOrder)
                        .Select(c => c.Text)
                        .ToList()
                })
                .ToListAsync();

            return rows.OrderByDescending(r => r.CompletedAt).Select(r => (object)new
            {
                engagementId = r.EngagementId,
                projectTitle = r.ProjectTitle,
                completedAt = r.CompletedAt,
                criteriaMet = r.CriteriaMet ?? 0,
                criteriaTotal = r.CriteriaTotal,
                note = r.Note,
                requirements = r.Requirements
            }).ToList();
        }
    }
}
