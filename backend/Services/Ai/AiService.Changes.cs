using System.Text.Json;
using System.Text.Json.Nodes;
using DataBase.Models;
using Microsoft.EntityFrameworkCore;

namespace Services.Ai
{
    public sealed class ChangeDraftInput
    {
        public string? Idea { get; set; }
        public string? Language { get; set; }
    }

    public partial class AiService
    {
        public const int ChangeIdeaMin = 10;
        public const int ChangeIdeaMax = 1000;

        private static JsonObject ChangeDraftSchema(int count) => AiSchema.Object(
            ("kind", AiSchema.Enum(ScopeChangeKinds.Add, ScopeChangeKinds.Edit, ScopeChangeKinds.Remove, ScopeChangeKinds.Terms)),
            ("requirementNumber", AiSchema.Integer(0, count)),
            ("text", AiSchema.String(0, ProjectService.CriterionMaxLength)),
            ("reason", AiSchema.String(ScopeChangeService.ReasonMin, ScopeChangeService.ReasonMax)),
            ("extraDays", AiSchema.Integer(0, ProjectService.DeadlineMaxDays)),
            ("newAmount", AiSchema.Number(0, (double)ProjectService.BudgetLimit)),
            ("impact", AiSchema.String(5, 300)));

        private static JsonObject MediationSchema(int count) => AiSchema.Object(
            ("summary", AiSchema.String(1, 600)),
            ("points", AiSchema.Array(AiSchema.Object(
                ("number", AiSchema.Integer(1, count)),
                ("customerView", AiSchema.String(1, 300)),
                ("programmerView", AiSchema.String(1, 300)),
                ("gap", AiSchema.String(1, 300))), 0, count)),
            ("options", AiSchema.Array(AiSchema.String(5, 300), 1, 3)));

        private const string ChangeDraftTask =
            "You help one side of a freelance engagement write a scope change request for the other side to accept or decline. " +
            "\"requirements\" lists the agreed, numbered requirements; \"accepted\" ones are done and cannot be edited or removed. " +
            "\"agreedAmountUsd\" and \"durationDays\" are the current terms, and \"requestedChange\" is what the person wants, in their own words. Return: " +
            "kind: Add (a new requirement), Edit (new wording for one requirement), Remove (drop one requirement) or Terms (only money or time); " +
            "requirementNumber: the number of the requirement to edit or remove, or 0 for Add and Terms; " +
            "text: for Add and Edit the new requirement, one testable sentence of 10 to 300 characters, otherwise an empty string; " +
            "reason: a short, polite explanation for the other side; " +
            "extraDays: extra days the change needs, 0 if none; newAmount: the new total amount in US dollars if the price should change, 0 if not; " +
            "impact: one line on what the change means for time and budget. Be realistic and modest.";

        private const string MediationTask =
            "You prepare a neutral brief for a marketplace admin. The customer and the programmer of an engagement have used every revision round and still disagree. " +
            "\"requirements\" lists the numbered requirements with their status; \"rounds\" lists each delivery with the programmer's claim and evidence and the customer's decision and note per requirement. " +
            "Return: summary: what happened, neutrally, in a few sentences; " +
            "points: for each requirement still in dispute, the customer's view, the programmer's view and the gap between them; in the gap, compare the complaint with the requirement's exact wording and say plainly when the complaint asks for something the wording does not cover; " +
            "options: 1 to 3 fair ways forward, each specific to this dispute (name the requirement and what exactly would be checked or changed), using only what DevLink allows: " +
            "the two sides agree a precise wording and one final fix; the customer waives the requirement; a scope change both sides accept (wording, amount or deadline); " +
            "or cancelling the engagement by agreement or by the admin. " +
            "DevLink does not hold, move or refund money and has no escrow, so never suggest refunds, payments, penalties or bringing in another developer. " +
            "Use only facts in the data; where something is unclear, say so instead of guessing. Do not decide who is right and do not take any action.";

        // ------------------------------------------------------------ Scope change draft (either party)

        public async Task<AiOutcome> ChangeDraft(int engagementId, int userId, ChangeDraftInput input, CancellationToken cancellationToken)
        {
            var idea = input.Idea?.Trim() ?? "";
            if (idea.Length < ChangeIdeaMin || idea.Length > ChangeIdeaMax)
                return AiOutcome.Invalid($"Describe the change in {ChangeIdeaMin} to {ChangeIdeaMax} characters.");

            var e = await _db.Engagements.AsNoTracking().Include(x => x.Criteria).FirstOrDefaultAsync(x => x.Id == engagementId, cancellationToken);
            if (e == null) return AiOutcome.NotFound;
            if (e.CustomerId != userId && e.ProgrammerId != userId) return AiOutcome.Forbidden;
            if (e.Status != EngagementStatuses.Active) return AiOutcome.Conflict("Scope changes can be drafted only while the work is in progress.");

            var current = e.Criteria.Where(c => c.Status != EngagementCriterionStatuses.Removed).OrderBy(c => c.SortOrder).ToList();
            var data = new
            {
                requestedBy = e.CustomerId == userId ? "customer" : "programmer",
                requirements = current.Select((c, i) => new { number = i + 1, text = Scrub(c.Text), accepted = c.Status == EngagementCriterionStatuses.Accepted }),
                agreedAmountUsd = e.AgreedAmount,
                durationDays = e.DurationDays,
                requestedChange = Scrub(idea)
            };

            var prompt = new AiPrompt("change-draft", Instructions(ChangeDraftTask, ReplyInArabic(input.Idea, input.Language)), Encode(data), ChangeDraftSchema(current.Count));
            var (refused, value) = await CallAsync(userId, prompt, v => DraftMakesSense(v, current), cancellationToken);
            if (refused != null) return refused;

            var d = value!.Value;
            var number = d.GetProperty("requirementNumber").GetInt32();
            var criterion = number > 0 ? current[number - 1] : null;
            var days = d.GetProperty("extraDays").GetInt32();
            var amount = d.GetProperty("newAmount").GetDecimal();
            return Suggestion(new
            {
                kind = d.GetProperty("kind").GetString(),
                criterionId = criterion?.Id,
                criterionOrder = criterion?.SortOrder,
                text = d.GetProperty("text").GetString()!.Trim(),
                reason = d.GetProperty("reason").GetString()!.Trim(),
                extraDays = days > 0 ? days : (int?)null,
                newAmount = amount > 0 ? Math.Round(amount, 2) : (decimal?)null,
                impact = d.GetProperty("impact").GetString()!.Trim()
            });
        }

        // The same rules the proposal route applies, so a used draft can be sent as it is.
        private static bool DraftMakesSense(JsonElement d, List<EngagementCriterion> current)
        {
            var kind = d.GetProperty("kind").GetString();
            var number = d.GetProperty("requirementNumber").GetInt32();
            var text = d.GetProperty("text").GetString()!.Trim();
            var hasTerms = d.GetProperty("extraDays").GetInt32() > 0 || d.GetProperty("newAmount").GetDouble() > 0;
            bool Changeable() => number >= 1 && number <= current.Count && current[number - 1].Status != EngagementCriterionStatuses.Accepted;
            bool Wording() => text.Length >= ProjectService.CriterionMinLength && text.Length <= ProjectService.CriterionMaxLength;
            return kind switch
            {
                ScopeChangeKinds.Add => number == 0 && Wording(),
                ScopeChangeKinds.Edit => Changeable() && Wording(),
                ScopeChangeKinds.Remove => Changeable(),
                ScopeChangeKinds.Terms => number == 0 && hasTerms,
                _ => false
            };
        }

        // ------------------------------------------------------------ Mediation brief (admin)

        public async Task<AiOutcome> MediationBrief(int engagementId, int adminId, CancellationToken cancellationToken)
        {
            var e = await _db.Engagements.AsNoTracking()
                .Include(x => x.Criteria)
                .Include(x => x.Deliveries).ThenInclude(d => d.Items)
                .FirstOrDefaultAsync(x => x.Id == engagementId, cancellationToken);
            if (e == null) return AiOutcome.NotFound;
            if (e.RevisionsUsed < EngagementService.MaxRevisions || e.Status is not (EngagementStatuses.Active or EngagementStatuses.Delivered))
                return AiOutcome.Conflict("A mediation brief is for open engagements that have used every revision round.");

            var criteria = e.Criteria.Where(c => c.Status != EngagementCriterionStatuses.Removed).OrderBy(c => c.SortOrder).ToList();
            var number = criteria.Select((c, i) => (c.Id, n: i + 1)).ToDictionary(x => x.Id, x => x.n);
            var data = new
            {
                requirements = criteria.Select(c => new { number = number[c.Id], text = Scrub(c.Text), status = c.Status }),
                rounds = e.Deliveries.OrderBy(d => d.Round).Select(d => new
                {
                    round = d.Round,
                    note = Scrub(d.Note),
                    items = d.Items.Where(i => number.ContainsKey(i.CriterionId)).OrderBy(i => number[i.CriterionId]).Select(i => new
                    {
                        number = number[i.CriterionId],
                        claim = i.Claim,
                        evidence = Scrub(i.Evidence),
                        decision = i.Decision ?? "pending",
                        customerNote = Scrub(i.ReviewNote)
                    })
                }),
                cancellationRequested = e.CancellationRequestedBy == null ? null : e.CancellationRequestedBy == e.CustomerId ? "customer" : "programmer",
                cancellationReason = Scrub(e.CancellationReason)
            };

            var prompt = new AiPrompt("mediation-brief", Instructions(MediationTask, arabic: false), Encode(data), MediationSchema(criteria.Count));
            var (refused, value) = await CallAsync(adminId, prompt, v =>
            {
                var numbers = v.GetProperty("points").EnumerateArray().Select(p => p.GetProperty("number").GetInt32()).ToList();
                return numbers.Distinct().Count() == numbers.Count;
            }, cancellationToken);
            if (refused != null) return refused;

            var b = value!.Value;
            return Suggestion(new
            {
                summary = b.GetProperty("summary").GetString()!.Trim(),
                points = b.GetProperty("points").EnumerateArray()
                    .Select(p => (c: criteria[p.GetProperty("number").GetInt32() - 1], p))
                    .OrderBy(x => x.c.SortOrder)
                    .Select(x => new
                    {
                        criterionId = x.c.Id,
                        order = x.c.SortOrder,
                        customerView = x.p.GetProperty("customerView").GetString()!.Trim(),
                        programmerView = x.p.GetProperty("programmerView").GetString()!.Trim(),
                        gap = x.p.GetProperty("gap").GetString()!.Trim()
                    }),
                options = b.GetProperty("options").EnumerateArray().Select(o => o.GetString()!.Trim())
            });
        }
    }
}
