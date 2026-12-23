namespace HarmonysHapSimulator.Protocol;

public sealed class ProtocolFrame
{
    public byte Version { get; init; } = ProtocolConstants.Version;
    public byte DevAddr { get; init; } = ProtocolConstants.DevAddr;
    public byte MsgType { get; init; }
    public ushort Seq { get; init; }
    public byte[] Payload { get; init; } = [];

    public byte CommandOrEvent => Payload.Length > 0 ? Payload[0] : (byte)0;

    public string Summary()
    {
        return MsgType switch
        {
            ProtocolConstants.MsgRequest => $"REQ {ProtocolConstants.CommandName(CommandOrEvent)} seq={Seq}",
            ProtocolConstants.MsgResponse => DescribeResponse(),
            ProtocolConstants.MsgReport => $"EVT {ProtocolConstants.EventName(CommandOrEvent)} seq={Seq}",
            ProtocolConstants.MsgHeartbeat => $"HB seq={Seq}",
            _ => $"TYPE=0x{MsgType:X2} seq={Seq}"
        };
    }

    private string DescribeResponse()
    {
        if (Payload.Length < 4)
        {
            return $"RSP {ProtocolConstants.CommandName(CommandOrEvent)} seq={Seq} (短负载)";
        }

        var result = Payload[1];
        var fail = (ushort)(Payload[2] | (Payload[3] << 8));
        return result == ProtocolConstants.ResultOk
            ? $"RSP {ProtocolConstants.CommandName(Payload[0])} seq={Seq} OK"
            : $"RSP {ProtocolConstants.CommandName(Payload[0])} seq={Seq} FAIL {ProtocolConstants.FailName(fail)}(0x{fail:X4})";
    }
}
