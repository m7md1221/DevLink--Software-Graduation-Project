using System.Text;
using System.Text.RegularExpressions;

namespace Services.Security
{
    /// <summary>Text people write to each other: trimmed, line breaks normalised, control characters removed, markup refused.</summary>
    public static partial class PlainText
    {
        [GeneratedRegex(@"<\s*[/!?a-zA-Z]")]
        private static partial Regex MarkupStart();

        public static string Clean(string? value)
        {
            if (string.IsNullOrEmpty(value)) return "";
            var text = value.Replace("\r\n", "\n").Replace('\r', '\n');
            var kept = new StringBuilder(text.Length);
            foreach (var ch in text)
                if (ch == '\n' || ch == '\t' || !char.IsControl(ch)) kept.Append(ch);
            return kept.ToString().Trim();
        }

        // Clients render text as text, so this is defence in depth against markup stored for some other viewer.
        public static bool LooksLikeMarkup(string text) => MarkupStart().IsMatch(text);
    }
}
