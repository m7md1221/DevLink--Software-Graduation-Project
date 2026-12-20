using System.Net;
using System.Net.Http.Json;
using System.Net.Sockets;
using System.Text.Json;
using DataBase;
using DataBase.Models;
using DevLink.Api.Tests.Infrastructure;
using MailKit.Net.Smtp;
using MailKit.Security;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using MimeKit;
using Services;

namespace DevLink.Api.Tests
{
    public class EmailTemplateTests
    {
        private const string Code = "482913";

        public static TheoryData<string?, string, string, string> CodeEmails() => new()
        {
            { null, "Verify your email", "expires in 10 minutes", "If you did not request this, ignore this email." },
            { "ar", "أكّد بريدك الإلكتروني", "خلال 10 دقائق", "إذا لم تطلب هذا الرمز، فتجاهل هذه الرسالة." }
        };

        [Theory]
        [MemberData(nameof(CodeEmails))]
        public void Code_emails_hold_the_code_its_expiry_and_the_ignore_line_in_the_readers_language(
            string? language, string heading, string expiry, string ignore)
        {
            var email = EmailTemplates.VerifyEmail(Code, language);

            foreach (var body in new[] { email.Text, WebUtility.HtmlDecode(email.Html) })
            {
                Assert.Contains(heading, body);
                Assert.Contains(Code, body);
                Assert.Contains(expiry, body);
                Assert.Contains(ignore, body);
            }
            Assert.Contains(language == "ar" ? "dir=\"rtl\"" : "dir=\"ltr\"", email.Html);
            Assert.DoesNotContain(Code, email.Subject);
            Assert.Contains(Code, EmailTemplates.PasswordReset(Code, language).Text);
        }

        [Fact]
        public void Emails_caused_by_someone_else_hold_both_languages()
        {
            foreach (var email in new[]
            {
                EmailTemplates.ReuseAlert(), EmailTemplates.PostApproved(), EmailTemplates.PostRejected("Too short"),
                EmailTemplates.ProgrammerVerified("Hala"), EmailTemplates.ProgrammerUnverified("Hala")
            })
            {
                Assert.Contains("lang=\"en\"", email.Html);
                Assert.Contains("lang=\"ar\"", email.Html);
                Assert.Contains("This is an automated message", email.Text);
                Assert.Contains("رسالة تلقائية", email.Text);
            }
        }

        [Fact]
        public void Text_people_wrote_cannot_add_markup()
        {
            var html = EmailTemplates.PostRejected("<a href=\"https://bad.test\">click</a>").Html + EmailTemplates.ProgrammerVerified("<b>x</b>").Html;
            Assert.DoesNotContain("<a ", html);
            Assert.DoesNotContain("<b>", html);
            Assert.Contains("&lt;b&gt;", html);
        }

        [Fact]
        public void The_message_has_plain_text_html_and_the_logo_inside()
        {
            using var message = EmailService.BuildMessage("no-reply@devlink.test", "a@example.test", EmailTemplates.VerifyEmail(Code, null));

            Assert.Contains(Code, message.TextBody);
            Assert.Contains($"src=\"cid:{EmailTemplates.LogoContentId}\"", message.HtmlBody);
            var logo = Assert.Single(message.BodyParts.OfType<MimePart>(), p => p.ContentId == EmailTemplates.LogoContentId);
            Assert.Equal("image/png", logo.ContentType.MimeType);
            Assert.DoesNotContain("http://", message.HtmlBody);
            Assert.DoesNotContain("https://", message.HtmlBody);
        }
    }

    public class EmailSendingTests
    {
        private sealed class ScriptedSender : IEmailSender
        {
            private readonly Queue<EmailSendResult> _results;
            public int Tries { get; private set; }
            public ScriptedSender(params EmailSendResult[] results) => _results = new(results);

            public Task<EmailSendResult> SendAsync(string to, EmailContent content, CancellationToken cancellationToken = default)
            {
                Tries++;
                return Task.FromResult(_results.Dequeue());
            }
        }

        private static readonly QueuedEmail Email = new("a@example.test", EmailTemplates.PostApproved());
        private static readonly TimeSpan[] NoWait = { TimeSpan.Zero, TimeSpan.Zero };

        [Theory]
        [InlineData(new[] { EmailSendResult.Temporary, EmailSendResult.Temporary, EmailSendResult.Sent }, EmailSendResult.Sent, 3)]
        [InlineData(new[] { EmailSendResult.Temporary, EmailSendResult.Temporary, EmailSendResult.Temporary }, EmailSendResult.Temporary, 3)]
        [InlineData(new[] { EmailSendResult.Failed }, EmailSendResult.Failed, 1)]
        [InlineData(new[] { EmailSendResult.Rejected }, EmailSendResult.Rejected, 1)]
        public async Task Temporary_failures_are_tried_three_times_and_permanent_ones_once(EmailSendResult[] script, EmailSendResult expected, int tries)
        {
            var sender = new ScriptedSender(script);
            Assert.Equal(expected, await EmailQueueService.SendWithRetriesAsync(sender, Email, NoWait, default));
            Assert.Equal(tries, sender.Tries);
        }

        [Fact]
        public void The_waits_grow_between_three_tries()
        {
            Assert.Equal(2, EmailQueueService.Backoff.Count);
            Assert.True(EmailQueueService.Backoff[0] > TimeSpan.Zero && EmailQueueService.Backoff[1] > EmailQueueService.Backoff[0]);
        }

        [Fact]
        public void Failures_are_sorted_into_temporary_failed_and_rejected()
        {
            var mailbox = new MailboxAddress("", "a@example.test");
            Assert.Equal(EmailSendResult.Temporary, EmailService.Classify(new SocketException()));
            Assert.Equal(EmailSendResult.Temporary, EmailService.Classify(new OperationCanceledException()));
            Assert.Equal(EmailSendResult.Temporary, EmailService.Classify(
                new SmtpCommandException(SmtpErrorCode.RecipientNotAccepted, SmtpStatusCode.MailboxBusy, mailbox, "busy")));
            Assert.Equal(EmailSendResult.Rejected, EmailService.Classify(
                new SmtpCommandException(SmtpErrorCode.RecipientNotAccepted, SmtpStatusCode.MailboxUnavailable, mailbox, "unknown")));
            Assert.Equal(EmailSendResult.Failed, EmailService.Classify(new AuthenticationException()));
        }

        [Fact]
        public async Task An_unreachable_or_missing_mail_server_is_reported_with_a_warning()
        {
            // A port that was free a moment ago: nothing listens there.
            var listener = new TcpListener(IPAddress.Loopback, 0);
            listener.Start();
            var port = ((IPEndPoint)listener.LocalEndpoint).Port;
            listener.Stop();

            using var logs = new CapturingLoggerProvider();
            using var loggers = LoggerFactory.Create(b => b.AddProvider(logs));
            var closed = new SmtpOptions { Host = "127.0.0.1", Port = port, SenderEmail = "a@devlink.test", Security = SmtpSecurity.None };

            Assert.Equal(EmailState.Failing, await new EmailStatus(Options.Create(closed), loggers).CheckAsync());
            Assert.Equal(EmailState.NotConfigured, await new EmailStatus(Options.Create(new SmtpOptions()), loggers).CheckAsync());
            Assert.Equal(2, logs.Entries.Count(e => e.Level == LogLevel.Warning && e.Message.StartsWith("Email is not available")));
            Assert.Equal(EmailSendResult.Temporary,
                await new EmailService(Options.Create(closed), NullLogger<EmailService>.Instance).SendAsync("b@example.test", Email.Content));
        }

        [Theory]
        [InlineData("Smtp:Password", null, "Smtp:Password is missing")]
        [InlineData("Smtp:SenderEmail", null, "Smtp:SenderEmail is missing")]
        [InlineData("Smtp:Security", "None", "Smtp:Security must be")]
        public void Outside_development_the_api_does_not_start_without_real_smtp_settings(string key, string? value, string reason)
        {
            using var factory = new HostOnlyApiFactory("Production", new Dictionary<string, string?> { [key] = value });
            Assert.Contains(reason, factory.StartupFailure());
        }

        [Fact]
        public void Development_starts_without_smtp_settings()
        {
            using var factory = new HostOnlyApiFactory("Development", new Dictionary<string, string?>
            {
                ["Smtp:Password"] = null, ["Smtp:SenderEmail"] = null, ["Cors:AllowedOrigins:0"] = "http://localhost:5200"
            });
            factory.CreateClient().Dispose();
        }
    }

    public class EmailUnavailableTests : IClassFixture<SessionApiFactory>
    {
        private readonly SessionApiFactory _factory;
        private readonly HttpClient _client;

        public EmailUnavailableTests(SessionApiFactory factory)
        {
            _factory = factory;
            _client = factory.CreateClient();
        }

        private static async Task<JsonElement> Json(HttpResponseMessage response) =>
            JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;

        private Task<HttpResponseMessage> Ask(string route, string email, string language = "en")
        {
            var request = new HttpRequestMessage(HttpMethod.Post, route) { Content = JsonContent.Create(new { email }) };
            request.Headers.Add("Accept-Language", language);
            return _client.SendAsync(request);
        }

        [Theory]
        [InlineData("/api/Auth/send-code", EmailState.Failing)]
        [InlineData("/api/Auth/send-reset-code", EmailState.NotConfigured)]
        public async Task The_answer_is_honest_the_same_for_every_address_and_uses_no_code(string route, EmailState state)
        {
            var known = (await AdminRoutes.AccountAsync(_factory, _client, "Customer")).Email;
            var codes = 0;
            await _factory.WithDbAsync(async db => codes = await db.OneTimeCodes.CountAsync());
            _factory.EmailStatus.State = state;
            try
            {
                foreach (var email in new[] { known, ApiTestHelpers.UniqueEmail("nobody") })
                {
                    var response = await Ask(route, email);
                    Assert.Equal(HttpStatusCode.ServiceUnavailable, response.StatusCode);
                    var body = await Json(response);
                    Assert.Equal("EMAIL_UNAVAILABLE", body.GetProperty("errorCode").GetString());
                    Assert.StartsWith("Email sending is not available right now", body.GetProperty("message").GetString());
                }
                Assert.StartsWith("إرسال البريد غير متاح", (await Json(await Ask(route, known, "ar"))).GetProperty("message").GetString());
            }
            finally
            {
                _factory.EmailStatus.State = EmailState.Working;
            }
            await _factory.WithDbAsync(async db => Assert.Equal(codes, await db.OneTimeCodes.CountAsync()));
        }

        [Theory]
        [InlineData("en", "Verify your email")]
        [InlineData("ar", "أكّد بريدك الإلكتروني")]
        public async Task The_verification_email_follows_the_language_of_the_request(string language, string heading)
        {
            var email = ApiTestHelpers.UniqueEmail("language");
            Assert.Equal(HttpStatusCode.OK, (await Ask("/api/Auth/send-code", email, language)).StatusCode);
            Assert.StartsWith(heading, _factory.Emails.WaitFor(email, _ => true).Body);
        }

        [Fact]
        public async Task An_admin_decision_emails_the_author_in_both_languages()
        {
            var s = await WriteRoutes.ScenarioAsync(_factory, _client);
            var postId = 0;
            await _factory.WithDbAsync(async db =>
            {
                var post = new Post { UserId = s.Owner.Id, Content = "Need a small website", Status = "Pending" };
                db.Posts.Add(post);
                await db.SaveChangesAsync();
                postId = post.Id;
            });

            var response = await ReviewTests.Send(_client, HttpMethod.Post, $"/api/Posts/{postId}/reject", s.Admin, new { reason = "Please add a budget." });

            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            var sent = _factory.Emails.WaitFor(s.Owner.Email, m => m.Subject == EmailTemplates.PostRejected("").Subject);
            Assert.Contains("Please add a budget.", sent.Body);
            Assert.Contains("لم يُقبل مشروعك", sent.Body);
        }
    }
}
