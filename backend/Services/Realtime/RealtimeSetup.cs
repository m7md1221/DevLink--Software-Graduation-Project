using Microsoft.AspNetCore.Http.Connections;
using Microsoft.AspNetCore.SignalR;
using Microsoft.Extensions.Options;
using Services.Security;

namespace Services.Realtime
{
    public static class RealtimeSetup
    {
        /// <summary>The query parameter browsers must use for the token, because a WebSocket cannot send headers.</summary>
        public const string TokenQuery = "access_token";

        // A message body is at most 2,000 characters (up to 8 KB as UTF-8) plus JSON framing.
        public const long MaxReceiveBytes = 16 * 1024;

        public static IServiceCollection AddDevLinkRealtime(this IServiceCollection services)
        {
            services.AddSignalR(options =>
            {
                options.EnableDetailedErrors = false;
                options.MaximumReceiveMessageSize = MaxReceiveBytes;
                options.AddFilter<RealtimeHubFilter>();
            });
            services.AddSingleton<IUserIdProvider, RealtimeUserIdProvider>();
            services.AddSingleton<HubRateLimiter>();
            services.AddSingleton<RealtimeHubFilter>();
            services.AddSingleton<RealtimeSaveInterceptor>();
            services.AddSingleton<LiveConnections>();
            return services;
        }

        /// <summary>True for a request to the hub, the only path where a token is read from the query.</summary>
        public static bool IsHubRequest(HttpRequest request) => request.Path.StartsWithSegments(DevLinkHub.Path);

        /// <summary>
        /// Before authentication: refuse a hub request from a browser origin that is not on the CORS list (CORS does not
        /// cover WebSockets). Apps send no Origin. After authentication: drop the token from the query, so nothing later
        /// in the pipeline (logs, error pages) can see it.
        /// </summary>
        public static IApplicationBuilder UseDevLinkHubOriginCheck(this IApplicationBuilder app) =>
            app.Use(async (context, next) =>
            {
                if (IsHubRequest(context.Request) && context.Request.Headers.Origin is { Count: > 0 } origin)
                {
                    var allowed = context.RequestServices.GetRequiredService<IOptions<CorsSettings>>().Value.AllowedOrigins
                        .Select(CorsSettingsValidator.Normalize);
                    if (!allowed.Contains(origin.ToString(), StringComparer.OrdinalIgnoreCase))
                    {
                        context.Response.StatusCode = StatusCodes.Status403Forbidden;
                        return;
                    }
                }

                await next();
            });

        public static IApplicationBuilder UseDevLinkHubTokenScrub(this IApplicationBuilder app) =>
            app.Use(async (context, next) =>
            {
                if (IsHubRequest(context.Request) && context.Request.Query.ContainsKey(TokenQuery))
                {
                    var kept = context.Request.Query.Where(q => q.Key != TokenQuery)
                        .SelectMany(q => q.Value.Select(v => new KeyValuePair<string, string?>(q.Key, v)));
                    context.Request.QueryString = QueryString.Create(kept);
                }

                await next();
            });

        public static void MapDevLinkRealtime(this IEndpointRouteBuilder endpoints) =>
            endpoints.MapHub<DevLinkHub>(DevLinkHub.Path, options =>
            {
                options.Transports = HttpTransportType.WebSockets;
                // The connection ends when its access token expires; the client reconnects with a fresh one.
                options.CloseOnAuthenticationExpiration = true;
            }).RequireRateLimiting(RateLimitPolicies.HubConnect);
    }
}
