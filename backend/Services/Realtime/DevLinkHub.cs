using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;
using Services.Auth;

namespace Services.Realtime
{
    /// <summary>
    /// The live connection for signed-in members (P14). The server pushes new messages, unread counts and notifications;
    /// a client may also send and mark messages read here. Every call goes through MessageService, so the same
    /// participant check and length rules apply as over HTTP, and RealtimeHubFilter applies the same rate limits.
    /// </summary>
    [Authorize(Policy = AuthPolicies.MemberOnly)]
    public sealed class DevLinkHub : Hub
    {
        public const string Path = "/hubs/devlink";

        // Server-to-client event names. Payloads never carry emails.
        public const string MessageEvent = "message";
        public const string UnreadEvent = "unread";
        public const string NotificationEvent = "notification";
        // A support request changed: a new request (to admins) or an admin reply (to its sender). A hint only, no content.
        public const string SupportEvent = "support";

        private readonly MessageService _messages;
        private readonly LiveConnections _live;

        public DevLinkHub(MessageService messages, LiveConnections live)
        {
            _messages = messages;
            _live = live;
        }

        public override Task OnConnectedAsync()
        {
            _live.Opened();
            return base.OnConnectedAsync();
        }

        public override Task OnDisconnectedAsync(Exception? exception)
        {
            _live.Closed();
            return base.OnDisconnectedAsync(exception);
        }

        private int CallerId => int.Parse(Context.UserIdentifier!);

        public async Task<object?> SendMessage(int engagementId, string? body) =>
            Reply(await _messages.Send(engagementId, CallerId, new MessageInput { Body = body }));

        public async Task<object?> MarkRead(int engagementId, int lastSeenId) =>
            Reply(await _messages.MarkRead(engagementId, CallerId, new MessageReadInput { LastSeenId = lastSeenId }));

        // A refusal reaches the client as a HubException with the same message the HTTP route gives.
        private static object? Reply(EngagementOutcome outcome) =>
            outcome.Result == EngagementResult.Ok ? outcome.Body : throw new HubException(outcome.Message);
    }

    /// <summary>Connections are addressed by the token's subject (the user id), as the HTTP routes are.</summary>
    public sealed class RealtimeUserIdProvider : IUserIdProvider
    {
        public string? GetUserId(HubConnectionContext connection) =>
            connection.User?.FindFirst(Microsoft.IdentityModel.JsonWebTokens.JwtRegisteredClaimNames.Sub)?.Value;
    }
}
