using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Services;
using Services.Auth;
using Services.Security;

namespace Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class EngagementsController : ControllerBase
    {
        private readonly EngagementService _engagements;
        private readonly ReviewService _reviews;
        private readonly MessageService _messages;
        private readonly ScopeChangeService _changes;
        private readonly PortfolioService _portfolio;
        private readonly ICurrentUser _currentUser;

        public EngagementsController(EngagementService engagements, ReviewService reviews, MessageService messages, ScopeChangeService changes, PortfolioService portfolio, ICurrentUser currentUser)
        {
            _engagements = engagements;
            _reviews = reviews;
            _messages = messages;
            _changes = changes;
            _portfolio = portfolio;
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

        [HttpGet("mine")]
        [Authorize(Policy = AuthPolicies.MemberOnly)]
        public async Task<IActionResult> Mine() => Ok(new { engagements = await _engagements.Mine(CallerId) });

        // The caller's own agreed amounts, shown on their profile (P16).
        [HttpGet("totals")]
        [Authorize(Policy = AuthPolicies.NonAdmin)]
        public async Task<IActionResult> Totals([FromServices] FinanceService finance) => Ok(await finance.Mine(CallerId));

        // The two parties, and admins for reading.
        [HttpGet("{id}")]
        [Authorize(Policy = AuthPolicies.MemberOnly)]
        public async Task<IActionResult> Get(int id) => Reply(await _engagements.Get(id, CallerId, _currentUser.IsAdmin, ServerText.Language(Request)));

        [HttpPost("{id}/deliveries")]
        [Authorize(Policy = AuthPolicies.ProgrammerOnly)]
        public async Task<IActionResult> Deliver(int id, [FromBody] DeliveryInput input) =>
            Reply(await _engagements.Deliver(id, CallerId, input));

        [HttpPost("{id}/review")]
        [Authorize(Policy = AuthPolicies.CustomerOnly)]
        public async Task<IActionResult> Review(int id, [FromBody] ReviewInput input) =>
            Reply(await _engagements.Review(id, CallerId, input));

        // Each party reviews a completed engagement once; the two reviews show together.
        [HttpPost("{id}/reviews")]
        [Authorize(Policy = AuthPolicies.MemberOnly)]
        [EnableRateLimiting(RateLimitPolicies.ReviewWrite)]
        public async Task<IActionResult> SubmitReview(int id, [FromBody] EngagementReviewInput input) =>
            Reply(await _reviews.Submit(id, CallerId, input));

        // One plain-text thread per engagement, for its two parties only. Clients poll with ?after=<last id>.
        [HttpGet("{id}/messages")]
        [Authorize(Policy = AuthPolicies.MemberOnly)]
        public async Task<IActionResult> Messages(int id, [FromQuery] int? after) => Reply(await _messages.List(id, CallerId, after));

        [HttpPost("{id}/messages")]
        [Authorize(Policy = AuthPolicies.MemberOnly)]
        [EnableRateLimiting(RateLimitPolicies.MessageWrite)]
        public async Task<IActionResult> SendMessage(int id, [FromBody] MessageInput input) => Reply(await _messages.Send(id, CallerId, input));

        [HttpPost("{id}/messages/read")]
        [Authorize(Policy = AuthPolicies.MemberOnly)]
        [EnableRateLimiting(RateLimitPolicies.MessageRead)]
        public async Task<IActionResult> MarkMessagesRead(int id, [FromBody] MessageReadInput input) => Reply(await _messages.MarkRead(id, CallerId, input));

        [HttpGet("messages/unread")]
        [Authorize(Policy = AuthPolicies.MemberOnly)]
        public async Task<IActionResult> UnreadMessages() => Ok(await _messages.Unread(CallerId));

        // Scope changes: either party proposes, the other accepts or declines; parties (and admins, for reading) only.
        [HttpGet("{id}/changes")]
        [Authorize(Policy = AuthPolicies.MemberOnly)]
        public async Task<IActionResult> ScopeChanges(int id) => Reply(await _changes.List(id, CallerId, _currentUser.IsAdmin));

        [HttpPost("{id}/changes")]
        [Authorize(Policy = AuthPolicies.NonAdmin)]
        [EnableRateLimiting(RateLimitPolicies.ScopeChangeWrite)]
        public async Task<IActionResult> ProposeScopeChange(int id, [FromBody] ScopeChangeInput input) =>
            Reply(await _changes.Propose(id, CallerId, input));

        [HttpPost("{id}/changes/{changeId}/accept")]
        [Authorize(Policy = AuthPolicies.NonAdmin)]
        [EnableRateLimiting(RateLimitPolicies.ScopeChangeWrite)]
        public async Task<IActionResult> AcceptScopeChange(int id, int changeId) =>
            Reply(await _changes.Decide(id, changeId, CallerId, accept: true));

        [HttpPost("{id}/changes/{changeId}/decline")]
        [Authorize(Policy = AuthPolicies.NonAdmin)]
        [EnableRateLimiting(RateLimitPolicies.ScopeChangeWrite)]
        public async Task<IActionResult> DeclineScopeChange(int id, int changeId) =>
            Reply(await _changes.Decide(id, changeId, CallerId, accept: false));

        [HttpPost("{id}/changes/{changeId}/withdraw")]
        [Authorize(Policy = AuthPolicies.NonAdmin)]
        [EnableRateLimiting(RateLimitPolicies.ScopeChangeWrite)]
        public async Task<IActionResult> WithdrawScopeChange(int id, int changeId) =>
            Reply(await _changes.Withdraw(id, changeId, CallerId));

        // Verified portfolio: the programmer of a completed engagement shows or hides it on their profile.
        [HttpPut("{id}/portfolio")]
        [Authorize(Policy = AuthPolicies.ProgrammerOnly)]
        [EnableRateLimiting(RateLimitPolicies.PortfolioWrite)]
        public async Task<IActionResult> ShowInPortfolio(int id, [FromBody] PortfolioInput input) =>
            Reply(await _portfolio.Show(id, CallerId, input));

        [HttpDelete("{id}/portfolio")]
        [Authorize(Policy = AuthPolicies.ProgrammerOnly)]
        [EnableRateLimiting(RateLimitPolicies.PortfolioWrite)]
        public async Task<IActionResult> HideFromPortfolio(int id) => Reply(await _portfolio.Hide(id, CallerId));

        // The customer's say: keep this project off the programmer's portfolio, or allow it again.
        [HttpPut("{id}/portfolio/hidden")]
        [Authorize(Policy = AuthPolicies.CustomerOnly)]
        [EnableRateLimiting(RateLimitPolicies.PortfolioWrite)]
        public async Task<IActionResult> CustomerHidePortfolio(int id) => Reply(await _portfolio.SetCustomerHidden(id, CallerId, true));

        [HttpDelete("{id}/portfolio/hidden")]
        [Authorize(Policy = AuthPolicies.CustomerOnly)]
        [EnableRateLimiting(RateLimitPolicies.PortfolioWrite)]
        public async Task<IActionResult> CustomerAllowPortfolio(int id) => Reply(await _portfolio.SetCustomerHidden(id, CallerId, false));

        [HttpPost("{id}/cancellation")]
        [Authorize(Policy = AuthPolicies.MemberOnly)]
        public async Task<IActionResult> RequestCancellation(int id, [FromBody] ReasonInput input) =>
            Reply(await _engagements.RequestCancellation(id, CallerId, input));

        [HttpPost("{id}/cancellation/agree")]
        [Authorize(Policy = AuthPolicies.MemberOnly)]
        public async Task<IActionResult> AgreeToCancellation(int id) =>
            Reply(await _engagements.AnswerCancellation(id, CallerId, agree: true));

        [HttpPost("{id}/cancellation/decline")]
        [Authorize(Policy = AuthPolicies.MemberOnly)]
        public async Task<IActionResult> DeclineCancellation(int id) =>
            Reply(await _engagements.AnswerCancellation(id, CallerId, agree: false));

        [HttpPost("{id}/admin-cancel")]
        [Authorize(Policy = AuthPolicies.AdminOnly)]
        public async Task<IActionResult> AdminCancel(int id, [FromBody] ReasonInput input) =>
            Reply(await _engagements.AdminCancel(id, CallerId, input));
    }
}
