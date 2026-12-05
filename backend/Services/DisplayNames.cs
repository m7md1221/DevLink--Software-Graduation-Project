using DataBase;
using Microsoft.EntityFrameworkCore;

namespace Services
{
    /// <summary>The name other people and the user themselves see: the profile nickname, never the email.</summary>
    public static class DisplayNames
    {
        public const string Fallback = "New member";

        /// <summary>The nickname from the user's customer or programmer profile, or null when there is none yet.</summary>
        public static async Task<string?> NicknameAsync(AppDbContext db, int userId, CancellationToken cancellationToken = default)
        {
            var nickname =
                await db.CustomerProfiles.AsNoTracking().Where(p => p.UserId == userId).Select(p => p.Nickname).FirstOrDefaultAsync(cancellationToken) ??
                await db.ProgrammerProfiles.AsNoTracking().Where(p => p.UserId == userId).Select(p => p.Nickname).FirstOrDefaultAsync(cancellationToken);
            return string.IsNullOrWhiteSpace(nickname) ? null : nickname.Trim();
        }

        public static string OrFallback(string? nickname) => string.IsNullOrWhiteSpace(nickname) ? Fallback : nickname.Trim();
    }
}
