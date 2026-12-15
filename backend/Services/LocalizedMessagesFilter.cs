using System.Text.Json;
using System.Text.Json.Nodes;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.Extensions.Options;

namespace Services
{
    /// <summary>
    /// For a request that asks for Arabic, rewrites the answer text of a JSON response: every "message", "detail" and
    /// "blockedReason" value, and the values of an "errors" object. Only text that matches a known server sentence changes
    /// (ServerText), so text people wrote passes through as it is.
    /// </summary>
    public sealed class LocalizedMessagesFilter : IAsyncResultFilter
    {
        private static readonly HashSet<string> AnswerKeys = new(StringComparer.OrdinalIgnoreCase) { "message", "detail", "blockedReason" };

        private readonly JsonSerializerOptions _json;

        public LocalizedMessagesFilter(IOptions<JsonOptions> json) => _json = json.Value.JsonSerializerOptions;

        public Task OnResultExecutionAsync(ResultExecutingContext context, ResultExecutionDelegate next)
        {
            if (context.Result is ObjectResult { Value: { } value } result && ServerText.Language(context.HttpContext.Request) == "ar")
            {
                var node = JsonSerializer.SerializeToNode(value, value.GetType(), _json);
                if (node != null && Localize(node)) result.Value = node;
            }
            return next();
        }

        // Returns whether anything changed, so unchanged answers keep their original object.
        private static bool Localize(JsonNode node)
        {
            var changed = false;
            switch (node)
            {
                case JsonObject obj:
                    foreach (var (key, child) in obj.ToList())
                    {
                        if (child is JsonValue v && v.TryGetValue<string>(out var text) && AnswerKeys.Contains(key))
                            changed |= Replace(obj, key, text);
                        else if (child is JsonObject errors && key.Equals("errors", StringComparison.OrdinalIgnoreCase))
                        {
                            foreach (var (field, error) in errors.ToList())
                            {
                                if (error is JsonValue ev && ev.TryGetValue<string>(out var message)) changed |= Replace(errors, field, message);
                                else if (error is JsonArray list) changed |= LocalizeStrings(list);
                            }
                        }
                        else if (child != null) changed |= Localize(child);
                    }
                    break;
                case JsonArray array:
                    foreach (var item in array)
                        if (item != null) changed |= Localize(item);
                    break;
            }
            return changed;
        }

        private static bool LocalizeStrings(JsonArray list)
        {
            var changed = false;
            for (var i = 0; i < list.Count; i++)
            {
                if (list[i] is not JsonValue v || !v.TryGetValue<string>(out var text)) continue;
                var arabic = ServerText.Localize(text, "ar");
                if (arabic == text) continue;
                list[i] = arabic;
                changed = true;
            }
            return changed;
        }

        private static bool Replace(JsonObject obj, string key, string text)
        {
            var arabic = ServerText.Localize(text, "ar");
            if (arabic == text) return false;
            obj[key] = arabic;
            return true;
        }
    }
}
