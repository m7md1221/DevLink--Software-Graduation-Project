using System.Text.RegularExpressions;

namespace Services
{
    /// <summary>
    /// Timeline events and notifications are stored as English sentences. This renders them in the reader's
    /// language when they are read, so rows written before a language change, and the demo seed, follow it too.
    /// Each English template must match the sentence its producer writes; ServerTextTests checks every one.
    /// Text a person wrote (titles, reasons, requirement wording) is kept as written.
    /// </summary>
    public static partial class ServerText
    {
        // English template → Arabic template. {name} is a value copied from the English sentence; a value that is
        // itself one of these sentences or phrases (for example "The customer") is translated too.
        private static readonly (string En, string Ar)[] Templates =
        {
            // Engagement timeline.
            ("Application accepted and work started. {terms}.", "قُبل الطلب وبدأ العمل. {terms}."),
            ("Agreed amount {amount}, due in {days} days", "المبلغ المتفق عليه {amount}، والتسليم خلال {days} يومًا"),
            ("Agreed amount {amount}", "المبلغ المتفق عليه {amount}"),
            ("No amount agreed, due in {days} days", "لم يُتفق على مبلغ، والتسليم خلال {days} يومًا"),
            ("No amount agreed", "لم يُتفق على مبلغ"),
            ("Delivery {round} submitted: {met} of {total} requirements marked met.", "أُرسل التسليم {round}: عُلِّم {met} من {total} متطلبات كمتحققة."),
            ("All requirements accepted. Engagement completed: criteria met {met}/{total}.", "قُبلت كل المتطلبات. اكتمل التعاقد: المعايير المتحققة {met}/{total}."),
            ("Revision {n} of {max} requested: {revise} requirement needs changes, {accepted} accepted.", "طُلبت جولة التعديل {n} من {max}: متطلب واحد يحتاج إلى تعديل، و{accepted} مقبولة."),
            ("Revision {n} of {max} requested: {revise} requirements need changes, {accepted} accepted.", "طُلبت جولة التعديل {n} من {max}: {revise} متطلبات تحتاج إلى تعديل، و{accepted} مقبولة."),
            ("{who} asked to cancel: {reason}", "{who} طلب الإلغاء: {reason}"),
            ("Cancelled by agreement of both parties.", "أُلغي التعاقد باتفاق الطرفين."),
            ("The cancellation request was declined. Work continues.", "رُفض طلب الإلغاء. يستمر العمل."),
            ("Cancelled by a DevLink admin: {reason}", "ألغاه مشرف من DevLink: {reason}"),
            ("{who} left a review.", "{who} كتب تقييمه."),
            ("{who} proposed a scope change: {summary}. Reason: {reason}", "{who} اقترح تغيير النطاق: {summary}. السبب: {reason}"),
            ("{who} declined the scope change: {summary}. The agreed scope stays as it was.", "{who} رفض تغيير النطاق: {summary}. يبقى النطاق المتفق عليه كما هو."),
            ("Scope version {version} agreed by both parties: {summary}.", "اتفق الطرفان على النسخة {version} من النطاق: {summary}."),
            ("{who} withdrew a proposed scope change.", "{who} سحب تغيير النطاق المقترح."),
            ("Decision recorded by a DevLink admin: both parties agree requirement {n} means \"{text}\"", "قرار سجّله مشرف من DevLink: يتفق الطرفان على أن المتطلب {n} يعني «{text}»"),
            ("Decision recorded by a DevLink admin: both parties agree to waive requirement {n}. {text}", "قرار سجّله مشرف من DevLink: يتفق الطرفان على التنازل عن المتطلب {n}. {text}"),
            ("Decision recorded by a DevLink admin: both parties agree to change the scope. {text} The change applies once it is proposed and accepted under Scope changes.",
             "قرار سجّله مشرف من DevLink: يتفق الطرفان على تغيير النطاق. {text} يُطبَّق التغيير بعد اقتراحه وقبوله في قسم تغييرات النطاق."),

            // Parts of a scope change summary, joined with "; ".
            ("add a requirement: \"{text}\"", "إضافة متطلب: «{text}»"),
            ("change requirement {n} to: \"{text}\"", "تغيير المتطلب {n} إلى: «{text}»"),
            ("remove requirement {n}", "حذف المتطلب {n}"),
            ("amount {old} → {new}", "المبلغ {old} ← {new}"),
            ("amount {new}", "المبلغ {new}"),
            ("1 more day", "يوم إضافي واحد"),
            ("{n} more days", "{n} أيام إضافية"),

            // Who did it.
            ("The customer", "العميل"),
            ("The programmer", "المبرمج"),

            // Notification titles.
            ("Delivery submitted", "تسليم جديد"),
            ("Work accepted", "قُبل العمل"),
            ("Revision requested", "طُلب تعديل"),
            ("Cancellation requested", "طُلب الإلغاء"),
            ("Engagement cancelled", "أُلغي التعاقد"),
            ("Cancellation declined", "رُفض الإلغاء"),
            ("Scope change proposed", "اقتراح تغيير النطاق"),
            ("Scope change declined", "رُفض تغيير النطاق"),
            ("Scope change accepted", "قُبل تغيير النطاق"),
            ("Reviews are visible", "التقييمات ظاهرة"),
            ("You have a review waiting", "لديك تقييم بانتظارك"),
            ("Message from the DevLink team", "رسالة من فريق DevLink"),
            ("Decision recorded", "سُجّل قرار"),
            ("New Like", "إعجاب جديد"),
            ("New Comment", "تعليق جديد"),
            ("New Application", "طلب جديد"),
            ("Application Accepted", "قُبل طلبك"),
            ("Post Approved", "قُبل المشروع"),
            ("Post Rejected", "رُفض المشروع"),
            ("🎉 Profile Verified!", "🎉 تم توثيق ملفك!"),
            ("Verification Removed", "أُزيل التوثيق"),

            // Notification messages.
            ("A delivery for \"{title}\" is ready for your review.", "تسليم «{title}» جاهز لمراجعتك."),
            ("Every requirement of \"{title}\" was accepted. The engagement is complete.", "قُبلت كل متطلبات «{title}». اكتمل التعاقد."),
            ("1 requirement of \"{title}\" need changes; {accepted} accepted.", "متطلب واحد من «{title}» يحتاج إلى تعديل؛ و{accepted} مقبولة."),
            ("{revise} requirements of \"{title}\" need changes; {accepted} accepted.", "{revise} متطلبات من «{title}» تحتاج إلى تعديل؛ و{accepted} مقبولة."),
            ("{who} asked to cancel \"{title}\". Open the engagement to agree or decline.", "{who} طلب إلغاء «{title}». افتح التعاقد للموافقة أو الرفض."),
            ("Your request to cancel \"{title}\" was accepted. The engagement is cancelled.", "قُبل طلبك إلغاء «{title}». أُلغي التعاقد."),
            ("Your request to cancel \"{title}\" was declined. Work continues.", "رُفض طلبك إلغاء «{title}». يستمر العمل."),
            ("A DevLink admin cancelled \"{title}\": {reason}", "ألغى مشرف من DevLink «{title}»: {reason}"),
            ("{who} proposed a change to \"{title}\": {summary}. Open the engagement to accept or decline.", "{who} اقترح تغييرًا على «{title}»: {summary}. افتح التعاقد للقبول أو الرفض."),
            ("Your proposed change to \"{title}\" was declined. The agreed scope stays as it was.", "رُفض التغيير الذي اقترحته على «{title}». يبقى النطاق المتفق عليه كما هو."),
            ("Your change to \"{title}\" was accepted. Scope version {version} now applies.", "قُبل تغييرك على «{title}». تُطبَّق الآن النسخة {version} من النطاق."),
            ("Both reviews of \"{title}\" are now visible.", "التقييمان على «{title}» ظاهران الآن."),
            ("{who} reviewed \"{title}\". Leave yours to see it; both show together, or after {days} days.", "{who} قيّم «{title}». اكتب تقييمك لتراه؛ يظهر التقييمان معًا، أو بعد {days} يومًا."),
            ("A DevLink admin wrote to both of you about \"{title}\". Open the engagement to read it.", "كتب مشرف من DevLink إليكما بخصوص «{title}». افتح التعاقد لقراءة الرسالة."),
            ("A DevLink admin recorded a decision on \"{title}\". See the engagement's timeline.", "سجّل مشرف من DevLink قرارًا بخصوص «{title}». راجع الخط الزمني للتعاقد."),
            ("{name} liked your post.", "أُعجب {name} بمنشورك."),
            ("{name} commented on your post.", "علّق {name} على منشورك."),
            ("{name} applied to your post.", "تقدّم {name} إلى مشروعك."),
            ("Congratulations! Your application has been accepted.", "تهانينا! قُبل طلبك."),
            ("Congratulations! Your application to \"{title}\" was accepted. Open Active work to start.", "تهانينا! قُبل طلبك على «{title}». افتح العمل الجاري لتبدأ."),
            ("Your post has been reviewed and approved by the admin.", "راجع المشرف مشروعك ووافق عليه."),
            ("Your post was rejected: {reason}", "رُفض مشروعك: {reason}"),
            ("Congratulations! Your account has been verified by the admin.", "تهانينا! وثّق المشرف حسابك."),
            ("Your verification status has been removed. Please contact support if you believe this is a mistake.", "أُزيل توثيق حسابك. تواصل مع الدعم إن كنت ترى أن هذا خطأ."),
        };

        // Values that came from people: copied into the Arabic sentence as they are.
        private static readonly HashSet<string> PeopleText = new() { "title", "reason", "text", "name" };

        // Built on first use: the two tables live in separate files, whose static fields have no set order.
        private static readonly Lazy<(Regex Pattern, string[] Names, string Ar)[]> Compiled =
            new(() => Templates.Concat(Messages).Select(Compile).ToArray());

        private static (Regex, string[], string) Compile((string En, string Ar) t)
        {
            var names = new List<string>();
            var pattern = PlaceholderPattern().Replace(Regex.Escape(t.En).Replace(@"\{", "{"), m =>
            {
                names.Add(m.Groups[1].Value);
                return "(.+?)";
            });
            return (new Regex("^" + pattern + "$", RegexOptions.Singleline | RegexOptions.CultureInvariant), names.ToArray(), t.Ar);
        }

        [GeneratedRegex(@"\{([a-z]+)\}")]
        private static partial Regex PlaceholderPattern();

        // A scope change summary joins its parts with "; "; the first part may quote a person's text.
        [GeneratedRegex(@"; (?=amount \$|\d+ more days?$)")]
        private static partial Regex SummarySplit();

        /// <summary>"ar" when the request asks for Arabic first (Accept-Language), else null.</summary>
        public static string? Language(HttpRequest? request)
        {
            var header = request?.Headers.AcceptLanguage.ToString();
            return header != null && header.TrimStart().StartsWith("ar", StringComparison.OrdinalIgnoreCase) ? "ar" : null;
        }

        /// <summary>The stored English text in the reader's language; unknown text is returned unchanged.</summary>
        public static string Localize(string? text, string? language)
        {
            if (string.IsNullOrEmpty(text) || language != "ar") return text ?? "";
            return Arabic(text) ?? text;
        }

        private static string? Arabic(string text)
        {
            foreach (var (pattern, names, ar) in Compiled.Value)
            {
                var m = pattern.Match(text);
                if (!m.Success) continue;
                var result = ar;
                for (var i = 0; i < names.Length; i++)
                {
                    var value = m.Groups[i + 1].Value;
                    var translated = PeopleText.Contains(names[i]) ? null : names[i] == "summary" ? Summary(value) : Arabic(value);
                    // Copied values keep their own direction, so English text or "$420" inside an Arabic sentence
                    // does not pull its punctuation to the wrong end (first-strong isolate).
                    result = result.Replace("{" + names[i] + "}", translated ?? "⁨" + value + "⁩");
                }
                return result;
            }
            return null;
        }

        private static string Summary(string summary) =>
            string.Join("؛ ", SummarySplit().Split(summary).Select(part => Arabic(part) ?? "⁨" + part + "⁩"));
    }
}
