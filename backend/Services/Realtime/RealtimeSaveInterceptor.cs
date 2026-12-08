using System.Runtime.CompilerServices;
using DataBase;
using DataBase.Models;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;

namespace Services.Realtime
{
    /// <summary>
    /// Pushes live updates after a save succeeds, whichever service wrote the rows: a new notification tells its user to
    /// reload the bell; a new message goes to the engagement's two parties and tells the other one to reload unread counts;
    /// a read marker tells the reader's other tabs to do the same; a new support request tells the admins, and an admin's
    /// reply tells the member who asked. Pushes go to user ids only, never to open groups, so a
    /// connection receives events for its own engagements and notifications. A failed push is logged and never fails the save:
    /// clients still poll as a fallback.
    /// </summary>
    public sealed class RealtimeSaveInterceptor : SaveChangesInterceptor
    {
        private sealed class Pending
        {
            public readonly HashSet<int> NotifiedUsers = new();
            public readonly List<EngagementMessage> Messages = new();
            public readonly HashSet<int> Readers = new();
            public readonly HashSet<int> SupportReplies = new();
            public bool NewSupportRequest;
            public bool Any => NotifiedUsers.Count > 0 || Messages.Count > 0 || Readers.Count > 0 || SupportReplies.Count > 0 || NewSupportRequest;
        }

        private readonly ConditionalWeakTable<DbContext, Pending> _pending = new();
        private readonly IHubContext<DevLinkHub> _hub;
        private readonly ILogger<RealtimeSaveInterceptor> _log;

        public RealtimeSaveInterceptor(IHubContext<DevLinkHub> hub, ILogger<RealtimeSaveInterceptor> log)
        {
            _hub = hub;
            _log = log;
        }

        public override InterceptionResult<int> SavingChanges(DbContextEventData eventData, InterceptionResult<int> result)
        {
            Collect(eventData.Context);
            return result;
        }

        public override ValueTask<InterceptionResult<int>> SavingChangesAsync(DbContextEventData eventData, InterceptionResult<int> result, CancellationToken cancellationToken = default)
        {
            Collect(eventData.Context);
            return ValueTask.FromResult(result);
        }

        public override int SavedChanges(SaveChangesCompletedEventData eventData, int result)
        {
            PushAsync(eventData.Context, CancellationToken.None).GetAwaiter().GetResult();
            return result;
        }

        public override async ValueTask<int> SavedChangesAsync(SaveChangesCompletedEventData eventData, int result, CancellationToken cancellationToken = default)
        {
            await PushAsync(eventData.Context, CancellationToken.None);  // the save is done; a cancelled request must not undo its reply
            return result;
        }

        public override void SaveChangesFailed(DbContextErrorEventData eventData)
        {
            if (eventData.Context != null) _pending.Remove(eventData.Context);
        }

        public override Task SaveChangesFailedAsync(DbContextErrorEventData eventData, CancellationToken cancellationToken = default)
        {
            SaveChangesFailed(eventData);
            return Task.CompletedTask;
        }

        private void Collect(DbContext? context)
        {
            if (context == null) return;
            var pending = new Pending();
            foreach (var entry in context.ChangeTracker.Entries())
            {
                switch (entry.Entity)
                {
                    case Notification n when entry.State == EntityState.Added:
                        pending.NotifiedUsers.Add(n.UserId);
                        break;
                    case EngagementMessage m when entry.State == EntityState.Added:
                        pending.Messages.Add(m);
                        break;
                    case EngagementMessageRead r when entry.State is EntityState.Added or EntityState.Modified:
                        pending.Readers.Add(r.UserId);
                        break;
                    case SupportMessage s when entry.State == EntityState.Added:
                        pending.NewSupportRequest = true;
                        break;
                    case SupportMessage s when entry.State == EntityState.Modified && s.UserId is int asker &&
                                               entry.Property(nameof(SupportMessage.AdminReply)).IsModified:
                        pending.SupportReplies.Add(asker);
                        break;
                }
            }

            if (pending.Any) _pending.AddOrUpdate(context, pending);
            else _pending.Remove(context);
        }

        private async Task PushAsync(DbContext? context, CancellationToken cancellationToken)
        {
            if (context == null || !_pending.TryGetValue(context, out var pending)) return;
            _pending.Remove(context);

            try
            {
                foreach (var userId in pending.NotifiedUsers)
                    await _hub.Clients.User(userId.ToString()).SendAsync(DevLinkHub.NotificationEvent, cancellationToken);

                if (pending.Messages.Count > 0 && context is AppDbContext db)
                {
                    var ids = pending.Messages.Select(m => m.EngagementId).Distinct().ToList();
                    var parties = await db.Engagements.AsNoTracking()
                        .Where(e => ids.Contains(e.Id))
                        .Select(e => new { e.Id, e.CustomerId, e.ProgrammerId })
                        .ToDictionaryAsync(e => e.Id, cancellationToken);

                    foreach (var m in pending.Messages)
                    {
                        if (!parties.TryGetValue(m.EngagementId, out var e)) continue;
                        foreach (var userId in new[] { e.CustomerId, e.ProgrammerId })
                        {
                            var user = _hub.Clients.User(userId.ToString());
                            await user.SendAsync(DevLinkHub.MessageEvent, new
                            {
                                engagementId = m.EngagementId,
                                id = m.Id,
                                mine = m.SenderId == userId,
                                fromTeam = m.SenderId != e.CustomerId && m.SenderId != e.ProgrammerId,
                                body = m.Body,
                                createdAt = m.CreatedAt
                            }, cancellationToken);
                            if (m.SenderId != userId) await user.SendAsync(DevLinkHub.UnreadEvent, cancellationToken);
                        }
                    }
                }

                foreach (var userId in pending.Readers)
                    await _hub.Clients.User(userId.ToString()).SendAsync(DevLinkHub.UnreadEvent, cancellationToken);

                foreach (var userId in pending.SupportReplies)
                    await _hub.Clients.User(userId.ToString()).SendAsync(DevLinkHub.SupportEvent, cancellationToken);

                if (pending.NewSupportRequest && context is AppDbContext adminDb)
                {
                    var admins = await adminDb.Users.AsNoTracking().Where(u => u.UserType == "Admin").Select(u => u.Id).ToListAsync(cancellationToken);
                    foreach (var adminId in admins)
                        await _hub.Clients.User(adminId.ToString()).SendAsync(DevLinkHub.SupportEvent, cancellationToken);
                }
            }
            catch (Exception ex)
            {
                // Only the failure type: never message text or user data.
                _log.LogWarning("Realtime.PushFailed {FailureType}", ex.GetType().Name);
            }
        }
    }
}
