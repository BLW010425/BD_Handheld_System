using System.Buffers.Binary;
using System.Text;
using System.Text.RegularExpressions;

namespace HarmonysHapSimulator.Protocol;

public static class Payloads
{
    public static readonly Regex NumberPattern = new(@"^\+?[0-9]{5,20}$", RegexOptions.Compiled);

    public static bool IsValidNumber(string? number)
    {
        if (string.IsNullOrEmpty(number) || number.Length is < 5 or > 21)
        {
            return false;
        }

        return NumberPattern.IsMatch(number);
    }

    public static bool TryReadAsciiNumber(ReadOnlySpan<byte> data, out string number)
    {
        number = "";
        foreach (var b in data)
        {
            if (b == (byte)'+')
            {
                continue;
            }

            if (b is < (byte)'0' or > (byte)'9')
            {
                return false;
            }
        }

        number = Encoding.ASCII.GetString(data);
        return true;
    }

    public static bool TryReadAsciiNumber(byte[] data, out string number) =>
        TryReadAsciiNumber(data.AsSpan(), out number);

    public static byte[] QueryInfoBody(
        string model,
        string fwVer,
        byte protoVer,
        IReadOnlyList<ushort> switchIds,
        IReadOnlyList<ParamDescriptor> parameters)
    {
        var modelBytes = TruncateUtf8(model, 32);
        var fwBytes = TruncateUtf8(fwVer, 16);
        var size = 1 + modelBytes.Length + 1 + fwBytes.Length + 1 + 1 + switchIds.Count * 2 + 1 + parameters.Count * 4;
        var buf = new byte[size];
        var o = 0;
        buf[o++] = (byte)modelBytes.Length;
        modelBytes.CopyTo(buf.AsSpan(o));
        o += modelBytes.Length;
        buf[o++] = (byte)fwBytes.Length;
        fwBytes.CopyTo(buf.AsSpan(o));
        o += fwBytes.Length;
        buf[o++] = protoVer;
        buf[o++] = (byte)switchIds.Count;
        foreach (var id in switchIds)
        {
            BinaryPrimitives.WriteUInt16LittleEndian(buf.AsSpan(o, 2), id);
            o += 2;
        }

        buf[o++] = (byte)parameters.Count;
        foreach (var p in parameters)
        {
            BinaryPrimitives.WriteUInt16LittleEndian(buf.AsSpan(o, 2), p.ParamId);
            buf[o + 2] = p.ValueType;
            buf[o + 3] = p.Writable ? (byte)0x01 : (byte)0x00;
            o += 4;
        }

        return buf;
    }

    public static byte[] QueryStatusBody(StatusSnapshot snap)
    {
        var peer = string.IsNullOrEmpty(snap.PeerNumber)
            ? []
            : Encoding.ASCII.GetBytes(snap.PeerNumber);
        if (peer.Length > 21)
        {
            peer = peer[..21];
        }

        using var ms = new MemoryStream();
        ms.WriteByte(snap.SatState);
        ms.WriteByte(snap.SignalRaw);
        ms.WriteByte(snap.CallState);
        ms.WriteByte(snap.CallDir);
        WriteU32(ms, snap.CallId);
        ms.WriteByte((byte)peer.Length);
        ms.Write(peer);
        WriteU16(ms, snap.FaultCode);
        ms.WriteByte((byte)snap.Switches.Count);
        foreach (var s in snap.Switches)
        {
            WriteU16(ms, s.SwitchId);
            ms.WriteByte(s.Value);
        }

        ms.WriteByte((byte)snap.Params.Count);
        foreach (var p in snap.Params)
        {
            WriteParamValue(ms, p);
        }

        return ms.ToArray();
    }

    public static byte[] DevStateBody(ushort fault, IReadOnlyList<SwitchValue> switches, IReadOnlyList<ParamValue> parameters)
    {
        using var ms = new MemoryStream();
        WriteU16(ms, fault);
        ms.WriteByte((byte)switches.Count);
        foreach (var s in switches)
        {
            WriteU16(ms, s.SwitchId);
            ms.WriteByte(s.Value);
        }

        ms.WriteByte((byte)parameters.Count);
        foreach (var p in parameters)
        {
            WriteParamValue(ms, p);
        }

        return ms.ToArray();
    }

    public static void WriteParamValue(Stream ms, ParamValue p)
    {
        WriteU16(ms, p.ParamId);
        ms.WriteByte(p.ValueType);
        ms.WriteByte((byte)p.Value.Length);
        ms.Write(p.Value);
    }

    public static bool TryReadParamSet(ReadOnlySpan<byte> body, out ushort paramId, out byte valueType, out byte[] value)
    {
        paramId = 0;
        valueType = 0;
        value = [];
        if (body.Length < 4)
        {
            return false;
        }

        paramId = BinaryPrimitives.ReadUInt16LittleEndian(body);
        valueType = body[2];
        var len = body[3];
        if (body.Length < 4 + len)
        {
            return false;
        }

        value = body.Slice(4, len).ToArray();
        return true;
    }

    public static bool ValueEncodingValid(byte valueType, ReadOnlySpan<byte> value)
    {
        return valueType switch
        {
            ProtocolConstants.ValueTypeU8 => value.Length == 1,
            ProtocolConstants.ValueTypeU16 => value.Length == 2,
            ProtocolConstants.ValueTypeU32 => value.Length == 4,
            ProtocolConstants.ValueTypeI32 => value.Length == 4,
            ProtocolConstants.ValueTypeBool => value.Length == 1 && value[0] is 0x00 or 0x01,
            ProtocolConstants.ValueTypeText => value.Length <= 32 && IsUtf8(value),
            _ => false
        };
    }

    public static bool IsUtf8(byte[] data) => IsUtf8(data.AsSpan());

    public static bool IsUtf8(ReadOnlySpan<byte> data)
    {
        try
        {
            _ = Encoding.UTF8.GetString(data);
            var decoded = Encoding.UTF8.GetString(data);
            var round = Encoding.UTF8.GetBytes(decoded);
            return round.AsSpan().SequenceEqual(data);
        }
        catch
        {
            return false;
        }
    }

    public static byte[] TruncateUtf8(string text, int maxBytes)
    {
        var bytes = Encoding.UTF8.GetBytes(text ?? "");
        if (bytes.Length <= maxBytes)
        {
            return bytes;
        }

        var len = maxBytes;
        while (len > 0 && (bytes[len] & 0xC0) == 0x80)
        {
            len--;
        }

        return bytes[..len];
    }

    public static void WriteU16(Stream ms, ushort v)
    {
        Span<byte> b = stackalloc byte[2];
        BinaryPrimitives.WriteUInt16LittleEndian(b, v);
        ms.Write(b);
    }

    public static void WriteU32(Stream ms, uint v)
    {
        Span<byte> b = stackalloc byte[4];
        BinaryPrimitives.WriteUInt32LittleEndian(b, v);
        ms.Write(b);
    }
}

public sealed class ParamDescriptor
{
    public ushort ParamId { get; init; }
    public byte ValueType { get; init; }
    public bool Writable { get; init; }
}

public sealed class SwitchValue
{
    public ushort SwitchId { get; init; }
    public byte Value { get; init; }
}

public sealed class ParamValue
{
    public ushort ParamId { get; init; }
    public byte ValueType { get; init; }
    public byte[] Value { get; init; } = [];
}

public sealed class StatusSnapshot
{
    public byte SatState { get; init; }
    public byte SignalRaw { get; init; }
    public byte CallState { get; init; }
    public byte CallDir { get; init; }
    public uint CallId { get; init; }
    public string PeerNumber { get; init; } = "";
    public ushort FaultCode { get; init; }
    public List<SwitchValue> Switches { get; init; } = [];
    public List<ParamValue> Params { get; init; } = [];
}
