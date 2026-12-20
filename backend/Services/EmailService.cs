using System.Net.Sockets;
using MailKit;
using MailKit.Net.Smtp;
using MailKit.Security;
using Microsoft.Extensions.Options;
using MimeKit;

namespace Services
{
    public enum EmailSendResult
    {
        Sent,

        /// <summary>Worth another try: the server was busy or could not be reached.</summary>
        Temporary,

        /// <summary>The server refuses our mail (for example a wrong password). Trying again does not help.</summary>
        Failed,

        /// <summary>Only this recipient or message was refused; email in general still works.</summary>
        Rejected
    }

    public interface IEmailSender
    {
        Task<EmailSendResult> SendAsync(string to, EmailContent content, CancellationToken cancellationToken = default);
    }

    public enum SmtpSecurity
    {
        StartTls,
        SslOnConnect,

        /// <summary>No TLS and no sign-in. Development only, for a local inbox such as Mailpit.</summary>
        None
    }

    /// <summary>"Smtp" settings. Development points at Mailpit; everywhere else they come from user-secrets or the environment.</summary>
    public class SmtpOptions
    {
        public const string SectionName = "Smtp";

        public string Host { get; set; } = "smtp.gmail.com";

        public int Port { get; set; } = 587;

        public string SenderEmail { get; set; } = string.Empty;

        public string Password { get; set; } = string.Empty;

        public SmtpSecurity Security { get; set; } = SmtpSecurity.StartTls;

        public bool IsConfigured =>
            !string.IsNullOrWhiteSpace(Host) &&
            !string.IsNullOrWhiteSpace(SenderEmail) &&
            (Security == SmtpSecurity.None || !string.IsNullOrWhiteSpace(Password));
    }

    // Outside Development the API does not start without SMTP settings that can really send.
    public class SmtpOptionsValidator : IValidateOptions<SmtpOptions>
    {
        private readonly IHostEnvironment _environment;

        public SmtpOptionsValidator(IHostEnvironment environment) => _environment = environment;

        public ValidateOptionsResult Validate(string? name, SmtpOptions options)
        {
            if (_environment.IsDevelopment()) return ValidateOptionsResult.Success;

            var errors = new List<string>();
            if (string.IsNullOrWhiteSpace(options.Host)) errors.Add("Smtp:Host is missing.");
            if (string.IsNullOrWhiteSpace(options.SenderEmail)) errors.Add("Smtp:SenderEmail is missing.");
            if (string.IsNullOrWhiteSpace(options.Password)) errors.Add("Smtp:Password is missing.");
            if (options.Security == SmtpSecurity.None) errors.Add("Smtp:Security must be StartTls or SslOnConnect outside Development.");
            return errors.Count == 0 ? ValidateOptionsResult.Success : ValidateOptionsResult.Fail(errors);
        }
    }

    public class EmailService : IEmailSender
    {
        private const string LogoResource = "DevLink.EmailLogo.png";
        private static readonly TimeSpan SendTimeout = TimeSpan.FromSeconds(20);
        private static readonly Lazy<byte[]> Logo = new(ReadLogo);

        private readonly SmtpOptions _options;
        private readonly ILogger<EmailService> _logger;

        public EmailService(IOptions<SmtpOptions> options, ILogger<EmailService> logger)
        {
            _options = options.Value;
            _logger = logger;
        }

        public async Task<EmailSendResult> SendAsync(string to, EmailContent content, CancellationToken cancellationToken = default)
        {
            if (!_options.IsConfigured)
            {
                _logger.LogWarning("Email not sent: SMTP is not configured.");
                return EmailSendResult.Failed;
            }

            using var timeout = CancellationTokenSource.CreateLinkedTokenSource(cancellationToken);
            timeout.CancelAfter(SendTimeout);
            try
            {
                using var message = BuildMessage(_options.SenderEmail, to, content);
                using var client = new SmtpClient();
                await ConnectAsync(client, _options, timeout.Token);
                await client.SendAsync(message, timeout.Token);
                try { await client.DisconnectAsync(true, timeout.Token); }
                catch (Exception) when (!cancellationToken.IsCancellationRequested) { } // the message was already accepted
                return EmailSendResult.Sent;
            }
            catch (Exception ex) when (!cancellationToken.IsCancellationRequested)
            {
                var result = Classify(ex);
                // Type and status only: server replies can repeat the address.
                _logger.LogWarning("Email try failed: {Result} {FailureType} {StatusCode}", result, ex.GetType().Name, (ex as SmtpCommandException)?.StatusCode);
                return result;
            }
        }

        internal static async Task ConnectAsync(SmtpClient client, SmtpOptions options, CancellationToken cancellationToken)
        {
            var security = options.Security switch
            {
                SmtpSecurity.None => SecureSocketOptions.None,
                SmtpSecurity.SslOnConnect => SecureSocketOptions.SslOnConnect,
                _ => SecureSocketOptions.StartTls
            };
            await client.ConnectAsync(options.Host, options.Port, security, cancellationToken);
            // A password never travels over a connection without TLS.
            if (options.Security != SmtpSecurity.None)
                await client.AuthenticateAsync(options.SenderEmail, options.Password, cancellationToken);
        }

        public static EmailSendResult Classify(Exception exception) => exception switch
        {
            SmtpCommandException { ErrorCode: SmtpErrorCode.RecipientNotAccepted } e when (int)e.StatusCode >= 500 => EmailSendResult.Rejected,
            SmtpCommandException { ErrorCode: SmtpErrorCode.MessageNotAccepted } e when (int)e.StatusCode >= 500 => EmailSendResult.Rejected,
            SmtpCommandException e => (int)e.StatusCode is >= 400 and < 500 ? EmailSendResult.Temporary : EmailSendResult.Failed,
            SmtpProtocolException or ServiceNotConnectedException or SocketException or IOException or TimeoutException or OperationCanceledException
                => EmailSendResult.Temporary,
            ParseException => EmailSendResult.Rejected,
            _ => EmailSendResult.Failed
        };

        public static MimeMessage BuildMessage(string from, string to, EmailContent content)
        {
            var message = new MimeMessage { Subject = content.Subject };
            message.From.Add(new MailboxAddress("DevLink", from));
            message.To.Add(MailboxAddress.Parse(to));

            // The logo travels inside the message: many mail programs block remote images and data: links.
            var body = new BodyBuilder { TextBody = content.Text, HtmlBody = content.Html };
            var logo = body.LinkedResources.Add("devlink-logo.png", Logo.Value, new ContentType("image", "png"));
            logo.ContentId = EmailTemplates.LogoContentId;
            logo.ContentDisposition = new ContentDisposition(ContentDisposition.Inline) { FileName = "devlink-logo.png" };
            message.Body = body.ToMessageBody();
            return message;
        }

        private static byte[] ReadLogo()
        {
            using var stream = typeof(EmailService).Assembly.GetManifestResourceStream(LogoResource)
                ?? throw new InvalidOperationException("The embedded email logo is missing.");
            using var copy = new MemoryStream();
            stream.CopyTo(copy);
            return copy.ToArray();
        }
    }
}
