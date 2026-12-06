using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Services;
using Services.Auth;

namespace Controllers
{
    /// <summary>The point rules and levels, read by the "How points work" page so it always matches the server.</summary>
    [Route("api/[controller]")]
    [ApiController]
    public class PointsController : ControllerBase
    {
        [HttpGet("rules")]
        [Authorize(Policy = AuthPolicies.MemberOnly)]
        public IActionResult Rules() => Ok(PointsService.RulesDto());
    }
}
