using System.Collections.Concurrent;
using System.Net.WebSockets;
using System.Text;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc.Testing;

namespace DevLink.Api.Tests.Infrastructure
{
    // A minimal SignalR JSON-protocol client over the test server's WebSocket, so the hub can be tested
    // without adding the .NET SignalR client package.
    public sealed class HubTestClient : IAsyncDisposable
    {
        private const char Separator = '\u001e';
        private readonly WebSocket _socket;
        private readonly ConcurrentQueue<JsonElement> _events = new();
        private readonly ConcurrentDictionary<string, TaskCompletionSource<JsonElement>> _calls = new();
        private readonly CancellationTokenSource _stop = new();
        private readonly Task _reader;
        private int _nextId;

        public TaskCompletionSource Closed { get; } = new(TaskCreationOptions.RunContinuationsAsynchronously);

        private HubTestClient(WebSocket socket)
        {
            _socket = socket;
            _reader = Task.Run(ReadLoop);
        }

        public static async Task<HubTestClient> ConnectAsync<T>(WebApplicationFactory<T> factory, string? token, string? origin = null, string path = "/hubs/devlink")
            where T : class
        {
            var client = factory.Server.CreateWebSocketClient();
            if (origin != null) client.ConfigureRequest = r => r.Headers["Origin"] = origin;
            var query = token == null ? "" : "?access_token=" + Uri.EscapeDataString(token);
            var socket = await client.ConnectAsync(new Uri(factory.Server.BaseAddress, path + query), CancellationToken.None);
            var hub = new HubTestClient(socket);
            await hub.SendRawAsync("{\"protocol\":\"json\",\"version\":1}");
            await hub.WaitForAsync(e => e.ValueKind == JsonValueKind.Object && !e.TryGetProperty("type", out _), "handshake");
            return hub;
        }

        private Task SendRawAsync(string json) =>
            _socket.SendAsync(Encoding.UTF8.GetBytes(json + Separator), WebSocketMessageType.Text, true, CancellationToken.None);

        /// <summary>Calls a hub method; returns the completion message (with "result" or "error").</summary>
        public async Task<JsonElement> InvokeAsync(string method, params object?[] args)
        {
            var id = Interlocked.Increment(ref _nextId).ToString();
            var done = new TaskCompletionSource<JsonElement>(TaskCreationOptions.RunContinuationsAsynchronously);
            _calls[id] = done;
            await SendRawAsync(JsonSerializer.Serialize(new { type = 1, invocationId = id, target = method, arguments = args }));
            return await done.Task.WaitAsync(TimeSpan.FromSeconds(10));
        }

        /// <summary>Server-to-client invocations received so far with this target.</summary>
        public List<JsonElement> Events(string target) => _events
            .Where(e => e.TryGetProperty("type", out var t) && t.GetInt32() == 1 && e.GetProperty("target").GetString() == target)
            .ToList();

        public async Task<JsonElement> WaitForEventAsync(string target, Func<JsonElement, bool>? match = null) =>
            await WaitForAsync(e => e.TryGetProperty("type", out var t) && t.GetInt32() == 1 &&
                                    e.GetProperty("target").GetString() == target &&
                                    (match == null || match(e.GetProperty("arguments").EnumerateArray().FirstOrDefault())), target);

        private async Task<JsonElement> WaitForAsync(Func<JsonElement, bool> match, string what)
        {
            for (var i = 0; i < 100; i++)
            {
                var hit = _events.FirstOrDefault(e => match(e));
                if (hit.ValueKind != JsonValueKind.Undefined) return hit;
                await Task.Delay(50);
            }

            throw new TimeoutException($"No {what} within 5 seconds.");
        }

        private async Task ReadLoop()
        {
            var buffer = new byte[64 * 1024];
            var text = new StringBuilder();
            try
            {
                while (!_stop.IsCancellationRequested)
                {
                    var read = await _socket.ReceiveAsync(buffer, _stop.Token);
                    if (read.MessageType == WebSocketMessageType.Close) break;
                    text.Append(Encoding.UTF8.GetString(buffer, 0, read.Count));
                    if (!read.EndOfMessage) continue;
                    foreach (var frame in text.ToString().Split(Separator, StringSplitOptions.RemoveEmptyEntries))
                    {
                        var e = JsonDocument.Parse(frame).RootElement.Clone();
                        if (e.TryGetProperty("type", out var type) && type.GetInt32() == 3 &&
                            _calls.TryRemove(e.GetProperty("invocationId").GetString()!, out var call))
                            call.TrySetResult(e);
                        else
                            _events.Enqueue(e);
                    }

                    text.Clear();
                }
            }
            catch (Exception) when (_stop.IsCancellationRequested || _socket.State != WebSocketState.Open)
            {
            }
            catch (WebSocketException)
            {
            }
            finally
            {
                // Calls still waiting when the server closes the connection end with an error.
                foreach (var id in _calls.Keys)
                    if (_calls.TryRemove(id, out var call))
                        call.TrySetResult(JsonDocument.Parse("{\"type\":3,\"error\":\"connection closed\"}").RootElement.Clone());
                Closed.TrySetResult();
            }
        }

        public async ValueTask DisposeAsync()
        {
            _stop.Cancel();
            try
            {
                if (_socket.State == WebSocketState.Open)
                    await _socket.CloseAsync(WebSocketCloseStatus.NormalClosure, null, CancellationToken.None);
            }
            catch (Exception)
            {
            }

            await Task.WhenAny(_reader, Task.Delay(1000));
            _socket.Dispose();
            _stop.Dispose();
        }
    }
}
