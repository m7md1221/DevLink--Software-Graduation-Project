using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Services;
using Services.Auth;
using Services.Security;

namespace Controllers
{
    /// <summary>Dispute tools for admins on one engagement (P15). Every write is stored in the engagement's admin record.</summary>
    [Route("api/Admin/engagements/{id:int}")]
    [ApiController]
    [Authorize(Policy = AuthPolicies.AdminOnly)]
    public class AdminEngagementsController : ControllerBase
    {
        private readonly DisputeService _disputes;
        private readonly ICurrentUser _currentUser;

        public AdminEngagementsController(DisputeService disputes, ICurrentUser currentUser)
        {
            _disputes = disputes;
            _currentUser = currentUser;
        }

        private int CallerId => _currentUser.UserId!.Value;

        private IActionResult Reply(EngagementOutcome outcome) => outcome.Result switch
        {
            EngagementResult.NotFound => NotFound(new { message = outcome.Message }),
            EngagementResult.Forbidden => AuthProblem.Forbidden(HttpContext, outcome.Message),
            EngagementResult.Invalid => BadRequest(new { message = outcome.Message }),
            EngagementResult.Conflict => Conflict(new { message = outcome.Message }),
            _ => Ok(outcome.Body ?? new { message = outcome.Message })
        };

        // The private notes, messages and decisions so far, and the requirements a decision can name.
        [HttpGet("case")]
        public async Task<IActionResult> Case(int id) => Reply(await _disputes.Case(id));

        [HttpPost("notes")]
        [EnableRateLimiting(RateLimitPolicies.AdminCaseWrite)]
        public async Task<IActionResult> AddNote(int id, [FromBody] AdminTextInput input) => Reply(await _disputes.AddNote(id, CallerId, input));

        [HttpPost("message")]
        [EnableRateLimiting(RateLimitPolicies.AdminCaseWrite)]
        public async Task<IActionResult> MessageBoth(int id, [FromBody] AdminTextInput input) => Reply(await _disputes.MessageBoth(id, CallerId, input));

        [HttpPost("decisions")]
        [EnableRateLimiting(RateLimitPolicies.AdminCaseWrite)]
        public async Task<IActionResult> Decide(int id, [FromBody] DecisionInput input) => Reply(await _disputes.Decide(id, CallerId, input));
    }
}
