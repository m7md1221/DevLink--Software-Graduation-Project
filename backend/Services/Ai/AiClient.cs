using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using Microsoft.Extensions.Options;

namespace Services.Ai
{
    // Bound from the "AI" section. The key comes from user secrets or the environment, never from a file in the repo.
    public sealed class AiOptions
    {
        public const string SectionName = "AI";

        public string? ApiKey { get; set; }
        public string Model { get; set; } = "gemini-3.5-flash-lite";
        public string Endpoint { get; set; } = "https://generativelanguage.googleapis.com/v1beta";
        public int TimeoutSeconds { get; set; } = 10;
        public int CallsPerHour { get; set; } = 10;
        public int MaxOutputTokens { get; set; } = 2048;
    }

    // Instructions are ours; Data is the user's content, already scrubbed and JSON-encoded.
    public sealed record AiPrompt(string Feature, string Instructions, string Data, JsonObject Schema);

    public enum AiStatus { Ok, NotConfigured, Timeout, Failed, Blocked }

    public sealed record AiReply(AiStatus Status, string? Text = null)
    {
        public static readonly AiReply NotConfigured = new(AiStatus.NotConfigured);
        public static readonly AiReply Failed = new(AiStatus.Failed);
        public static readonly AiReply Blocked = new(AiStatus.Blocked);
    }

    public interface IAiClient
    {
        bool IsConfigured { get; }

        // Returns the model's JSON text unvalidated; the caller validates it against the schema.
        Task<AiReply> GenerateJsonAsync(AiPrompt prompt, CancellationToken cancellationToken);
    }

    // Gemini generateContent over plain REST with a JSON schema for the reply.
    public sealed class GeminiAiClient : IAiClient
    {
        private readonly HttpClient _http;
        private readonly AiOptions _options;

        public GeminiAiClient(HttpClient http, IOptions<AiOptions> options)
        {
            _http = http;
            _options = options.Value;
        }

        public bool IsConfigured => !string.IsNullOrWhiteSpace(_options.ApiKey);

        public async Task<AiReply> GenerateJsonAsync(AiPrompt prompt, CancellationToken cancellationToken)
        {
            if (!IsConfigured) return AiReply.NotConfigured;

            var body = new JsonObject
            {
                ["systemInstruction"] = new JsonObject { ["parts"] = new JsonArray(new JsonObject { ["text"] = prompt.Instructions }) },
                ["contents"] = new JsonArray(new JsonObject
                {
                    ["role"] = "user",
                    ["parts"] = new JsonArray(new JsonObject { ["text"] = prompt.Data })
                }),
                ["generationConfig"] = new JsonObject
                {
                    ["responseMimeType"] = "application/json",
                    ["responseJsonSchema"] = prompt.Schema.DeepClone(),
                    ["maxOutputTokens"] = _options.MaxOutputTokens
                }
            };

            // The key goes in a header, not the query string, so request-URL logging never carries it.
            var url = $"{_options.Endpoint.TrimEnd('/')}/models/{Uri.EscapeDataString(_options.Model)}:generateContent";
            using var request = new HttpRequestMessage(HttpMethod.Post, url)
            {
                Content = new StringContent(body.ToJsonString(), Encoding.UTF8, "application/json")
            };
            request.Headers.TryAddWithoutValidation("x-goog-api-key", _options.ApiKey);

            using var response = await _http.SendAsync(request, cancellationToken);
            if (!response.IsSuccessStatusCode) return AiReply.Failed;

            try
            {
                using var doc = await JsonDocument.ParseAsync(await response.Content.ReadAsStreamAsync(cancellationToken), cancellationToken: cancellationToken);
                return Read(doc.RootElement);
            }
            catch (JsonException)
            {
                return AiReply.Failed;
            }
        }

        internal static AiReply Read(JsonElement root)
        {
            if (root.TryGetProperty("promptFeedback", out var feedback) && feedback.TryGetProperty("blockReason", out _))
                return AiReply.Blocked;
            if (!root.TryGetProperty("candidates", out var candidates) || candidates.ValueKind != JsonValueKind.Array || candidates.GetArrayLength() == 0)
                return AiReply.Failed;

            var first = candidates[0];
            var finish = first.TryGetProperty("finishReason", out var f) && f.ValueKind == JsonValueKind.String ? f.GetString() : "STOP";
            if (finish != "STOP") return finish is "SAFETY" or "BLOCKLIST" or "PROHIBITED_CONTENT" or "SPII" ? AiReply.Blocked : AiReply.Failed;

            if (!first.TryGetProperty("content", out var content) || !content.TryGetProperty("parts", out var parts) || parts.ValueKind != JsonValueKind.Array)
                return AiReply.Failed;

            var text = new StringBuilder();
            foreach (var part in parts.EnumerateArray())
            {
                if (part.TryGetProperty("thought", out var thought) && thought.ValueKind == JsonValueKind.True) continue;
                if (part.TryGetProperty("text", out var t) && t.ValueKind == JsonValueKind.String) text.Append(t.GetString());
            }
            return text.Length == 0 ? AiReply.Failed : new AiReply(AiStatus.Ok, text.ToString());
        }
    }
}
