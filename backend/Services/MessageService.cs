using DataBase;
using DataBase.Models;
using Microsoft.EntityFrameworkCore;
using Services.Security;

namespace Services
{
    public sealed class MessageInput
    {
        public string? Body { get; set; }
    }

    public sealed class MessageReadInput
    {
        public int LastSeenId { get; set; }
    }

    /// <summary>One plain-text thread per engagement, open only to its customer and programmer. Clients poll.</summary>
    public class MessageService
    {
        public const int BodyMax = 2000;
        public const int PageSize = 50;
        public const int PollMax = 100;

        private readonly AppDbContext _context;

        public MessageService(AppDbContext context)
        {
            _context = context;
        }

        private static readonly EngagementOutcome NotParticipant =
            new(EngagementResult.Forbidden, "Only the customer and the programmer of this engagement can read or send its messages.");

        private Task<Engagement?> PartiesAsync(int id) =>
            _context.Engagements.AsNoTracking().FirstOrDefaultAsync(e => e.Id == id);

        private static bool IsParty(Engagement e, int callerId) => e.CustomerId == callerId || e.ProgrammerId == callerId;

        // A message from neither party was written by a DevLink admin (P15) and is shown as from the DevLink team.
        private static bool IsTeam(Engagement e, int senderId) => !IsParty(e, senderId);

        // A cancelled engagement keeps its history but takes no new messages.
        private static bool CanSend(Engagement e) => e.Status != EngagementStatuses.Cancelled;

        /// <summary>The newest messages, or with <paramref name="after"/> only those newer than that id.</summary>
        public async Task<EngagementOutcome> List(int id, int callerId, int? after)
        {
            var e = await PartiesAsync(id);
            if (e == null) return EngagementOutcome.NotFound;
            if (!IsParty(e, callerId)) return NotParticipant;

            var query = _context.EngagementMessages.AsNoTracking().Where(m => m.EngagementId == id);
            var rows = after is { } a
                ? await query.Where(m => m.Id > a).OrderBy(m => m.Id).Take(PollMax).ToListAsync()
                : (await query.OrderByDescending(m => m.Id).Take(PageSize).ToListAsync()).OrderBy(m => m.Id).ToList();

            var other = callerId == e.CustomerId ? e.ProgrammerId : e.CustomerId;
            var otherRead = await _context.EngagementMessageReads.AsNoTracking()
                .Where(r => r.EngagementId == id && r.UserId == other).Select(r => (int?)r.LastReadMessageId).FirstOrDefaultAsync();

            return EngagementOutcome.Ok("", new
            {
                messages = rows.Select(m => new { id = m.Id, mine = m.SenderId == callerId, fromTeam = IsTeam(e, m.SenderId), body = m.Body, createdAt = m.CreatedAt }).ToList(),
                otherLastReadId = otherRead ?? 0,
                canSend = CanSend(e),
                maxLength = BodyMax
            });
        }

        public async Task<EngagementOutcome> Send(int id, int callerId, MessageInput input)
        {
            var e = await PartiesAsync(id);
            if (e == null) return EngagementOutcome.NotFound;
            if (!IsParty(e, callerId)) return NotParticipant;
            if (!CanSend(e)) return EngagementOutcome.Conflict("This engagement was cancelled, so it takes no new messages.");

            var body = PlainText.Clean(input.Body);
            if (body.Length == 0) return EngagementOutcome.Invalid("Write a message first.");
            if (body.Length > BodyMax) return EngagementOutcome.Invalid($"A message can have at most {BodyMax} characters.");
            if (PlainText.LooksLikeMarkup(body)) return EngagementOutcome.Invalid("Use plain text; HTML isn't allowed.");

            var now = DateTime.UtcNow;
            var message = new EngagementMessage { EngagementId = id, SenderId = callerId, Body = body, CreatedAt = now };
            _context.EngagementMessages.Add(message);
            await _context.SaveChangesAsync();
            await MarkReadAsync(id, callerId, message.Id, now);

            return EngagementOutcome.Ok("", new { id = message.Id, mine = true, body = message.Body, createdAt = message.CreatedAt });
        }

        public async Task<EngagementOutcome> MarkRead(int id, int callerId, MessageReadInput input)
        {
            var e = await PartiesAsync(id);
            if (e == null) return EngagementOutcome.NotFound;
            if (!IsParty(e, callerId)) return NotParticipant;

            // Never past the newest message, so a made-up id can't hide messages that arrive later.
            var newest = await _context.EngagementMessages.Where(m => m.EngagementId == id).MaxAsync(m => (int?)m.Id) ?? 0;
            await MarkReadAsync(id, callerId, Math.Min(input.LastSeenId, newest), DateTime.UtcNow);
            return EngagementOutcome.Ok("", new { unread = await UnreadInAsync(id, callerId) });
        }

        private async Task MarkReadAsync(int id, int userId, int lastSeen, DateTime now)
        {
            if (lastSeen <= 0) return;
            var row = await _context.EngagementMessageReads.FirstOrDefaultAsync(r => r.EngagementId == id && r.UserId == userId);
            if (row == null)
                _context.EngagementMessageReads.Add(new EngagementMessageRead { EngagementId = id, UserId = userId, LastReadMessageId = lastSeen, UpdatedAt = now });
            else if (lastSeen > row.LastReadMessageId)
            {
                row.LastReadMessageId = lastSeen;
                row.UpdatedAt = now;
            }
            else return;

            try
            {
                await _context.SaveChangesAsync();
            }
            catch (DbUpdateException)
            {
                // Another tab marked it at the same moment; its marker is at least as new.
                _context.ChangeTracker.Clear();
            }
        }

        private Task<int> UnreadInAsync(int id, int userId) =>
            _context.EngagementMessages.CountAsync(m => m.EngagementId == id && m.SenderId != userId &&
                m.Id > (_context.EngagementMessageReads.Where(r => r.EngagementId == id && r.UserId == userId).Select(r => (int?)r.LastReadMessageId).FirstOrDefault() ?? 0));

        /// <summary>Unread messages per engagement of a user; engagements with none are left out.</summary>
        public static async Task<Dictionary<int, int>> UnreadCountsAsync(AppDbContext context, int userId)
        {
            var rows = await context.EngagementMessages.AsNoTracking()
                .Where(m => m.SenderId != userId &&
                            (m.Engagement!.CustomerId == userId || m.Engagement.ProgrammerId == userId) &&
                            m.Id > (context.EngagementMessageReads.Where(r => r.EngagementId == m.EngagementId && r.UserId == userId)
                                .Select(r => (int?)r.LastReadMessageId).FirstOrDefault() ?? 0))
                .GroupBy(m => m.EngagementId)
                .Select(g => new { EngagementId = g.Key, Count = g.Count() })
                .ToListAsync();
            return rows.ToDictionary(r => r.EngagementId, r => r.Count);
        }

        public async Task<object> Unread(int callerId)
        {
            var counts = await UnreadCountsAsync(_context, callerId);
            return new
            {
                total = counts.Values.Sum(),
                engagements = counts.Select(c => new { id = c.Key, unread = c.Value }).ToList()
            };
        }
    }
}
