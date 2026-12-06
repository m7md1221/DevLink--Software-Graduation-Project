using System.Threading.RateLimiting;
using DataBase;
using Microsoft.AspNetCore.SignalR;
using Microsoft.IdentityModel.JsonWebTokens;
using Services.Auth;
using Services.Security;

namespace Services.Realtime
{
    /// <summary>
    /// Runs before every hub call. A connection outlives the request that opened it, so the session is checked again
    /// (signed out, password changed or suspended since connecting means the call is refused and the connection closed),
    /// and each method takes from the same per-IP limit, with the same settings, as its HTTP route.
    /// </summary>
    public sealed class RealtimeHubFilter : IHubFilter
    {
        private static readonly IReadOnlyDictionary<string, string> MethodPolicies = new Dictionary<string, string>
        {
            [nameof(DevLinkHub.SendMessage)] = RateLimitPolicies.MessageWrite,
            [nameof(DevLinkHub.MarkRead)] = RateLimitPolicies.MessageRead
        };

        private readonly ISessionValidator _sessions;
        private readonly HubRateLimiter _limits;
        private readonly ILogger _log;

        public RealtimeHubFilter(ISessionValidator sessions, HubRateLimiter limits, ILoggerFactory logs)
        {
            _sessions = sessions;
            _limits = limits;
            _log = logs.CreateLogger("DevLink.Security");
        }

        public async ValueTask<object?> InvokeMethodAsync(HubInvocationContext invocation, Func<HubInvocationContext, ValueTask<object?>> next)
        {
            var context = invocation.Context;
            if (!await SessionStillValidAsync(context))
            {
                _log.LogInformation("Hub.SessionEnded {Method}", invocation.HubMethodName);
                context.Abort();
                throw new HubException("You have been signed out. Please sign in again.");
            }

            // Deny by default: a method without a listed limit cannot be called.
            if (!MethodPolicies.TryGetValue(invocation.HubMethodName, out var policy))
                throw new HubException("This call is not available.");

            var ip = context.GetHttpContext()?.Connection.RemoteIpAddress?.ToString() ?? "unknown";
            using var lease = _limits.Acquire(policy, ip);
            if (!lease.IsAcquired)
            {
                _log.LogWarning("Hub.RateLimited {Method}", invocation.HubMethodName);
                throw new HubException("Too many requests. Please wait 1 minute and try again.");
            }

            return await next(invocation);
        }

        private async Task<bool> SessionStillValidAsync(HubCallerContext context)
        {
            var user = context.User;
            if (user == null ||
                !int.TryParse(user.FindFirst(JwtRegisteredClaimNames.Sub)?.Value, out var userId) ||
                user.FindFirst(AuthClaims.SecurityStamp)?.Value is not { } stamp ||
                !Guid.TryParse(user.FindFirst(AuthClaims.SessionId)?.Value, out var sessionId))
                return false;

            var result = await _sessions.ValidateAsync(userId, stamp, sessionId, context.ConnectionAborted);
            return result.Check == SessionCheck.Valid && result.UserStatus != UserStatus.Suspended;
        }
    }

    /// <summary>
    /// Per-IP fixed windows for hub calls, read from the same RateLimits settings as the HTTP policies.
    /// Hub calls and HTTP calls each have their own window of that size.
    /// </summary>
    public sealed class HubRateLimiter : IDisposable
    {
        private readonly PartitionedRateLimiter<(string Policy, string Ip)> _limiter;

        public HubRateLimiter(IConfiguration configuration)
        {
            _limiter = PartitionedRateLimiter.Create<(string Policy, string Ip), (string, string)>(key =>
            {
                var (configKey, permits, window) = RateLimitPolicies.Defaults[key.Policy];
                var limit = Math.Max(1, configuration.GetValue($"RateLimits:{configKey}:PermitLimit", permits));
                var seconds = Math.Max(1, configuration.GetValue($"RateLimits:{configKey}:WindowSeconds", (int)window.TotalSeconds));
                return RateLimitPartition.GetFixedWindowLimiter(key, _ => new FixedWindowRateLimiterOptions
                {
                    PermitLimit = limit,
                    Window = TimeSpan.FromSeconds(seconds),
                    QueueLimit = 0,
                    AutoReplenishment = true
                });
            });
        }

        public RateLimitLease Acquire(string policy, string ip) => _limiter.AttemptAcquire((policy, ip));

        public void Dispose() => _limiter.Dispose();
    }
}
