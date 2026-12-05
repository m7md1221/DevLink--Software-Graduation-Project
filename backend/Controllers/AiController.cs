using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Services.Ai;
using Services.Auth;
using Services.Security;

namespace Controllers
{
    // Advisory suggestions only: no action here writes to the database.
    [Route("api/[controller]")]
    [ApiController]
    public class AiController : ControllerBase
    {
        private readonly AiService _ai;
        private readonly ICurrentUser _currentUser;

        public AiController(AiService ai, ICurrentUser currentUser)
        {
            _ai = ai;
            _currentUser = currentUser;
        }

        private int CallerId => _currentUser.UserId!.Value;

        private IActionResult Reply(AiOutcome outcome) => outcome.Result switch
        {
            AiResult.Ok => Ok(outcome.Body),
            AiResult.Unavailable => Ok(new { available = false, message = outcome.Message }),
            AiResult.Invalid => BadRequest(new { message = outcome.Message }),
            AiResult.NotFound => NotFound(new { message = outcome.Message }),
            AiResult.Forbidden => AuthProblem.Forbidden(HttpContext, outcome.Message),
            AiResult.Conflict => Conflict(new { message = outcome.Message }),
            _ => StatusCode(StatusCodes.Status429TooManyRequests, new { message = outcome.Message })
        };

        // Lets the app hide AI buttons when no key is set.
        [HttpGet("status")]
        [Authorize(Policy = AuthPolicies.MemberOnly)]
        public IActionResult Status() => Ok(new { available = _ai.Available });

        [HttpPost("scope-coach")]
        [Authorize(Policy = AuthPolicies.CustomerOnly)]
        [EnableRateLimiting(RateLimitPolicies.AiCall)]
        public async Task<IActionResult> ScopeCoach([FromBody] ScopeCoachInput input) =>
            Reply(await _ai.ScopeCoach(CallerId, input, HttpContext.RequestAborted));

        // The engagement's programmer, before sending a delivery. Advisory: it never submits anything.
        [HttpPost("engagements/{id}/precheck")]
        [Authorize(Policy = AuthPolicies.ProgrammerOnly)]
        [EnableRateLimiting(RateLimitPolicies.AiCall)]
        public async Task<IActionResult> Precheck(int id, [FromBody] PrecheckInput input) =>
            Reply(await _ai.Precheck(id, CallerId, input, HttpContext.RequestAborted));

        // The engagement's customer, while a delivery waits for review. Advisory: it never accepts or rejects.
        [HttpPost("engagements/{id}/review-summary")]
        [Authorize(Policy = AuthPolicies.CustomerOnly)]
        [EnableRateLimiting(RateLimitPolicies.AiCall)]
        public async Task<IActionResult> ReviewSummary(int id, [FromBody] AiLanguageInput? input) =>
            Reply(await _ai.ReviewSummary(id, CallerId, input ?? new AiLanguageInput(), HttpContext.RequestAborted));

        // Either party, while the work is in progress. The draft only fills the proposal form; sending stays a separate step.
        [HttpPost("engagements/{id}/change-draft")]
        [Authorize(Policy = AuthPolicies.NonAdmin)]
        [EnableRateLimiting(RateLimitPolicies.AiCall)]
        public async Task<IActionResult> ChangeDraft(int id, [FromBody] ChangeDraftInput input) =>
            Reply(await _ai.ChangeDraft(id, CallerId, input, HttpContext.RequestAborted));

        // Admins, once both revision rounds are used. Read-only: it never cancels or decides anything.
        [HttpPost("engagements/{id}/mediation-brief")]
        [Authorize(Policy = AuthPolicies.AdminOnly)]
        [EnableRateLimiting(RateLimitPolicies.AiCall)]
        public async Task<IActionResult> MediationBrief(int id) =>
            Reply(await _ai.MediationBrief(id, CallerId, HttpContext.RequestAborted));
    }
}
