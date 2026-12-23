using System.Buffers.Binary;
using System.Net.Sockets;
using System.Text;
using HarmonysHapSimulator.Protocol;

namespace HarmonysHapSimulator.Core;

/// <summary>
/// 场景自测用手薄探针。只发 V1.0 已定义帧，不改变协议语义。
/// </summary>
public sealed class HapProbeClient : IAsyncDisposable
{
    private readonly TcpClient _tcp = new();
    private readonly FrameParser _parser = new();
    private readonly SeqCounter _reqSeq = new();
    private readonly SeqCounter _hbSeq = new();
    private readonly List<ProtocolFrame> _inbox = [];
    private readonly object _gate = new();
    private NetworkStream? _stream;
    private CancellationTokenSource? _cts;
    private Task? _readLoop;
    private DateTimeOffset _started = DateTimeOffset.UtcNow;

    public IReadOnlyList<ProtocolFrame> Inbox
    {
        get
        {
            lock (_gate)
            {
                return _inbox.ToList();
            }
        }
    }

    public async Task ConnectAsync(string host, int port, CancellationToken token = default)
    {
        await _tcp.ConnectAsync(host, port, token);
        _tcp.NoDelay = true;
        _stream = _tcp.GetStream();
        _cts = new CancellationTokenSource();
        _started = DateTimeOffset.UtcNow;
        _readLoop = Task.Run(() => ReadLoop(_cts.Token));
    }

    public async Task<ProtocolFrame> RequestAsync(byte cmd, byte[]? body, int timeoutMs, CancellationToken token = default)
    {
        var seq = _reqSeq.Next();
        var frame = FrameCodec.Request(seq, cmd, body ?? []);
        await SendAsync(frame, token);
        var deadline = DateTime.UtcNow.AddMilliseconds(timeoutMs);
        while (DateTime.UtcNow < deadline)
        {
            ProtocolFrame? hit;
            lock (_gate)
            {
                hit = _inbox.FirstOrDefault(f =>
                    f.MsgType == ProtocolConstants.MsgResponse && f.Seq == seq);
                if (hit != null)
                {
                    _inbox.Remove(hit);
                }
            }

            if (hit != null)
            {
                return hit;
            }

            await Task.Delay(20, token);
        }

        throw new TimeoutException($"等待 {ProtocolConstants.CommandName(cmd)} 应答超时");
    }

    public async Task SendHeartbeatAsync(CancellationToken token = default)
    {
        var uptime = (uint)(DateTimeOffset.UtcNow - _started).TotalMilliseconds;
        await SendAsync(FrameCodec.Heartbeat(_hbSeq.Next(), ProtocolConstants.RoleHandheld, uptime), token);
    }

    public async Task<ProtocolFrame> WaitEventAsync(byte evt, int timeoutMs, Func<ProtocolFrame, bool>? pred = null, CancellationToken token = default)
    {
        var deadline = DateTime.UtcNow.AddMilliseconds(timeoutMs);
        while (DateTime.UtcNow < deadline)
        {
            ProtocolFrame? hit;
            lock (_gate)
            {
                hit = _inbox.FirstOrDefault(f =>
                    f.MsgType == ProtocolConstants.MsgReport &&
                    f.Payload.Length > 0 &&
                    f.Payload[0] == evt &&
                    (pred == null || pred(f)));
                if (hit != null)
                {
                    _inbox.Remove(hit);
                }
            }

            if (hit != null)
            {
                return hit;
            }

            await SendHeartbeatAsync(token);
            await Task.Delay(50, token);
        }

        throw new TimeoutException($"等待 {ProtocolConstants.EventName(evt)} 超时");
    }

    public async Task SendRawAsync(byte[] bytes, CancellationToken token = default)
    {
        if (_stream is null)
        {
            throw new InvalidOperationException("未连接");
        }

        await _stream.WriteAsync(bytes, token);
    }

    public async ValueTask DisposeAsync()
    {
        _cts?.Cancel();
        try { _tcp.Close(); } catch { /* ignore */ }
        if (_readLoop != null)
        {
            try { await _readLoop; } catch { /* ignore */ }
        }
    }

    private async Task SendAsync(ProtocolFrame frame, CancellationToken token)
    {
        if (_stream is null)
        {
            throw new InvalidOperationException("未连接");
        }

        var bytes = FrameCodec.Encode(frame);
        await _stream.WriteAsync(bytes, token);
    }

    private async Task ReadLoop(CancellationToken token)
    {
        var buf = new byte[4096];
        try
        {
            while (!token.IsCancellationRequested && _stream != null)
            {
                var n = await _stream.ReadAsync(buf.AsMemory(0, buf.Length), token);
                if (n == 0)
                {
                    return;
                }

                var frames = _parser.Push(buf.AsSpan(0, n));
                lock (_gate)
                {
                    _inbox.AddRange(frames);
                }
            }
        }
        catch
        {
            // 连接关闭
        }
    }

    public static byte[] CallStartBody(string number)
    {
        var n = Encoding.ASCII.GetBytes(number);
        var body = new byte[1 + n.Length];
        body[0] = (byte)n.Length;
        n.CopyTo(body.AsSpan(1));
        return body;
    }

    public static byte[] CallIdBody(uint callId)
    {
        var body = new byte[4];
        BinaryPrimitives.WriteUInt32LittleEndian(body, callId);
        return body;
    }

    public static byte[] SmsSendBody(uint smsId, string number, string text)
    {
        var n = Encoding.ASCII.GetBytes(number);
        var t = Encoding.UTF8.GetBytes(text);
        var body = new byte[6 + n.Length + t.Length];
        BinaryPrimitives.WriteUInt32LittleEndian(body, smsId);
        body[4] = (byte)n.Length;
        n.CopyTo(body.AsSpan(5));
        body[5 + n.Length] = (byte)t.Length;
        t.CopyTo(body.AsSpan(6 + n.Length));
        return body;
    }

    public static byte[] SwitchBody(ushort id, byte value)
    {
        var body = new byte[3];
        BinaryPrimitives.WriteUInt16LittleEndian(body, id);
        body[2] = value;
        return body;
    }
}
