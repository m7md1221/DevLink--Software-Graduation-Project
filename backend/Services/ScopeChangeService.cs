using DataBase;
using DataBase.Models;
using Microsoft.EntityFrameworkCore;
using Services.Security;

namespace Services
{
    public sealed class ScopeChangeInput
    {
        public string? Kind { get; set; }
        public int? CriterionId { get; set; }
        public string? Text { get; set; }
        public decimal? NewAmount { get; set; }
        public int? ExtraDays { get; set; }
        public string? Reason { get; set; }
    }

    /// <summary>
    /// Scope change requests on an active engagement. Either party proposes one change at a time; it applies
    /// only when the other party accepts, and each accepted change raises the scope version by one.
    /// </summary>
    public class ScopeChangeService
    {
        public const int ReasonMin = 5;
        public const int ReasonMax = 500;

        private const string ChangedMeanwhile = "This engagement changed while you were working. Reload it and try again.";

        private readonly AppDbContext _context;

        public ScopeChangeService(AppDbContext context)
        {
            _context = context;
        }

        private Task<Engagement?> LoadAsync(int id) =>
            _context.Engagements
                .Include(e => e.Criteria)
                .Include(e => e.ChangeRequests)
                .AsSplitQuery()
                .FirstOrDefaultAsync(e => e.Id == id);

        private static bool IsParty(Engagement e, int callerId) => e.CustomerId == callerId || e.ProgrammerId == callerId;

        private static int Version(Engagement e) => 1 + e.ChangeRequests.Count(c => c.Status == ScopeChangeStatuses.Accepted);

        private static string Who(Engagement e, int userId) => userId == e.CustomerId ? "The customer" : "The programmer";

        private static string Fit(string text, int max) => text.Length <= max ? text : text[..(max - 1)] + "…";

        private void Notify(int userId, string title, string message, int engagementId) =>
            _context.Notifications.Add(new Notification
            {
                UserId = userId,
                Title = title,
                Message = Fit(message, 500),
                Type = "engagement",
                ReferenceId = engagementId,
                CreatedAt = DateTime.UtcNow
            });

        private static void Log(Engagement e, int actorId, string type, string message, DateTime now) =>
            e.Events.Add(new EngagementEvent { ActorId = actorId, Type = type, Message = Fit(message, 500), CreatedAt = now });

        private async Task<EngagementOutcome?> SaveAsync()
        {
            try
            {
                await _context.SaveChangesAsync();
                return null;
            }
            catch (DbUpdateException)
            {
                _context.ChangeTracker.Clear();
                return EngagementOutcome.Conflict(ChangedMeanwhile);
            }
        }

        private static string? Blocked(Engagement e) => e.Status switch
        {
            EngagementStatuses.Completed or EngagementStatuses.Cancelled => "This engagement is closed.",
            EngagementStatuses.Delivered => "A delivery is waiting for review. Scope changes can be made once it is reviewed.",
            _ => null
        };

        // What the change does, in one line for the timeline and notifications.
        private static string Summary(EngagementChangeRequest c, EngagementCriterion? criterion, Engagement e)
        {
            var parts = new List<string>();
            switch (c.Kind)
            {
                case ScopeChangeKinds.Add: parts.Add($"add a requirement: \"{c.Text}\""); break;
                case ScopeChangeKinds.Edit: parts.Add($"change requirement {criterion?.SortOrder} to: \"{c.Text}\""); break;
                case ScopeChangeKinds.Remove: parts.Add($"remove requirement {criterion?.SortOrder}"); break;
            }
            if (c.NewAmount.HasValue)
                parts.Add(e.AgreedAmount.HasValue ? $"amount ${e.AgreedAmount.Value:0.##} → ${c.NewAmount.Value:0.##}" : $"amount ${c.NewAmount.Value:0.##}");
            if (c.ExtraDays.HasValue) parts.Add($"{c.ExtraDays} more {(c.ExtraDays == 1 ? "day" : "days")}");
            return string.Join("; ", parts);
        }

        private static int Live(Engagement e) => e.Criteria.Count(c => c.Status != EngagementCriterionStatuses.Removed);

        // Checks the change against the engagement as it is now; used on proposal and again on acceptance.
        private static string? Check(Engagement e, EngagementChangeRequest c, out EngagementCriterion? criterion)
        {
            criterion = null;
            if (c.Kind is ScopeChangeKinds.Edit or ScopeChangeKinds.Remove)
            {
                criterion = e.Criteria.FirstOrDefault(x => x.Id == c.CriterionId);
                if (criterion == null || criterion.Status == EngagementCriterionStatuses.Removed)
                    return "Choose a requirement of this engagement.";
                if (criterion.Status == EngagementCriterionStatuses.Accepted)
                    return $"Requirement {criterion.SortOrder} is already accepted and can't be changed.";
                if (c.Kind == ScopeChangeKinds.Edit && criterion.Text == c.Text) return "The new wording is the same as the current one.";
                if (c.Kind == ScopeChangeKinds.Remove && Live(e) <= 1) return "An engagement needs at least one requirement.";
            }
            if (c.Kind == ScopeChangeKinds.Add && Live(e) >= ProjectService.CriteriaMax)
                return $"An engagement can have at most {ProjectService.CriteriaMax} requirements.";
            if (c.ExtraDays.HasValue && (e.DurationDays ?? 0) + c.ExtraDays.Value > ProjectService.DeadlineMaxDays)
                return $"The total duration can't be more than {ProjectService.DeadlineMaxDays} days.";
            if (c.NewAmount.HasValue && c.NewAmount == e.AgreedAmount) return "The new amount is the same as the agreed one.";
            return null;
        }

        public async Task<EngagementOutcome> List(int id, int callerId, bool callerIsAdmin)
        {
            var e = await _context.Engagements.AsNoTracking()
                .Include(x => x.Criteria)
                .Include(x => x.ChangeRequests)
                .AsSplitQuery()
                .FirstOrDefaultAsync(x => x.Id == id);
            if (e == null) return EngagementOutcome.NotFound;
            var party = IsParty(e, callerId);
            if (!party && !callerIsAdmin) return EngagementOutcome.Forbidden;

            var open = Blocked(e) == null;
            var pending = e.ChangeRequests.FirstOrDefault(c => c.Status == ScopeChangeStatuses.Pending);
            return EngagementOutcome.Ok("", new
            {
                scopeVersion = Version(e),
                canPropose = party && open && pending == null,
                blockedReason = party ? Blocked(e) : null,
                changes = e.ChangeRequests.OrderByDescending(c => c.CreatedAt).ThenByDescending(c => c.Id).Select(c => new
                {
                    id = c.Id,
                    kind = c.Kind,
                    status = c.Status,
                    requestedByMe = c.RequestedBy == callerId,
                    requestedBy = c.RequestedBy == e.CustomerId ? "customer" : "programmer",
                    criterionId = c.CriterionId,
                    criterionOrder = e.Criteria.FirstOrDefault(x => x.Id == c.CriterionId)?.SortOrder,
                    text = c.Text,
                    oldText = c.OldText,
                    newAmount = c.NewAmount,
                    extraDays = c.ExtraDays,
                    reason = c.Reason,
                    scopeVersion = c.ScopeVersion,
                    createdAt = c.CreatedAt,
                    decidedAt = c.DecidedAt,
                    canDecide = party && open && c.Status == ScopeChangeStatuses.Pending && c.RequestedBy != callerId,
                    canWithdraw = party && c.Status == ScopeChangeStatuses.Pending && c.RequestedBy == callerId
                }).ToList()
            });
        }

        public async Task<EngagementOutcome> Propose(int id, int callerId, ScopeChangeInput input)
        {
            var e = await LoadAsync(id);
            if (e == null) return EngagementOutcome.NotFound;
            if (!IsParty(e, callerId)) return EngagementOutcome.Forbidden;
            if (Blocked(e) is { } blocked) return EngagementOutcome.Conflict(blocked);
            if (e.ChangeRequests.Any(c => c.Status == ScopeChangeStatuses.Pending))
                return EngagementOutcome.Conflict("A scope change is already waiting for an answer.");

            var kind = ScopeChangeKinds.All.FirstOrDefault(k => string.Equals(k, input.Kind?.Trim(), StringComparison.OrdinalIgnoreCase));
            if (kind == null) return EngagementOutcome.Invalid("Choose what to change: add, edit or remove a requirement, or change the terms.");

            var reason = PlainText.Clean(input.Reason);
            if (reason.Length < ReasonMin || reason.Length > ReasonMax)
                return EngagementOutcome.Invalid($"Explain the change in {ReasonMin}–{ReasonMax} characters.");
            if (PlainText.LooksLikeMarkup(reason)) return EngagementOutcome.Invalid("Use plain text; HTML isn't allowed.");

            string? text = null;
            if (kind is ScopeChangeKinds.Add or ScopeChangeKinds.Edit)
            {
                text = PlainText.Clean(input.Text);
                if (text.Length < ProjectService.CriterionMinLength || text.Length > ProjectService.CriterionMaxLength)
                    return EngagementOutcome.Invalid($"Write the requirement in {ProjectService.CriterionMinLength}–{ProjectService.CriterionMaxLength} characters.");
                if (PlainText.LooksLikeMarkup(text)) return EngagementOutcome.Invalid("Use plain text; HTML isn't allowed.");
            }

            if (input.NewAmount is { } amount && (amount <= 0 || amount > ProjectService.BudgetLimit))
                return EngagementOutcome.Invalid("Enter a new amount above 0 and at most 1,000,000.");
            if (input.ExtraDays is { } days && (days < 1 || days > ProjectService.DeadlineMaxDays))
                return EngagementOutcome.Invalid($"Enter 1–{ProjectService.DeadlineMaxDays} extra days.");
            if (kind == ScopeChangeKinds.Terms && input.NewAmount == null && input.ExtraDays == null)
                return EngagementOutcome.Invalid("Give a new amount, extra days, or both.");

            var change = new EngagementChangeRequest
            {
                RequestedBy = callerId,
                Kind = kind,
                CriterionId = kind is ScopeChangeKinds.Edit or ScopeChangeKinds.Remove ? input.CriterionId : null,
                Text = text,
                NewAmount = input.NewAmount,
                ExtraDays = input.ExtraDays,
                Reason = reason,
                CreatedAt = DateTime.UtcNow
            };
            if (Check(e, change, out var criterion) is { } problem) return EngagementOutcome.Invalid(problem);
            change.OldText = criterion?.Text;

            var now = change.CreatedAt;
            e.ChangeRequests.Add(change);
            e.UpdatedAt = now;
            var summary = Summary(change, criterion, e);
            Log(e, callerId, "ScopeChangeProposed", $"{Who(e, callerId)} proposed a scope change: {summary}. Reason: {reason}", now);
            Notify(callerId == e.CustomerId ? e.ProgrammerId : e.CustomerId, "Scope change proposed",
                $"{Who(e, callerId)} proposed a change to \"{e.ProjectTitle}\": {summary}. Open the engagement to accept or decline.", e.Id);
            return await SaveAsync() ?? EngagementOutcome.Ok("", new { message = "Your scope change was sent. It applies once the other party accepts.", id = change.Id });
        }

        public async Task<EngagementOutcome> Decide(int id, int changeId, int callerId, bool accept)
        {
            var e = await LoadAsync(id);
            if (e == null) return EngagementOutcome.NotFound;
            if (!IsParty(e, callerId)) return EngagementOutcome.Forbidden;
            var change = e.ChangeRequests.FirstOrDefault(c => c.Id == changeId);
            if (change == null) return new EngagementOutcome(EngagementResult.NotFound, "Scope change not found");
            if (change.Status != ScopeChangeStatuses.Pending) return EngagementOutcome.Conflict("This scope change was already answered or withdrawn.");
            if (change.RequestedBy == callerId)
                return new EngagementOutcome(EngagementResult.Forbidden, "The other party answers your scope change.");
            if (Blocked(e) is { } blocked) return EngagementOutcome.Conflict(blocked);

            var now = DateTime.UtcNow;
            change.DecidedBy = callerId;
            change.DecidedAt = now;
            e.UpdatedAt = now;

            if (!accept)
            {
                change.Status = ScopeChangeStatuses.Declined;
                var current = e.Criteria.FirstOrDefault(c => c.Id == change.CriterionId);
                Log(e, callerId, "ScopeChangeDeclined", $"{Who(e, callerId)} declined the scope change: {Summary(change, current, e)}. The agreed scope stays as it was.", now);
                Notify(change.RequestedBy, "Scope change declined", $"Your proposed change to \"{e.ProjectTitle}\" was declined. The agreed scope stays as it was.", e.Id);
                return await SaveAsync() ?? EngagementOutcome.Ok("", new { message = "You declined the change. The agreed scope stays as it was.", scopeVersion = Version(e) });
            }

            if (Check(e, change, out var criterion) is { } problem) return EngagementOutcome.Conflict(problem);
            var summary = Summary(change, criterion, e);

            switch (change.Kind)
            {
                case ScopeChangeKinds.Add:
                    e.Criteria.Add(new EngagementCriterion
                    {
                        SortOrder = e.Criteria.Count == 0 ? 1 : e.Criteria.Max(c => c.SortOrder) + 1,
                        Text = change.Text!,
                        Status = EngagementCriterionStatuses.Open
                    });
                    break;
                case ScopeChangeKinds.Edit:
                    change.OldText = criterion!.Text;
                    criterion.Text = change.Text!;
                    break;
                case ScopeChangeKinds.Remove:
                    change.OldText = criterion!.Text;
                    criterion.Status = EngagementCriterionStatuses.Removed;
                    break;
            }
            if (change.NewAmount.HasValue) e.AgreedAmount = change.NewAmount;
            if (change.ExtraDays is { } extra)
            {
                e.DurationDays = (e.DurationDays ?? 0) + extra;
                if (e.DeadlineAt.HasValue) e.DeadlineAt = e.DeadlineAt.Value.AddDays(extra);
            }
            e.CriteriaTotal = Live(e);

            change.Status = ScopeChangeStatuses.Accepted;
            change.ScopeVersion = Version(e);
            Log(e, callerId, "ScopeChanged", $"Scope version {change.ScopeVersion} agreed by both parties: {summary}.", now);
            Notify(change.RequestedBy, "Scope change accepted",
                $"Your change to \"{e.ProjectTitle}\" was accepted. Scope version {change.ScopeVersion} now applies.", e.Id);
            return await SaveAsync() ?? EngagementOutcome.Ok("", new { message = $"Accepted. Scope version {change.ScopeVersion} now applies.", scopeVersion = change.ScopeVersion });
        }

        public async Task<EngagementOutcome> Withdraw(int id, int changeId, int callerId)
        {
            var e = await LoadAsync(id);
            if (e == null) return EngagementOutcome.NotFound;
            if (!IsParty(e, callerId)) return EngagementOutcome.Forbidden;
            var change = e.ChangeRequests.FirstOrDefault(c => c.Id == changeId);
            if (change == null) return new EngagementOutcome(EngagementResult.NotFound, "Scope change not found");
            if (change.RequestedBy != callerId) return new EngagementOutcome(EngagementResult.Forbidden, "Only the person who proposed a change can withdraw it.");
            if (change.Status != ScopeChangeStatuses.Pending) return EngagementOutcome.Conflict("This scope change was already answered or withdrawn.");

            var now = DateTime.UtcNow;
            change.Status = ScopeChangeStatuses.Withdrawn;
            change.DecidedBy = callerId;
            change.DecidedAt = now;
            e.UpdatedAt = now;
            Log(e, callerId, "ScopeChangeWithdrawn", $"{Who(e, callerId)} withdrew a proposed scope change.", now);
            return await SaveAsync() ?? EngagementOutcome.Ok("", new { message = "You withdrew the change." });
        }
    }
}
