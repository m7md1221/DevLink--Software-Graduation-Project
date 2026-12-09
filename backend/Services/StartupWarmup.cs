using DataBase;
using Microsoft.EntityFrameworkCore;

namespace Services
{
    // The first request after a start paid for building the EF model, opening the first
    // database connection and compiling the queries: 5-6 s on "Send verification code".
    // This does that work once in the background right after start, so the first visitor
    // gets the same answer time as everyone else. It never delays start and never fails it.
    public sealed class StartupWarmup : BackgroundService
    {
        private readonly IServiceScopeFactory _scopes;
        private readonly ILogger<StartupWarmup> _logger;

        public StartupWarmup(IServiceScopeFactory scopes, ILogger<StartupWarmup> logger)
        {
            _scopes = scopes;
            _logger = logger;
        }

        protected override async Task ExecuteAsync(CancellationToken stoppingToken)
        {
            await Task.Yield();
            var started = System.Diagnostics.Stopwatch.StartNew();
            try
            {
                using var scope = _scopes.CreateScope();
                var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
                // Read-only queries on the tables the sign-up and sign-in paths touch first.
                await db.Users.AsNoTracking().AnyAsync(u => u.Email == "", stoppingToken);
                await db.OneTimeCodes.AsNoTracking().AnyAsync(c => c.Id == 0, stoppingToken);
                await db.AuthSessions.AsNoTracking().AnyAsync(s => s.Status == AuthSessionStatus.Active && s.UserId == 0, stoppingToken);
                _logger.LogInformation("Warm-up done in {Ms} ms", started.ElapsedMilliseconds);
            }
            catch (Exception ex) when (ex is not OperationCanceledException)
            {
                // The first real request will simply do the work itself.
                _logger.LogWarning("Warm-up skipped: {Error}", ex.GetType().Name);
            }
        }
    }
}
