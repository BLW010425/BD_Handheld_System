namespace HarmonysHapSimulator.Core;

public sealed class SeqCounter
{
    private ushort _next = 1;

    public ushort Next()
    {
        var value = _next;
        _next = _next == 0xFFFF ? (ushort)1 : (ushort)(_next + 1);
        return value;
    }

    public void Reset() => _next = 1;
}
