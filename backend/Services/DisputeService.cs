using DataBase;
using DataBase.Models;
using Microsoft.EntityFrameworkCore;
using Services.Security;

namespace Services
{
    public sealed class AdminTextInput
    {
        public string? Text { get; set; }
    }

    public sealed class DecisionInput
    {
        public string? Kind { get; set; }
        public int? CriterionId { get; set; }
        public string? Text { get; set; }
    }

    /// <summary>
    /// Admin tools for an engagement that needs help (P15): private notes, a message to both parties and a recorded
    /// decision. Every action is stored as an EngagementAdminEntry (who, when, what), which only admins can read.
    /// A decision records what the parties agreed; only a cancellation changes the engagement, through
    /// EngagementService.AdminCancel, so the rules and notices stay the same as the existing admin cancel.
    /// </summary>
    public class DisputeService
    {
        public const int TextMin = 5;
        public const int TextMax = 2000;
        public const int DecisionMin = 10;
        public const int DecisionMax = 1000;

        private readonly AppDbContext _context;
        private readonly EngagementService _engagements;

        public DisputeService(AppDbContext context, EngagementService engagements)
        {
            _context = context;
            _engagements = engagements;
        }

        private static bool IsClosed(Engagement e) => e.Status is EngagementStatuses.Completed or EngagementStatuses.Cancelled;

        private static (string? Text, EngagementOutcome? Error) Clean(string? value, int min, int max)
        {
            var text = PlainText.Clean(value);
            if (text.Length < min || text.Length > max) return (null, EngagementOutcome.Invalid($"Write {min}–{max} characters."));
            if (PlainText.LooksLikeMarkup(text)) return (null, EngagementOutcome.Invalid("Use plain text; HTML isn't allowed."));
            return (text, null);
        }

        private void Record(int engagementId, int adminId, string kind, string text, DateTime now, string? decisionKind = null, int? criterionId = null) =>
            _context.EngagementAdminEntries.Add(new EngagementAdminEntry
            {
                EngagementId = engagementId,
                AdminId = adminId,
                Kind = kind,
                DecisionKind = decisionKind,
                CriterionId = criterionId,
                Text = text,
                CreatedAt = now
            });

        private void Notify(Engagement e, string title, string message)
        {
            foreach (var party in new[] { e.CustomerId, e.ProgrammerId })
                _context.Notifications.Add(new Notification
                {
                    UserId = party,
                    Title = title,
                    Message = message,
                    Type = "engagement",
                    ReferenceId = e.Id,
                    CreatedAt = DateTime.UtcNow
                });
        }

        /// <summary>The admin record of an engagement, newest first, with the requirements a decision can refer to.</summary>
        public async Task<EngagementOutcome> Case(int id)
        {
            var e = await _context.Engagements.AsNoTracking().Include(x => x.Criteria).FirstOrDefaultAsync(x => x.Id == id);
            if (e == null) return EngagementOutcome.NotFound;

            var entries = await _context.EngagementAdminEntries.AsNoTracking()
                .Where(a => a.EngagementId == id)
                .OrderByDescending(a => a.Id)
                .Take(200)
                .Join(_context.Users, a => a.AdminId, u => u.Id, (a, u) => new { a, u.Email })
                .ToListAsync();
            var order = e.Criteria.ToDictionary(c => c.Id, c => c.SortOrder);

            return EngagementOutcome.Ok("", new
            {
                entries = entries.Select(x => new
                {
                    id = x.a.Id,
                    kind = x.a.Kind,
                    decisionKind = x.a.DecisionKind,
                    requirement = x.a.CriterionId is { } c && order.TryGetValue(c, out var n) ? n : (int?)null,
                    text = x.a.Text,
                    // Admin-only route: the acting admin is shown by email, as admins have no display name.
                    adminEmail = x.Email,
                    createdAt = x.a.CreatedAt
                }).ToList(),
                requirements = e.Criteria
                    .Where(c => c.Status != EngagementCriterionStatuses.Removed)
                    .OrderBy(c => c.SortOrder)
                    .Select(c => new { id = c.Id, order = c.SortOrder, text = c.Text })
                    .ToList(),
                canDecide = !IsClosed(e),
                canMessage = e.Status != EngagementStatuses.Cancelled,
                decisionKinds = DecisionKinds.All
            });
        }

        public async Task<EngagementOutcome> AddNote(int id, int adminId, AdminTextInput input)
        {
            if (!await _context.Engagements.AnyAsync(e => e.Id == id)) return EngagementOutcome.NotFound;
            var (text, error) = Clean(input.Text, TextMin, TextMax);
            if (error != null) return error;

            Record(id, adminId, AdminEntryKinds.Note, text!, DateTime.UtcNow);
            await _context.SaveChangesAsync();
            return EngagementOutcome.Ok("Note saved. Only admins can see it.");
        }

        /// <summary>Posts into the engagement's message thread, where both parties see it from "the DevLink team".</summary>
        public async Task<EngagementOutcome> MessageBoth(int id, int adminId, AdminTextInput input)
        {
            var e = await _context.Engagements.FirstOrDefaultAsync(x => x.Id == id);
            if (e == null) return EngagementOutcome.NotFound;
            if (e.Status == EngagementStatuses.Cancelled) return EngagementOutcome.Conflict("This engagement was cancelled, so it takes no new messages.");
            var (text, error) = Clean(input.Text, TextMin, MessageService.BodyMax);
            if (error != null) return error;

            var now = DateTime.UtcNow;
            _context.EngagementMessages.Add(new EngagementMessage { EngagementId = id, SenderId = adminId, Body = text!, CreatedAt = now });
            Record(id, adminId, AdminEntryKinds.Message, text!, now);
            Notify(e, "Message from the DevLink team", $"A DevLink admin wrote to both of you about \"{e.ProjectTitle}\". Open the engagement to read it.");
            await _context.SaveChangesAsync();
            return EngagementOutcome.Ok("Message sent to both parties.");
        }

        public async Task<EngagementOutcome> Decide(int id, int adminId, DecisionInput input)
        {
            var kind = DecisionKinds.All.FirstOrDefault(k => string.Equals(k, input.Kind?.Trim(), StringComparison.OrdinalIgnoreCase));
            if (kind == null) return EngagementOutcome.Invalid("Choose how the dispute was settled.");

            if (kind == DecisionKinds.Cancellation)
                return await _engagements.AdminCancel(id, adminId, new ReasonInput { Reason = input.Text });

            var e = await _context.Engagements.Include(x => x.Criteria).FirstOrDefaultAsync(x => x.Id == id);
            if (e == null) return EngagementOutcome.NotFound;
            if (IsClosed(e)) return EngagementOutcome.Conflict("This engagement is closed.");
            var (text, error) = Clean(input.Text, DecisionMin, DecisionMax);
            if (error != null) return error;

            EngagementCriterion? criterion = null;
            if (kind is DecisionKinds.AgreedWording or DecisionKinds.Waiver)
            {
                criterion = e.Criteria.FirstOrDefault(c => c.Id == input.CriterionId && c.Status != EngagementCriterionStatuses.Removed);
                if (criterion == null) return EngagementOutcome.Invalid("Choose the requirement this decision is about.");
            }

            // The admin's text ends the timeline sentence, so it gets exactly one closing mark.
            var ended = text!.Length > 0 && ".!?".Contains(text[^1]);
            var sentence = ended ? text : text + ".";
            var timeline = kind switch
            {
                DecisionKinds.AgreedWording => $"Decision recorded by a DevLink admin: both parties agree requirement {criterion!.SortOrder} means \"{text}\"{(ended ? "" : ".")}",
                DecisionKinds.Waiver => $"Decision recorded by a DevLink admin: both parties agree to waive requirement {criterion!.SortOrder}. {sentence}",
                _ => $"Decision recorded by a DevLink admin: both parties agree to change the scope. {sentence} The change applies once it is proposed and accepted under Scope changes."
            };

            var now = DateTime.UtcNow;
            e.UpdatedAt = now;
            _context.EngagementEvents.Add(new EngagementEvent { EngagementId = id, ActorId = adminId, Type = "AdminDecision", Message = timeline, CreatedAt = now });
            Record(id, adminId, AdminEntryKinds.Decision, text!, now, kind, criterion?.Id);
            Notify(e, "Decision recorded", $"A DevLink admin recorded a decision on \"{e.ProjectTitle}\". See the engagement's timeline.");
            try
            {
                await _context.SaveChangesAsync();
            }
            catch (DbUpdateConcurrencyException)
            {
                return EngagementOutcome.Conflict("Someone else changed this engagement at the same time. Reload and try again.");
            }

            return EngagementOutcome.Ok("Decision recorded. Both parties were notified.");
        }
    }
}
