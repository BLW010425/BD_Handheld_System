using HarmonysHapSimulator.Protocol;

namespace HarmonysHapSimulator.Core;

public sealed class BoardSnapshotView
{
    public bool Listening { get; init; }
    public bool ClientConnected { get; init; }
    public string ClientEndPoint { get; init; } = "";
    public byte SatState { get; init; }
    public byte SignalRaw { get; init; }
    public byte CallState { get; init; }
    public byte CallDir { get; init; }
    public uint CallId { get; init; }
    public string PeerNumber { get; init; } = "";
    public ushort FaultCode { get; init; }
    public int CrcFailures { get; init; }
    public int LengthIllegal { get; init; }
    public IReadOnlyList<string> ActiveFaults { get; init; } = [];
    public IReadOnlyList<(ushort Id, byte Value)> Switches { get; init; } = [];
}

internal sealed class CachedSms
{
    public uint SmsId { get; init; }
    public uint RecvTime { get; init; }
    public string Number { get; init; } = "";
    public byte[] Text { get; init; } = [];
}

internal sealed class SubmittedSms
{
    public uint SmsId { get; init; }
    public string Number { get; init; } = "";
    public byte[] Text { get; init; } = [];
}
