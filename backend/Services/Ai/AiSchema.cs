using System.Text.Json;
using System.Text.Json.Nodes;

namespace Services.Ai
{
    // One definition per reply shape: it is sent to the model as the response schema and the same object
    // validates the reply here, because the model may ignore keywords such as maxLength.
    public static class AiSchema
    {
        public const int MaxReplyChars = 20_000;

        public static JsonObject Object(params (string Name, JsonObject Schema)[] properties)
        {
            var props = new JsonObject();
            var required = new JsonArray();
            foreach (var (name, schema) in properties)
            {
                props[name] = schema;
                required.Add(name);
            }
            return new JsonObject
            {
                ["type"] = "object",
                ["properties"] = props,
                ["required"] = required,
                ["additionalProperties"] = false
            };
        }

        public static JsonObject Array(JsonObject items, int min, int max) => new()
        {
            ["type"] = "array",
            ["items"] = items,
            ["minItems"] = min,
            ["maxItems"] = max
        };

        public static JsonObject String(int min, int max) => new()
        {
            ["type"] = "string",
            ["minLength"] = min,
            ["maxLength"] = max
        };

        public static JsonObject Enum(params string[] values)
        {
            var list = new JsonArray();
            foreach (var v in values) list.Add(v);
            return new JsonObject { ["type"] = "string", ["enum"] = list };
        }

        public static JsonObject Integer(int min, int max) => new()
        {
            ["type"] = "integer",
            ["minimum"] = min,
            ["maximum"] = max
        };

        public static JsonObject Number(double min, double max) => new()
        {
            ["type"] = "number",
            ["minimum"] = min,
            ["maximum"] = max
        };

        // Parses the reply and checks it against the schema; null when anything is off.
        public static JsonElement? Parse(string? text, JsonObject schema)
        {
            if (string.IsNullOrWhiteSpace(text) || text.Length > MaxReplyChars) return null;
            try
            {
                using var doc = JsonDocument.Parse(text, new JsonDocumentOptions { MaxDepth = 16 });
                return Matches(doc.RootElement, schema) ? doc.RootElement.Clone() : null;
            }
            catch (JsonException)
            {
                return null;
            }
        }

        public static bool Matches(JsonElement value, JsonObject schema)
        {
            switch ((string?)schema["type"])
            {
                case "object":
                    if (value.ValueKind != JsonValueKind.Object) return false;
                    var props = schema["properties"]!.AsObject();
                    var seen = 0;
                    foreach (var p in value.EnumerateObject())
                    {
                        if (!props.TryGetPropertyValue(p.Name, out var child) || child is null) return false;
                        if (!Matches(p.Value, child.AsObject())) return false;
                        seen++;
                    }
                    return seen == props.Count;

                case "array":
                    if (value.ValueKind != JsonValueKind.Array) return false;
                    var count = value.GetArrayLength();
                    if (count < (int)schema["minItems"]! || count > (int)schema["maxItems"]!) return false;
                    var items = schema["items"]!.AsObject();
                    foreach (var item in value.EnumerateArray())
                        if (!Matches(item, items)) return false;
                    return true;

                case "string":
                    if (value.ValueKind != JsonValueKind.String) return false;
                    var s = value.GetString()!;
                    if (schema["enum"] is JsonArray allowed) return allowed.Any(a => (string?)a == s);
                    var length = s.Trim().Length;
                    return length >= (int)schema["minLength"]! && length <= (int)schema["maxLength"]!;

                case "integer":
                    return value.ValueKind == JsonValueKind.Number && value.TryGetInt64(out var i)
                        && i >= (int)schema["minimum"]! && i <= (int)schema["maximum"]!;

                case "number":
                    return value.ValueKind == JsonValueKind.Number && value.TryGetDouble(out var d) && double.IsFinite(d)
                        && d >= (double)schema["minimum"]! && d <= (double)schema["maximum"]!;

                default:
                    return false;
            }
        }
    }
}
