using DataBase;
using Microsoft.EntityFrameworkCore;
using Services;
using Services.Ai;
using Services.Auth;
using Services.Files;
using Services.Realtime;
using Services.Security;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers(options => options.Filters.Add<Services.LocalizedMessagesFilter>());

// Unhandled errors -> RFC 7807 ProblemDetails (with traceId, no stack trace).
builder.Services.AddProblemDetails();

builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(options =>
{
    // "Authorize" button in the (Development-only) Swagger UI for the access token from /api/Auth/login.
    var bearer = new Microsoft.OpenApi.Models.OpenApiSecurityScheme
    {
        Name = "Authorization",
        Type = Microsoft.OpenApi.Models.SecuritySchemeType.Http,
        Scheme = "bearer",
        BearerFormat = "JWT",
        In = Microsoft.OpenApi.Models.ParameterLocation.Header,
        Reference = new Microsoft.OpenApi.Models.OpenApiReference
        {
            Type = Microsoft.OpenApi.Models.ReferenceType.SecurityScheme,
            Id = "Bearer"
        }
    };
    options.AddSecurityDefinition("Bearer", bearer);
    options.AddSecurityRequirement(new Microsoft.OpenApi.Models.OpenApiSecurityRequirement { [bearer] = Array.Empty<string>() });
});

builder.Services.AddDbContext<AppDbContext>((services, options) =>
    options.UseSqlServer(
        builder.Configuration.GetConnectionString("DefaultConnection")
    ).AddInterceptors(services.GetRequiredService<RealtimeSaveInterceptor>()));

// ============================================================
// Services (DI)
// ============================================================
builder.Services.AddOptions<SmtpOptions>()
    .Bind(builder.Configuration.GetSection(SmtpOptions.SectionName))
    .ValidateOnStart();
builder.Services.AddSingleton<Microsoft.Extensions.Options.IValidateOptions<SmtpOptions>, SmtpOptionsValidator>();
builder.Services.AddScoped<IEmailSender, EmailService>();
builder.Services.AddSingleton<IEmailStatus, EmailStatus>();
builder.Services.AddSingleton<VerificationService>();
builder.Services.AddSingleton<PasswordService>();
builder.Services.AddScoped<AdminService>();
builder.Services.AddDevLinkGoogle();

// ===== NEW: Social Feature =====
builder.Services.AddScoped<PostService>();
builder.Services.AddScoped<ProjectService>();
builder.Services.AddScoped<EngagementService>();
builder.Services.AddScoped<ReviewService>();
builder.Services.AddScoped<MessageService>();
builder.Services.AddScoped<ScopeChangeService>();
builder.Services.AddScoped<PortfolioService>();
builder.Services.AddScoped<DisputeService>();
builder.Services.AddScoped<FinanceService>();
builder.Services.AddScoped<SystemHealthService>();

// Live updates (P14): SignalR hub for messages, unread counts and notifications. Clients poll when it is down.
builder.Services.AddDevLinkRealtime();

// AI suggestions (P11). Without AI:ApiKey the client reports "not configured" and the app works as before.
builder.Services.Configure<AiOptions>(builder.Configuration.GetSection(AiOptions.SectionName));
builder.Services.AddHttpClient<IAiClient, GeminiAiClient>(http => http.Timeout = TimeSpan.FromSeconds(30));
builder.Services.AddSingleton<AiQuota>();
builder.Services.AddScoped<AiService>();

// ============================================================
// Security foundation (M2.2): CORS allowlist, log-level guard,
// deployment topology guard, migration switch, JWT validation.
// Invalid settings stop the host at start-up with a clear message.
// No endpoint requires a token yet — that is M2.7.
// ============================================================
builder.Services.AddDevLinkSecurityFoundation(builder.Configuration);
builder.Services.AddDevLinkJwtAuthentication(builder.Configuration);
builder.Services.AddDevLinkLogin();
builder.Services.AddDevLinkFiles();
builder.Services.AddDevLinkRateLimiting(builder.Configuration);
builder.Services.AddHostedService<Services.StartupWarmup>();

var app = builder.Build();

// Local admin provisioning: `dotnet run -- seed-admin` (see README).
if (args.Contains(AdminSeeder.Command))
{
    Environment.ExitCode = await AdminSeeder.RunFromEnvironmentAsync(app.Services);
    return;
}

app.UseDevLinkSecurityHeaders();

// Development keeps the detailed developer exception page; every other
// environment returns a sanitized ProblemDetails response.
if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler();
}

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}

app.UseCors(CorsSetup.PolicyName);
app.UseDevLinkHubOriginCheck();

app.UseHttpsRedirection();

app.UseRateLimiter();

app.UseAuthentication();
app.UseDevLinkHubTokenScrub();
app.UseDevLinkSuspendedAccountGate();
app.UseAuthorization();

app.MapControllers();
app.MapDevLinkRealtime();

app.Run();

// Exposes the entry point to the integration test project (WebApplicationFactory<Program>).
public partial class Program { }