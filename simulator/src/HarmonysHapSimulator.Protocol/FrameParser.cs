using System.Buffers.Binary;

namespace HarmonysHapSimulator.Protocol;

public sealed class FrameParseStats
{
    public int CrcFailures { get; set; }
    public int LengthIllegal { get; set; }
    public int ResyncDrops { get; set; }
    public int FramesOk { get; set; }
}

/// <summary>
/// 字节流拆帧：粘包、半包、帧头失步、CRC 失败与长度非法，按 A1-03 第 2.2 节处理。
/// </summary>
public sealed class FrameParser
{
    private readonly List<byte> _buffer = [];
    public FrameParseStats Stats { get; } = new();

    public IReadOnlyList<byte> Buffer => _buffer;

    public void Reset()
    {
        _buffer.Clear();
    }

    public List<ProtocolFrame> Push(ReadOnlySpan<byte> data)
    {
        foreach (var b in data)
        {
            _buffer.Add(b);
        }

        var frames = new List<ProtocolFrame>();
        while (true)
        {
            var extracted = TryExtract(out var frame, out var consumedWait);
            if (extracted && frame != null)
            {
                frames.Add(frame);
                continue;
            }

            if (consumedWait)
            {
                break;
            }

            if (_buffer.Count == 0)
            {
                break;
            }

            // CRC 失败或长度非法时已丢掉候选帧头的首字节，继续同步。
            if (_buffer.Count > ProtocolConstants.MaxFrameLength)
            {
                _buffer.RemoveAt(0);
                Stats.ResyncDrops++;
            }
        }

        return frames;
    }

    /// <returns>true 且 frame 非空表示取出一帧；consumedWait 表示半帧等待。</returns>
    private bool TryExtract(out ProtocolFrame? frame, out bool waitMore)
    {
        frame = null;
        waitMore = false;

        var start = IndexOfMagic();
        if (start < 0)
        {
            // 保留末尾可能的 0xA5。
            if (_buffer.Count > 0 && _buffer[^1] == ProtocolConstants.Magic0)
            {
                if (_buffer.Count > 1)
                {
                    Stats.ResyncDrops += _buffer.Count - 1;
                    var last = _buffer[^1];
                    _buffer.Clear();
                    _buffer.Add(last);
                }
            }
            else if (_buffer.Count > 0)
            {
                Stats.ResyncDrops += _buffer.Count;
                _buffer.Clear();
            }

            waitMore = true;
            return false;
        }

        if (start > 0)
        {
            Stats.ResyncDrops += start;
            _buffer.RemoveRange(0, start);
        }

        if (_buffer.Count < ProtocolConstants.HeaderLength)
        {
            waitMore = true;
            return false;
        }

        var payloadLen = BinaryPrimitives.ReadUInt16LittleEndian(CollectionsMarshalSpan(7, 2));
        if (payloadLen > ProtocolConstants.MaxPayloadLength)
        {
            Stats.LengthIllegal++;
            _buffer.RemoveAt(0);
            return false;
        }

        var frameLen = ProtocolConstants.HeaderLength + payloadLen + ProtocolConstants.CrcLength;
        if (_buffer.Count < frameLen)
        {
            waitMore = true;
            return false;
        }

        var crcExpected = BinaryPrimitives.ReadUInt16LittleEndian(CollectionsMarshalSpan(9 + payloadLen, 2));
        var crcActual = Crc16.Compute(CollectionsMarshalSpan(0, 9 + payloadLen));
        if (crcExpected != crcActual)
        {
            Stats.CrcFailures++;
            _buffer.RemoveAt(0);
            return false;
        }

        var payload = new byte[payloadLen];
        for (var i = 0; i < payloadLen; i++)
        {
            payload[i] = _buffer[9 + i];
        }

        frame = new ProtocolFrame
        {
            Version = _buffer[2],
            DevAddr = _buffer[3],
            MsgType = _buffer[4],
            Seq = BinaryPrimitives.ReadUInt16LittleEndian(CollectionsMarshalSpan(5, 2)),
            Payload = payload
        };
        Stats.FramesOk++;
        _buffer.RemoveRange(0, frameLen);
        return true;
    }

    private int IndexOfMagic()
    {
        for (var i = 0; i < _buffer.Count - 1; i++)
        {
            if (_buffer[i] == ProtocolConstants.Magic0 && _buffer[i + 1] == ProtocolConstants.Magic1)
            {
                return i;
            }
        }

        return -1;
    }

    private ReadOnlySpan<byte> CollectionsMarshalSpan(int offset, int length)
    {
        var tmp = new byte[length];
        for (var i = 0; i < length; i++)
        {
            tmp[i] = _buffer[offset + i];
        }

        return tmp;
    }
}
