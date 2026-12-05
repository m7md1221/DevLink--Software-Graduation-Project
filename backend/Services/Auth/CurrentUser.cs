using Microsoft.IdentityModel.JsonWebTokens;

namespace Services.Auth
{
    // The signed-in caller, taken only from a validated access token (M2_AUTH_DESIGN §7.1–7.2).
    public interface ICurrentUser
    {
        bool IsAuthenticated { get; }

        int? UserId { get; }

        string? Role { get; }

        bool IsAdmin { get; }
    }

    public class CurrentUser : ICurrentUser
    {
        private readonly IHttpContextAccessor _accessor;

        public CurrentUser(IHttpContextAccessor accessor)
        {
            _accessor = accessor;
        }

        private HttpContext? Http => _accessor.HttpContext;

        public bool IsAuthenticated => Http?.User.Identity?.IsAuthenticated == true;

        public int? UserId => IsAuthenticated && int.TryParse(Http!.User.FindFirst(JwtRegisteredClaimNames.Sub)?.Value, out var id) ? id : null;

        public string? Role => IsAuthenticated ? Http!.User.FindFirst(AuthClaims.Role)?.Value : null;

        public bool IsAdmin => Role == "Admin";
    }
}
