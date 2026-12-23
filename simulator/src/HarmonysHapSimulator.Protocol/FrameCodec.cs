using System.Buffers.Binary;

namespace HarmonysHapSimulator.Protocol;

public static class FrameCodec
{
    public static byte[] Encode(ProtocolFrame frame)
    {
        var payload = frame.Payload ?? [];
        if (payload.Length > ProtocolConstants.MaxPayloadLength)
        {
            throw new ArgumentOutOfRangeException(nameof(frame), "payload_len 超过 1536");
        }

        if (frame.Seq == 0)
        {
            throw new ArgumentOutOfRangeException(nameof(frame), "seq 0x0000 非法");
        }

        var buf = new byte[ProtocolConstants.HeaderLength + payload.Length + ProtocolConstants.CrcLength];
        buf[0] = ProtocolConstants.Magic0;
        buf[1] = ProtocolConstants.Magic1;
        buf[2] = frame.Version;
        buf[3] = frame.DevAddr;
        buf[4] = frame.MsgType;
        BinaryPrimitives.WriteUInt16LittleEndian(buf.AsSpan(5, 2), frame.Seq);
        BinaryPrimitives.WriteUInt16LittleEndian(buf.AsSpan(7, 2), (ushort)payload.Length);
        if (payload.Length > 0)
        {
            payload.CopyTo(buf.AsSpan(9));
        }

        var crc = Crc16.Compute(buf.AsSpan(0, 9 + payload.Length));
        BinaryPrimitives.WriteUInt16LittleEndian(buf.AsSpan(9 + payload.Length, 2), crc);
        return buf;
    }

    public static ProtocolFrame Request(ushort seq, byte cmd, ReadOnlySpan<byte> body = default)
    {
        var payload = new byte[1 + body.Length];
        payload[0] = cmd;
        if (body.Length > 0)
        {
            body.CopyTo(payload.AsSpan(1));
        }

        return new ProtocolFrame
        {
            MsgType = ProtocolConstants.MsgRequest,
            Seq = seq,
            Payload = payload
        };
    }

    public static ProtocolFrame Response(ushort seq, byte cmd, bool ok, ushort failCode, ReadOnlySpan<byte> body = default)
    {
        var extra = ok ? body.Length : 0;
        var payload = new byte[4 + extra];
        payload[0] = cmd;
        payload[1] = ok ? ProtocolConstants.ResultOk : ProtocolConstants.ResultFail;
        BinaryPrimitives.WriteUInt16LittleEndian(payload.AsSpan(2, 2), ok ? ProtocolConstants.FailOk : failCode);
        if (ok && body.Length > 0)
        {
            body.CopyTo(payload.AsSpan(4));
        }

        return new ProtocolFrame
        {
            MsgType = ProtocolConstants.MsgResponse,
            Seq = seq,
            Payload = payload
        };
    }

    public static ProtocolFrame Report(ushort seq, byte evt, ReadOnlySpan<byte> body = default)
    {
        var payload = new byte[1 + body.Length];
        payload[0] = evt;
        if (body.Length > 0)
        {
            body.CopyTo(payload.AsSpan(1));
        }

        return new ProtocolFrame
        {
            MsgType = ProtocolConstants.MsgReport,
            Seq = seq,
            Payload = payload
        };
    }

    public static ProtocolFrame Heartbeat(ushort seq, byte role, uint uptimeMs)
    {
        var payload = new byte[5];
        payload[0] = role;
        BinaryPrimitives.WriteUInt32LittleEndian(payload.AsSpan(1, 4), uptimeMs);
        return new ProtocolFrame
        {
            MsgType = ProtocolConstants.MsgHeartbeat,
            Seq = seq,
            Payload = payload
        };
    }

    public static bool TryParseResponse(ProtocolFrame frame, out byte cmd, out bool ok, out ushort failCode, out byte[] body)
    {
        cmd = 0;
        ok = false;
        failCode = 0;
        body = [];
        if (frame.MsgType != ProtocolConstants.MsgResponse || frame.Payload.Length < 4)
        {
            return false;
        }

        cmd = frame.Payload[0];
        ok = frame.Payload[1] == ProtocolConstants.ResultOk;
        failCode = BinaryPrimitives.ReadUInt16LittleEndian(frame.Payload.AsSpan(2, 2));
        body = frame.Payload.Length > 4 ? frame.Payload[4..] : [];
        return true;
    }
}
