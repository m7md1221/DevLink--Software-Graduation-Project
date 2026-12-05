using System.Text.Json;
using System.Text.Json.Nodes;
using DataBase.Models;
using Microsoft.EntityFrameworkCore;

namespace Services.Ai
{
    public sealed class PrecheckInput
    {
        public List<PrecheckItem>? Items { get; set; }
        public string? Language { get; set; }
    }

    public sealed class PrecheckItem
    {
        public int CriterionId { get; set; }
        public string? Claim { get; set; }
        public string? Evidence { get; set; }
    }

    public sealed class AiLanguageInput
    {
        public string? Language { get; set; }
    }

    public partial class AiService
    {
        public const string Supported = "supported";
        public const string Weak = "weak";
        public const string Missing = "missing";

        private static JsonObject PrecheckSchema(int count) => AiSchema.Object(
            ("items", AiSchema.Array(AiSchema.Object(
                ("number", AiSchema.Integer(1, count)),
                ("verdict", AiSchema.Enum(Supported, Weak, Missing)),
                ("reason", AiSchema.String(1, 200))), count, count)));

        private static JsonObject ReviewSummarySchema(int count) => AiSchema.Object(
            ("overall", AiSchema.String(1, 400)),
            ("items", AiSchema.Array(AiSchema.Object(
                ("number", AiSchema.Integer(1, count)),
                ("summary", AiSchema.String(1, 300)),
                ("howToCheck", AiSchema.String(1, 200))), count, count)));

        private const string PrecheckTask =
            "You help a freelance programmer check a delivery before sending it to the customer. " +
            "The field \"criteria\" lists the numbered acceptance criteria still to deliver; each has the programmer's claim (Met, NotMet or none) and the evidence they wrote. " +
            "For every criterion return its number, a verdict and one short reason: " +
            "\"supported\" when the evidence lets the customer check the criterion (a specific link, screen, steps or a clear description that matches the criterion); " +
            "\"weak\" when the evidence is vague, generic, does not cover the whole criterion, or only says it is done; " +
            "\"missing\" when there is no evidence or it is unrelated. " +
            "Judge only whether the evidence supports the criterion; you cannot open links. In the reason, say what to add. " + LanguageRule;

        private const string ReviewSummaryTask =
            "You help a small-business customer with no technical background review a delivery. " +
            "The field \"criteria\" lists the numbered acceptance criteria under review, each with the programmer's claim and evidence; \"note\" is the programmer's overall note. " +
            "For every criterion return its number, a plain-language summary of what the programmer says was done, and one concrete way the customer can check it themselves. " +
            "Then give a short overall summary. Do not recommend accepting or rejecting; the customer decides. " + LanguageRule;

        // Unique numbers 1..count, each once, so every criterion gets exactly one answer.
        private static bool CoversEach(JsonElement items, int count)
        {
            var numbers = items.EnumerateArray().Select(i => i.GetProperty("number").GetInt32()).ToHashSet();
            return numbers.Count == count && numbers.All(n => n >= 1 && n <= count);
        }

        // ------------------------------------------------------------ Delivery pre-check (programmer)

        public async Task<AiOutcome> Precheck(int engagementId, int userId, PrecheckInput input, CancellationToken cancellationToken)
        {
            var e = await _db.Engagements.AsNoTracking().Include(x => x.Criteria).FirstOrDefaultAsync(x => x.Id == engagementId, cancellationToken);
            if (e == null) return AiOutcome.NotFound;
            if (e.ProgrammerId != userId) return AiOutcome.Forbidden;
            if (e.Status != EngagementStatuses.Active) return AiOutcome.Conflict("A delivery can be checked only before it is sent.");

            var open = e.Criteria.Where(c => c.Status is not (EngagementCriterionStatuses.Accepted or EngagementCriterionStatuses.Removed)).OrderBy(c => c.SortOrder).ToList();
            if (open.Count == 0) return AiOutcome.Conflict("There is nothing left to deliver.");

            var items = input.Items ?? new List<PrecheckItem>();
            if (items.Any(i => open.All(c => c.Id != i.CriterionId))) return AiOutcome.Invalid("An answer refers to a requirement that isn't open in this engagement.");
            if (items.GroupBy(i => i.CriterionId).Any(g => g.Count() > 1)) return AiOutcome.Invalid("Answer each requirement once.");
            if (items.Any(i => (i.Evidence?.Length ?? 0) > EngagementService.EvidenceMax))
                return AiOutcome.Invalid($"Evidence can be at most {EngagementService.EvidenceMax} characters.");
            if (items.Any(i => i.Claim != null && !DeliveryClaims.All.Contains(i.Claim))) return AiOutcome.Invalid("Choose Met or Not met.");

            var data = open.Select((c, index) =>
            {
                var item = items.FirstOrDefault(i => i.CriterionId == c.Id);
                return new { number = index + 1, criterion = Scrub(c.Text), claim = item?.Claim ?? "none", evidence = Scrub(item?.Evidence) };
            }).ToList();

            var prompt = new AiPrompt("delivery-precheck", Instructions(PrecheckTask, input.Language), Encode(new { criteria = data }), PrecheckSchema(open.Count));
            var (refused, value) = await CallAsync(userId, prompt, v => CoversEach(v.GetProperty("items"), open.Count), cancellationToken);
            if (refused != null) return refused;

            var result = value!.Value.GetProperty("items").EnumerateArray()
                .Select(i => (c: open[i.GetProperty("number").GetInt32() - 1], i))
                .OrderBy(x => x.c.SortOrder)
                .Select(x => new
                {
                    criterionId = x.c.Id,
                    order = x.c.SortOrder,
                    verdict = x.i.GetProperty("verdict").GetString(),
                    reason = x.i.GetProperty("reason").GetString()!.Trim()
                })
                .ToList();
            return Suggestion(new { items = result });
        }

        // ------------------------------------------------------------ Delivery summary (customer)

        public async Task<AiOutcome> ReviewSummary(int engagementId, int userId, AiLanguageInput input, CancellationToken cancellationToken)
        {
            var e = await _db.Engagements.AsNoTracking()
                .Include(x => x.Criteria)
                .Include(x => x.Deliveries).ThenInclude(d => d.Items)
                .FirstOrDefaultAsync(x => x.Id == engagementId, cancellationToken);
            if (e == null) return AiOutcome.NotFound;
            if (e.CustomerId != userId) return AiOutcome.Forbidden;
            if (e.Status != EngagementStatuses.Delivered) return AiOutcome.Conflict("There is no delivery waiting for your review.");

            var delivery = e.Deliveries.OrderByDescending(d => d.Round).First();
            var inReview = e.Criteria.Where(c => c.Status == EngagementCriterionStatuses.InReview).OrderBy(c => c.SortOrder).ToList();
            if (inReview.Count == 0) return AiOutcome.Conflict("There is no delivery waiting for your review.");

            var data = inReview.Select((c, index) =>
            {
                var item = delivery.Items.FirstOrDefault(i => i.CriterionId == c.Id);
                return new { number = index + 1, criterion = Scrub(c.Text), claim = item?.Claim ?? "none", evidence = Scrub(item?.Evidence) };
            }).ToList();

            var prompt = new AiPrompt("delivery-summary", Instructions(ReviewSummaryTask, input.Language),
                Encode(new { note = Scrub(delivery.Note), criteria = data }), ReviewSummarySchema(inReview.Count));
            var (refused, value) = await CallAsync(userId, prompt, v => CoversEach(v.GetProperty("items"), inReview.Count), cancellationToken);
            if (refused != null) return refused;

            var v = value!.Value;
            var result = v.GetProperty("items").EnumerateArray()
                .Select(i => (c: inReview[i.GetProperty("number").GetInt32() - 1], i))
                .OrderBy(x => x.c.SortOrder)
                .Select(x => new
                {
                    criterionId = x.c.Id,
                    order = x.c.SortOrder,
                    summary = x.i.GetProperty("summary").GetString()!.Trim(),
                    howToCheck = x.i.GetProperty("howToCheck").GetString()!.Trim()
                })
                .ToList();
            return Suggestion(new { overall = v.GetProperty("overall").GetString()!.Trim(), items = result });
        }
    }
}
