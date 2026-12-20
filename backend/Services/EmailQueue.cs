using System.Threading.Channels;

namespace Services
{
    public sealed record QueuedEmail(string To, EmailContent Content);

    /// <summary>
    /// Emails wait here and are sent in the background, so a response takes the same time whether or not an email is sent.
    /// </summary>
    public class EmailQueue
    {
        public const int DefaultCapacity = 1_000;

        private readonly Channel<QueuedEmail> _channel;
        private readonly ILogger? _logger;

        public EmailQueue(int capacity = DefaultCapacity, ILogger? logger = null)
        {
            // Wait mode: TryWrite returns false at once when full. DropWrite would report dropped mail as queued.
            _channel = Channel.CreateBounded<QueuedEmail>(
                new BoundedChannelOptions(capacity) { FullMode = BoundedChannelFullMode.Wait, SingleReader = true });
            _logger = logger;
        }

        /// <summary>Emails waiting to be sent (admin health view).</summary>
        public int Waiting => _channel.Reader.CanCount ? _channel.Reader.Count : 0;

        /// <summary>False when the queue is full: the email will not be sent.</summary>
        public bool Enqueue(string to, EmailContent content)
        {
            if (_channel.Writer.TryWrite(new QueuedEmail(to, content)))
            {
                return true;
            }

            // The subjects are fixed texts; never the address or body.
            _logger?.LogWarning("Email.QueueFull subject {Subject}", content.Subject);
            return false;
        }

        public ChannelReader<QueuedEmail> Reader => _channel.Reader;
    }

    public class EmailQueueService : BackgroundService
    {
        /// <summary>The waits between the three tries.</summary>
        public static readonly IReadOnlyList<TimeSpan> Backoff = new[] { TimeSpan.FromSeconds(2), TimeSpan.FromSeconds(8) };

        private readonly EmailQueue _queue;
        private readonly IServiceScopeFactory _scopes;
        private readonly IEmailStatus _status;
        private readonly ILogger _logger;

        public EmailQueueService(EmailQueue queue, IServiceScopeFactory scopes, IEmailStatus status, ILoggerFactory loggers)
        {
            _queue = queue;
            _scopes = scopes;
            _status = status;
            _logger = loggers.CreateLogger("DevLink.Email");
        }

        protected override async Task ExecuteAsync(CancellationToken stoppingToken)
        {
            try
            {
                await foreach (var email in _queue.Reader.ReadAllAsync(stoppingToken))
                {
                    try
                    {
                        using var scope = _scopes.CreateScope();
                        var sender = scope.ServiceProvider.GetRequiredService<IEmailSender>();
                        var result = await SendWithRetriesAsync(sender, email, Backoff, stoppingToken);
                        if (result != EmailSendResult.Rejected) _status.Report(result == EmailSendResult.Sent);
                        if (result != EmailSendResult.Sent) _logger.LogError("Email.SendFailed {Result}", result);
                    }
                    catch (Exception ex) when (ex is not OperationCanceledException)
                    {
                        // Never the address or body: they can hold codes and personal data.
                        _status.Report(false);
                        _logger.LogError("Email.SendFailed {FailureType}", ex.GetType().Name);
                    }
                }
            }
            catch (OperationCanceledException)
            {
                // Host shutting down.
            }
        }

        /// <summary>Tries again after each wait, but only while the failure is temporary.</summary>
        public static async Task<EmailSendResult> SendWithRetriesAsync(
            IEmailSender sender, QueuedEmail email, IReadOnlyList<TimeSpan> waits, CancellationToken cancellationToken)
        {
            var result = await sender.SendAsync(email.To, email.Content, cancellationToken);
            foreach (var wait in waits)
            {
                if (result != EmailSendResult.Temporary) break;
                await Task.Delay(wait, cancellationToken);
                result = await sender.SendAsync(email.To, email.Content, cancellationToken);
            }
            return result;
        }
    }
}
