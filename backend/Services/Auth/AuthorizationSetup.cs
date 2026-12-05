using Microsoft.AspNetCore.Authorization;
using Services.Files;

namespace Services.Auth
{
    // ============================================================
    // Role policies (M2.7, M2_AUTH_DESIGN §7.1). The role always comes
    // from the access token; client-sent ids and `isAdmin` are never
    // consulted. Since M2.13 there is no development fallback: a request
    // without a valid token is refused on every protected route.
    // ============================================================
    public static class AuthPolicies
    {
        public const string AdminOnly = "AdminOnly";
        public const string CustomerOnly = "CustomerOnly";
        public const string ProgrammerOnly = "ProgrammerOnly";

        // Any signed-in role, admins included. Ownership is checked in the action.
        public const string MemberOnly = "MemberOnly";

        // A customer or a programmer, never an admin.
        public const string NonAdmin = "NonAdmin";

        // Images: a signed URL or an access token (design 7.3 case 4). No image route is anonymous (design 5.2).
        public const string SignedImageOrMember = "SignedImageOrMember";
    }

    public static class AuthorizationSetup
    {
        public static IServiceCollection AddDevLinkAuthorization(this IServiceCollection services)
        {
            services.AddHttpContextAccessor();
            services.AddScoped<ICurrentUser, CurrentUser>();
            services.AddSingleton<IAuthorizationHandler, SignedImageHandler>();
            services.AddSingleton<IAuthorizationMiddlewareResultHandler, SignedImageResultHandler>();

            services.AddAuthorization(options =>
            {
                // Deny by default (M2.7d): an action without an attribute needs a signed-in user.
                // A reflection test keeps every action explicit.
                options.FallbackPolicy = new AuthorizationPolicyBuilder().RequireAuthenticatedUser().Build();

                options.AddPolicy(AuthPolicies.AdminOnly, policy => policy.RequireAuthenticatedUser().RequireRole("Admin"));
                options.AddPolicy(AuthPolicies.CustomerOnly, policy => policy.RequireAuthenticatedUser().RequireRole("Customer"));
                options.AddPolicy(AuthPolicies.ProgrammerOnly, policy => policy.RequireAuthenticatedUser().RequireRole("Programmer"));
                options.AddPolicy(AuthPolicies.MemberOnly, policy => policy.RequireAuthenticatedUser().RequireRole("Customer", "Programmer", "Admin"));
                options.AddPolicy(AuthPolicies.NonAdmin, policy => policy.RequireAuthenticatedUser().RequireRole("Customer", "Programmer"));
                options.AddPolicy(AuthPolicies.SignedImageOrMember, policy => policy.AddRequirements(new SignedImageRequirement()));
            });

            return services;
        }
    }
}
