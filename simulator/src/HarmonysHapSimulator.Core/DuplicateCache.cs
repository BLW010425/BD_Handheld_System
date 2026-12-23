using HarmonysHapSimulator.Protocol;

namespace HarmonysHapSimulator.Core;

internal sealed class DuplicateCache
{
    private readonly LinkedList<Entry> _items = [];

    public void Clear() => _items.Clear();

    public bool TryReplay(ushort seq, byte cmd, out ProtocolFrame? response, out bool cmdMismatch)
    {
        response = null;
        cmdMismatch = false;
        foreach (var e in _items)
        {
            if (e.Seq != seq)
            {
                continue;
            }

            if (e.Cmd != cmd)
            {
                cmdMismatch = true;
                return false;
            }

            response = e.Response;
            return true;
        }

        return false;
    }

    public void Remember(ushort seq, byte cmd, ProtocolFrame response)
    {
        _items.AddLast(new Entry(seq, cmd, response));
        while (_items.Count > ProtocolConstants.DuplicateWindow)
        {
            _items.RemoveFirst();
        }
    }

    private sealed record Entry(ushort Seq, byte Cmd, ProtocolFrame Response);
}
