using System.Net;
using System.Text;

namespace Services
{
    public sealed record EmailContent(string Subject, string Text, string Html);

    /// <summary>
    /// Every email DevLink sends, as plain text and branded HTML. Emails caused by the recipient follow the language of
    /// their request; emails caused by someone else (an admin, a security alert) hold English and Arabic.
    /// </summary>
    public static class EmailTemplates
    {
        public const string LogoContentId = "devlink-logo";
        public const int CodeMinutes = 10;

        private sealed record Section(string Heading, string[] Paragraphs, string? Code = null, string? CodeNote = null, string? Quote = null, string? Closing = null);

        public static EmailContent VerifyEmail(string code, string? language) => Single(language,
            "Verify your DevLink email", "أكّد بريدك في DevLink",
            new("Verify your email", new[] { "Use this code to finish creating your DevLink account." },
                code, $"The code expires in {CodeMinutes} minutes.", Closing: "If you did not request this, ignore this email."),
            new("أكّد بريدك الإلكتروني", new[] { "استخدم هذا الرمز لإكمال إنشاء حسابك في DevLink." },
                code, $"تنتهي صلاحية الرمز خلال {CodeMinutes} دقائق.", Closing: "إذا لم تطلب هذا الرمز، فتجاهل هذه الرسالة."));

        public static EmailContent PasswordReset(string code, string? language) => Single(language,
            "Reset your DevLink password", "إعادة تعيين كلمة المرور في DevLink",
            new("Reset your password", new[] { "Use this code to choose a new password for your DevLink account." },
                code, $"The code expires in {CodeMinutes} minutes.", Closing: "If you did not request this, ignore this email. Your password stays the same."),
            new("إعادة تعيين كلمة المرور", new[] { "استخدم هذا الرمز لاختيار كلمة مرور جديدة لحسابك في DevLink." },
                code, $"تنتهي صلاحية الرمز خلال {CodeMinutes} دقائق.", Closing: "إذا لم تطلب هذا الرمز، فتجاهل هذه الرسالة. تبقى كلمة مرورك كما هي."));

        public static EmailContent SignupAttempt(string? language) => Single(language,
            "DevLink sign-up attempt", "محاولة إنشاء حساب في DevLink",
            new("You already have an account", new[] { "Someone tried to create a DevLink account with this email. If it was you, sign in or reset your password." },
                Closing: "If it was not you, ignore this email. Nothing has changed."),
            new("لديك حساب بالفعل", new[] { "حاول أحدهم إنشاء حساب في DevLink بهذا البريد. إن كنت أنت، فسجّل الدخول أو أعد تعيين كلمة المرور." },
                Closing: "إن لم تكن أنت، فتجاهل هذه الرسالة. لم يتغير شيء."));

        public static EmailContent PasswordChanged(string? language) => Single(language,
            "Your DevLink password was changed", "تغيّرت كلمة مرورك في DevLink",
            new("Your password was changed", new[] { "Your DevLink password was just changed, and your other sessions were signed out." },
                Closing: "If this wasn't you, reset your password now and contact DevLink support."),
            new("تغيّرت كلمة مرورك", new[] { "تغيّرت كلمة مرورك في DevLink للتو، وسُجّل خروجك من جلساتك الأخرى." },
                Closing: "إن لم تكن أنت، فأعد تعيين كلمة المرور الآن وتواصل مع دعم DevLink."));

        public static EmailContent PasswordWasReset(string? language) => Single(language,
            "Your DevLink password was changed", "تغيّرت كلمة مرورك في DevLink",
            new("Your password was reset", new[] { "Your DevLink password was just reset, and you were signed out everywhere." },
                Closing: "If this wasn't you, reset your password again and contact DevLink support."),
            new("أُعيد تعيين كلمة مرورك", new[] { "أُعيد تعيين كلمة مرورك في DevLink للتو، وسُجّل خروجك من كل الأجهزة." },
                Closing: "إن لم تكن أنت، فأعد تعيين كلمة المرور مرة أخرى وتواصل مع دعم DevLink."));

        public static EmailContent GoogleConnected(string? language) => Single(language,
            "Google sign-in was connected to your DevLink account", "رُبط تسجيل الدخول عبر Google بحسابك في DevLink",
            new("Google sign-in connected", new[] { "Google sign-in was just connected to your DevLink account, and your other sessions were signed out." },
                Closing: "If this wasn't you, reset your password now and contact DevLink support."),
            new("رُبط تسجيل الدخول عبر Google", new[] { "رُبط تسجيل الدخول عبر Google بحسابك في DevLink للتو، وسُجّل خروجك من جلساتك الأخرى." },
                Closing: "إن لم تكن أنت، فأعد تعيين كلمة المرور الآن وتواصل مع دعم DevLink."));

        public static EmailContent ReuseAlert() => Both(
            "Security notice for your DevLink account", "تنبيه أمني لحسابك",
            new("Security notice", new[]
                {
                    "We signed you out of one DevLink session because of unusual activity with your sign-in.",
                    "If you recently signed in on another device or had a connection problem, you can ignore this message."
                },
                Closing: "Otherwise, sign in and change your password."),
            new("تنبيه أمني", new[]
                {
                    "أنهينا إحدى جلساتك في DevLink بسبب نشاط غير معتاد في تسجيل الدخول.",
                    "إن سجّلت الدخول مؤخرًا من جهاز آخر أو واجهت مشكلة في الاتصال، فيمكنك تجاهل هذه الرسالة."
                },
                Closing: "وإلا فسجّل الدخول وغيّر كلمة المرور."));

        public static EmailContent ProgrammerVerified(string nickname) => Both(
            "Your DevLink profile is verified", "وُثّق ملفك",
            new("Your profile is verified", new[] { $"Hi {nickname}, our team reviewed your profile and verified it. Customers now see the verified badge next to your name." }),
            new("وُثّق ملفك", new[] { $"مرحبًا \u2068{nickname}\u2069، راجع فريقنا ملفك ووثّقه. يرى العملاء الآن شارة التوثيق بجانب اسمك." }));

        public static EmailContent ProgrammerUnverified(string nickname) => Both(
            "Your DevLink verification was removed", "أُزيل توثيق ملفك",
            new("Your verification was removed", new[] { $"Hi {nickname}, your DevLink profile no longer has the verified badge." },
                Closing: "If you believe this is a mistake, contact DevLink support."),
            new("أُزيل توثيق ملفك", new[] { $"مرحبًا \u2068{nickname}\u2069، لم تعد شارة التوثيق تظهر في ملفك على DevLink." },
                Closing: "إن كنت ترى أن هذا خطأ، فتواصل مع دعم DevLink."));

        public static EmailContent PostApproved() => Both(
            "Your DevLink project is live", "نُشر مشروعك",
            new("Your project is live", new[] { "Our team reviewed and approved your project. Programmers can now see it and apply." }),
            new("نُشر مشروعك", new[] { "راجع فريقنا مشروعك ووافق عليه. يستطيع المبرمجون الآن رؤيته والتقدّم إليه." }));

        public static EmailContent PostRejected(string reason) => Both(
            "Your DevLink project was not approved", "لم يُقبل مشروعك",
            new("Your project was not approved", new[] { "Our team reviewed your project and could not approve it for this reason:" },
                Quote: reason, Closing: "You can edit the project and submit it again. If you think this is a mistake, contact DevLink support."),
            new("لم يُقبل مشروعك", new[] { "راجع فريقنا مشروعك ولم يتمكن من الموافقة عليه لهذا السبب:" },
                Quote: reason, Closing: "يمكنك تعديل المشروع وإرساله مرة أخرى. إن كنت ترى أن هذا خطأ، فتواصل مع دعم DevLink."));

        private static EmailContent Single(string? language, string subjectEn, string subjectAr, Section en, Section ar) =>
            language == "ar" ? Render(subjectAr, (ar, true)) : Render(subjectEn, (en, false));

        private static EmailContent Both(string subjectEn, string subjectAr, Section en, Section ar) =>
            Render($"{subjectEn} | {subjectAr}", (en, false), (ar, true));

        private static EmailContent Render(string subject, params (Section Body, bool Arabic)[] sections) =>
            new(subject, Text(sections), Html(subject, sections));

        private static string Footer(bool arabic) => arabic
            ? "رسالة تلقائية من DevLink. لن نطلب منك رمزك أو كلمة مرورك أبدًا."
            : "This is an automated message from DevLink. We will never ask you for your code or password.";

        private static string Text((Section Body, bool Arabic)[] sections)
        {
            var parts = sections.Select(s =>
            {
                var lines = new List<string> { s.Body.Heading };
                lines.AddRange(s.Body.Paragraphs);
                if (s.Body.Quote != null) lines.Add(s.Body.Quote);
                if (s.Body.Code != null) lines.Add(s.Body.Code);
                if (s.Body.CodeNote != null) lines.Add(s.Body.CodeNote);
                if (s.Body.Closing != null) lines.Add(s.Body.Closing);
                lines.Add(Footer(s.Arabic));
                return string.Join("\n\n", lines);
            });
            return string.Join("\n\n----------\n\n", parts) + "\n";
        }

        // Tables and inline styles: many mail programs ignore style sheets.
        private static string Html(string subject, (Section Body, bool Arabic)[] sections)
        {
            const string font = "font-family:'IBM Plex Sans','IBM Plex Sans Arabic','Segoe UI',Tahoma,Arial,sans-serif;";
            var html = new StringBuilder();
            var onlyArabic = sections.All(s => s.Arabic);
            html.Append($"<!DOCTYPE html><html lang=\"{(onlyArabic ? "ar" : "en")}\" dir=\"{(onlyArabic ? "rtl" : "ltr")}\"><head><meta charset=\"utf-8\">")
                .Append("<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"><meta name=\"color-scheme\" content=\"light\">")
                .Append($"<title>{Encode(subject)}</title></head>")
                .Append("<body style=\"margin:0;padding:0;background-color:#F7F6F2;\">")
                .Append("<table role=\"presentation\" width=\"100%\" cellpadding=\"0\" cellspacing=\"0\" style=\"background-color:#F7F6F2;\"><tr><td align=\"center\" style=\"padding:32px 12px;\">")
                .Append("<table role=\"presentation\" width=\"100%\" cellpadding=\"0\" cellspacing=\"0\" style=\"max-width:560px;background-color:#FFFFFF;border:1px solid #D9D6CC;border-radius:12px;\">")
                .Append("<tr><td style=\"background-color:#0E5A83;border-radius:11px 11px 0 0;padding:20px 28px;\"><table role=\"presentation\" cellpadding=\"0\" cellspacing=\"0\"><tr>")
                .Append($"<td style=\"background-color:#FFFFFF;border-radius:10px;padding:4px;\"><img src=\"cid:{LogoContentId}\" width=\"36\" height=\"36\" alt=\"DevLink\" style=\"display:block;border:0;border-radius:7px;\"></td>")
                .Append($"<td style=\"padding:0 12px;{font}font-size:20px;font-weight:700;color:#FFFFFF;\">DevLink</td></tr></table></td></tr>");

            for (var i = 0; i < sections.Length; i++)
            {
                var (body, arabic) = sections[i];
                var direction = arabic ? "dir=\"rtl\" lang=\"ar\"" : "dir=\"ltr\" lang=\"en\"";
                var align = arabic ? "right" : "left";
                var line = i > 0 ? "border-top:1px solid #D9D6CC;" : "";
                html.Append($"<tr><td {direction} align=\"{align}\" style=\"padding:28px;{line}{font}text-align:{align};color:#14273A;\">")
                    .Append($"<h1 style=\"margin:0 0 14px;font-size:22px;line-height:1.35;font-weight:700;color:#14273A;\">{Encode(body.Heading)}</h1>");
                foreach (var paragraph in body.Paragraphs)
                    html.Append($"<p style=\"margin:0 0 14px;font-size:16px;line-height:1.65;\">{Encode(paragraph)}</p>");
                if (body.Quote != null)
                    html.Append($"<p dir=\"auto\" style=\"margin:0 0 14px;padding:12px 16px;background-color:#F7F6F2;border-radius:8px;font-size:16px;line-height:1.65;white-space:pre-line;\">{Encode(body.Quote)}</p>");
                if (body.Code != null)
                    html.Append("<table role=\"presentation\" width=\"100%\" cellpadding=\"0\" cellspacing=\"0\" style=\"margin:6px 0 12px;\"><tr>")
                        .Append("<td dir=\"ltr\" align=\"center\" style=\"padding:20px 8px;background-color:#DCECF5;border:1px solid #0E5A83;border-radius:10px;")
                        .Append($"font-family:Consolas,Menlo,'Courier New',monospace;font-size:34px;line-height:1.2;font-weight:700;letter-spacing:8px;color:#0E5A83;\">{Encode(body.Code)}</td></tr></table>");
                if (body.CodeNote != null)
                    html.Append($"<p style=\"margin:0 0 14px;font-size:15px;line-height:1.6;font-weight:600;\">{Encode(body.CodeNote)}</p>");
                if (body.Closing != null)
                    html.Append($"<p style=\"margin:0 0 14px;font-size:15px;line-height:1.65;color:#4F5D6B;\">{Encode(body.Closing)}</p>");
                html.Append($"<p style=\"margin:18px 0 0;font-size:13px;line-height:1.6;color:#4F5D6B;\">{Encode(Footer(arabic))}</p></td></tr>");
            }

            return html.Append("</table></td></tr></table></body></html>").ToString();
        }

        private static string Encode(string text) => WebUtility.HtmlEncode(text);
    }
}
