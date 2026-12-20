using MailKit.Net.Smtp;
using Microsoft.Extensions.Options;

namespace Services
{
    public enum EmailState
    {
        Working,
        NotConfigured,
        Failing
    }

    public interface IEmailStatus
    {
        /// <summary>Whether the mail server answers and accepts our sign-in. Asked at most every few seconds.</summary>
        Task<EmailState> CheckAsync(CancellationToken cancellationToken = default);

        /// <summary>True after the mail server refused our last email, until one is sent again.</summary>
        bool LastSendFailed { get; }

        void Report(bool sent);
    }

    public sealed class EmailStatus : IEmailStatus
    {
        private static readonly TimeSpan CheckTimeout = TimeSpan.FromSeconds(5);
        private static readonly TimeSpan RememberFor = TimeSpan.FromSeconds(10);

        private readonly SmtpOptions _options;
        private readonly ILogger _logger;
        private readonly SemaphoreSlim _gate = new(1, 1);
        private EmailState _state;
        private long? _checkedAt;
        private volatile bool _lastSendFailed;

        public EmailStatus(IOptions<SmtpOptions> options, ILoggerFactory loggers)
        {
            _options = options.Value;
            _logger = loggers.CreateLogger("DevLink.Email");
        }

        public bool LastSendFailed => _lastSendFailed;

        public void Report(bool sent) => _lastSendFailed = !sent;

        public async Task<EmailState> CheckAsync(CancellationToken cancellationToken = default)
        {
            await _gate.WaitAsync(cancellationToken);
            try
            {
                if (_checkedAt is { } at && System.Diagnostics.Stopwatch.GetElapsedTime(at) < RememberFor) return _state;
                _state = await ProbeAsync(cancellationToken);
                _checkedAt = System.Diagnostics.Stopwatch.GetTimestamp();
                return _state;
            }
            finally
            {
                _gate.Release();
            }
        }

        private async Task<EmailState> ProbeAsync(CancellationToken cancellationToken)
        {
            if (!_options.IsConfigured)
            {
                _logger.LogWarning("Email is not available: SMTP is not configured. In Development, start Mailpit with tools/start-demo.ps1.");
                return EmailState.NotConfigured;
            }

            using var timeout = CancellationTokenSource.CreateLinkedTokenSource(cancellationToken);
            timeout.CancelAfter(CheckTimeout);
            try
            {
                using var client = new SmtpClient();
                await EmailService.ConnectAsync(client, _options, timeout.Token);
                await client.DisconnectAsync(true, timeout.Token);
                return EmailState.Working;
            }
            catch (Exception ex) when (!cancellationToken.IsCancellationRequested)
            {
                _logger.LogWarning("Email is not available: SMTP {Host}:{Port} did not accept a connection ({FailureType}).",
                    _options.Host, _options.Port, ex.GetType().Name);
                return EmailState.Failing;
            }
        }
    }
}
