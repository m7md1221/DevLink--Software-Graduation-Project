namespace Services.Realtime
{
    /// <summary>How many live connections this API process holds, for the admin health view. Counts only, no identities.</summary>
    public sealed class LiveConnections
    {
        private int _count;

        public int Count => Volatile.Read(ref _count);

        public void Opened() => Interlocked.Increment(ref _count);

        public void Closed()
        {
            if (Interlocked.Decrement(ref _count) < 0) Interlocked.Exchange(ref _count, 0);
        }
    }
}
