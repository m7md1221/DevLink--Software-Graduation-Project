namespace Services
{
    /// <summary>
    /// The project domains from the proposal. A project has exactly one; a programmer lists any of them as
    /// specialties, stored as a comma-separated list in a fixed order.
    /// </summary>
    public static class ProjectDomains
    {
        public const string Web = "Web";
        public const string Mobile = "Mobile";
        public const string Embedded = "Embedded";
        public const string Other = "Other";

        public static readonly string[] All = { Web, Mobile, Embedded, Other };

        /// <summary>The canonical spelling of a domain, or null when the value is not one.</summary>
        public static string? Normalize(string? value)
        {
            var v = value?.Trim();
            if (string.IsNullOrEmpty(v)) return null;
            return All.FirstOrDefault(d => string.Equals(d, v, StringComparison.OrdinalIgnoreCase));
        }

        /// <summary>A specialty list in canonical order without repeats; null when any value is unknown.</summary>
        public static List<string>? NormalizeList(IEnumerable<string?>? values)
        {
            var given = (values ?? Array.Empty<string?>())
                .SelectMany(v => (v ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries))
                .ToList();
            var normalized = given.Select(Normalize).ToList();
            if (normalized.Any(d => d == null)) return null;
            return All.Where(d => normalized.Contains(d)).ToList();
        }

        public static string? Join(IReadOnlyCollection<string> domains) => domains.Count == 0 ? null : string.Join(",", domains);

        public static List<string> Split(string? stored) =>
            (stored ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries).ToList();
    }
}
