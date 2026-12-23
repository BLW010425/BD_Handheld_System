using HarmonysHapSimulator.Protocol;
using Xunit;

namespace HarmonysHapSimulator.Tests;

public class CodecTests
{
    [Fact]
    public void Crc16_CcittFalse_KnownVector()
    {
        var crc = Crc16.Compute("123456789"u8);
        Assert.Equal(0x29B1, crc);
    }

    [Fact]
    public void EncodeDecode_RoundTrip()
    {
        var frame = FrameCodec.Request(1, ProtocolConstants.CmdDevQueryInfo);
        var bytes = FrameCodec.Encode(frame);
        Assert.Equal(0xA5, bytes[0]);
        Assert.Equal(0x5A, bytes[1]);
        var parser = new FrameParser();
        var parsed = parser.Push(bytes);
        Assert.Single(parsed);
        Assert.Equal(frame.Seq, parsed[0].Seq);
        Assert.Equal(ProtocolConstants.CmdDevQueryInfo, parsed[0].Payload[0]);
    }

    [Fact]
    public void Parser_StickyAndPartial()
    {
        var a = FrameCodec.Encode(FrameCodec.Request(1, ProtocolConstants.CmdDevQueryInfo));
        var b = FrameCodec.Encode(FrameCodec.Request(2, ProtocolConstants.CmdDevQueryStatus));
        var parser = new FrameParser();
        Assert.Empty(parser.Push(a.AsSpan(0, 4)));
        var first = parser.Push(a.AsSpan(4).ToArray().Concat(b.AsSpan(0, 3).ToArray()).ToArray());
        Assert.Single(first);
        var second = parser.Push(b.AsSpan(3));
        Assert.Single(second);
        Assert.Equal((ushort)2, second[0].Seq);
    }

    [Fact]
    public void Parser_CrcFailure_Resync()
    {
        var good = FrameCodec.Encode(FrameCodec.Heartbeat(3, ProtocolConstants.RoleHandheld, 10));
        var bad = (byte[])good.Clone();
        bad[^1] ^= 0xFF;
        var parser = new FrameParser();
        var mixed = bad.Concat(good).ToArray();
        var frames = parser.Push(mixed);
        Assert.Single(frames);
        Assert.Equal((ushort)3, frames[0].Seq);
        Assert.True(parser.Stats.CrcFailures >= 1);
    }

    [Fact]
    public void Parser_GarbageThenMagic()
    {
        var good = FrameCodec.Encode(FrameCodec.Request(9, ProtocolConstants.CmdCallHangup, new byte[] { 0, 0, 0, 0 }));
        var parser = new FrameParser();
        var frames = parser.Push(new byte[] { 0x00, 0x11, 0x22 }.Concat(good).ToArray());
        Assert.Single(frames);
        Assert.Equal((ushort)9, frames[0].Seq);
    }
}
