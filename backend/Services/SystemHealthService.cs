using System.Diagnostics;
using DataBase;
using Microsoft.EntityFrameworkCore;
using Services.Ai;
using Services.Realtime;
using Services.Security;

namespace Services
{
    /// <summary>
    /// The admin's system health view: is the API and database up, how busy the platform is right now, and what the
    /// security log shows for the last 24 hours. Counts and timings only: no emails, ids, IPs or event details.
    /// </summary>
    public sealed class SystemHealthService
    {
        private static readonly DateTime StartedAt = Process.GetCurrentProcess().StartTime.ToUniversalTime();

        private readonly AppDbContext _db;
        private readonly LiveConnections _live;
        private readonly EmailQueue _email;
        private readonly IEmailStatus _emailStatus;
        private readonly IAiClient _ai;

        public SystemHealthService(AppDbContext db, LiveConnections live, EmailQueue email, IEmailStatus emailStatus, IAiClient ai)
        {
            _db = db;
            _live = live;
            _email = email;
            _emailStatus = emailStatus;
            _ai = ai;
        }

        private async Task<string> EmailStatusAsync() => await _emailStatus.CheckAsync() switch
        {
            EmailState.NotConfigured => "notConfigured",
            EmailState.Working when !_emailStatus.LastSendFailed => "working",
            _ => "failing"
        };

        public async Task<object> Check()
        {
            var now = DateTime.UtcNow;

            var watch = Stopwatch.StartNew();
            bool databaseOk;
            try { databaseOk = await _db.Database.CanConnectAsync(); }
            catch { databaseOk = false; }
            watch.Stop();

            var email = new { status = await EmailStatusAsync(), waiting = _email.Waiting };

            // Without a database only the process figures can be reported.
            if (!databaseOk)
            {
                return new
                {
                    checkedAt = now,
                    api = new { startedAt = StartedAt, uptimeMinutes = (int)(now - StartedAt).TotalMinutes },
                    database = new { ok = false, ms = (int)watch.ElapsedMilliseconds },
                    live = new { connections = _live.Count },
                    email,
                    ai = new { configured = _ai.IsConfigured }
                };
            }

            var sessions = await _db.AuthSessions.AsNoTracking()
                .Where(s => s.Status == AuthSessionStatus.Active && s.AbsoluteExpiresAt > now)
                .GroupBy(s => s.ClientType)
                .Select(g => new { g.Key, Count = g.Count() })
                .ToListAsync();

            var since = now.AddHours(-24);
            string[] watched =
            {
                SecurityEventTypes.LoginFailed, SecurityEventTypes.LockedOut, SecurityEventTypes.RefreshTokenReuse,
                SecurityEventTypes.RateLimited, SecurityEventTypes.CsrfRejected
            };
            var events = await _db.SecurityEvents.AsNoTracking()
                .Where(e => e.OccurredAt >= since && watched.Contains(e.EventType))
                .GroupBy(e => e.EventType)
                .Select(g => new { g.Key, Count = g.Count() })
                .ToDictionaryAsync(g => g.Key, g => g.Count);
            int Of(string type) => events.TryGetValue(type, out var n) ? n : 0;

            var lockedNow = await _db.Users.CountAsync(u => u.LockoutEndAt != null && u.LockoutEndAt > now);
            var suspended = await _db.Users.CountAsync(u => u.Status == UserStatus.Suspended);

            return new
            {
                checkedAt = now,
                api = new { startedAt = StartedAt, uptimeMinutes = (int)(now - StartedAt).TotalMinutes },
                database = new { ok = true, ms = (int)watch.ElapsedMilliseconds },
                live = new { connections = _live.Count },
                sessions = new
                {
                    active = sessions.Sum(s => s.Count),
                    web = sessions.Where(s => s.Key == AuthClientType.Web).Sum(s => s.Count),
                    mobile = sessions.Where(s => s.Key == AuthClientType.Mobile).Sum(s => s.Count)
                },
                email,
                ai = new { configured = _ai.IsConfigured },
                security24h = new
                {
                    failedLogins = Of(SecurityEventTypes.LoginFailed),
                    lockouts = Of(SecurityEventTypes.LockedOut),
                    tokenReuse = Of(SecurityEventTypes.RefreshTokenReuse),
                    rateLimited = Of(SecurityEventTypes.RateLimited),
                    csrfRejected = Of(SecurityEventTypes.CsrfRejected)
                },
                accounts = new { lockedNow, suspended }
            };
        }
    }
}
