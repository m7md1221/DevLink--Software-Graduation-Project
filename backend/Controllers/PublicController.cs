using DataBase;
using DataBase.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;

namespace Controllers
{
    /// <summary>Data for the public landing page. Counts only: no names, titles or amounts.</summary>
    [Route("api/[controller]")]
    [ApiController]
    public class PublicController : ControllerBase
    {
        // Counts change slowly; one database read every few minutes serves every visitor.
        public static readonly TimeSpan StatsCacheTime = TimeSpan.FromMinutes(5);
        public const string StatsCacheKey = "public-stats";

        private readonly AppDbContext _context;
        private readonly IMemoryCache _cache;

        public PublicController(AppDbContext context, IMemoryCache cache)
        {
            _context = context;
            _cache = cache;
        }

        [HttpGet("stats")]
        [AllowAnonymous]
        public async Task<IActionResult> Stats(CancellationToken cancellationToken)
        {
            var stats = await _cache.GetOrCreateAsync(StatsCacheKey, async entry =>
            {
                entry.AbsoluteExpirationRelativeToNow = StatsCacheTime;
                return new PublicStatsDto
                {
                    // Approved, visible projects (a project is a post with a title).
                    Projects = await _context.Posts.CountAsync(p => !p.IsDeleted && p.Status == "Approved" && p.Title != null, cancellationToken),
                    RequirementsAccepted = await _context.EngagementCriteria.CountAsync(c => c.Status == EngagementCriterionStatuses.Accepted, cancellationToken),
                    Programmers = await _context.Users.CountAsync(u => u.UserType == "Programmer" && u.Status == UserStatus.Active, cancellationToken),
                    CompletedEngagements = await _context.Engagements.CountAsync(e => e.Status == EngagementStatuses.Completed, cancellationToken),
                };
            });
            return Ok(stats);
        }
    }

    public class PublicStatsDto
    {
        public int Projects { get; set; }
        public int RequirementsAccepted { get; set; }
        public int Programmers { get; set; }
        public int CompletedEngagements { get; set; }
    }
}
