using System.Net;
using System.Net.Sockets;
using HarmonysHapSimulator.Protocol;

namespace HarmonysHapSimulator.Core;

public sealed class TcpSimulatorHost : IAsyncDisposable
{
    private readonly SimulatorConfig _config;
    private readonly SessionLog _log;
    private readonly FaultInjection _faults;
    private readonly CoreBoardEngine _engine;
    private readonly FrameParser _parser = new();
    private readonly object _sendGate = new();
    private readonly Random _rng = new();

    private TcpListener? _listener;
    private TcpClient? _client;
    private NetworkStream? _stream;
    private CancellationTokenSource? _cts;
    private Task? _acceptLoop;
    private Task? _readLoop;
    private DateTime _nextSendAt = DateTime.MinValue;
    private string _clientEndPoint = "";

    public TcpSimulatorHost(SimulatorConfig config, SessionLog log, FaultInjection faults)
    {
        _config = config;
        _log = log;
        _faults = faults;
        _engine = new CoreBoardEngine(config, log, faults);
        _engine.OutboundFrame += SendFrameAsync;
    }

    public CoreBoardEngine Engine => _engine;
    public FrameParseStats ParseStats => _parser.Stats;
    public bool IsListening => _listener != null;
    public bool IsClientConnected => _client?.Connected == true;
    public string ClientEndPoint => _clientEndPoint;
    public event Action? StateChanged;

    public void Start()
    {
        if (_listener != null)
        {
            return;
        }

        var addr = IPAddress.Parse(_config.ListenAddress);
        _listener = new TcpListener(addr, _config.ListenPort);
        _listener.Start();
        _cts = new CancellationTokenSource();
        _acceptLoop = Task.Run(() => AcceptLoop(_cts.Token));
        _log.Info($"模拟器开始监听 {_config.ListenAddress}:{_config.ListenPort}");
        StateChanged?.Invoke();
    }

    public async Task StopAsync()
    {
        _cts?.Cancel();
        try
        {
            _listener?.Stop();
        }
        catch
        {
            // ignore
        }

        _listener = null;
        await DropClientAsync("停止监听");
        if (_acceptLoop != null)
        {
            try { await _acceptLoop; } catch { /* ignore */ }
        }

        _log.Info("模拟器已停止监听");
        StateChanged?.Invoke();
    }

    public async Task DisconnectClientAsync(string reason)
    {
        _log.Info($"主动断开手薄连接：{reason}", injected: true);
        await DropClientAsync(reason);
    }

    public async Task FlashDisconnectAsync()
    {
        _log.Info("注入闪断：断开 2 秒后恢复监听", injected: true);
        await DropClientAsync("闪断");
        await Task.Delay(2000);
    }

    public async ValueTask DisposeAsync() => await StopAsync();

    private async Task AcceptLoop(CancellationToken token)
    {
        while (!token.IsCancellationRequested && _listener != null)
        {
            try
            {
                var client = await _listener.AcceptTcpClientAsync(token);
                if (_client != null)
                {
                    _log.Info("已有手薄连接，拒绝新的连接（一对一）");
                    client.Close();
                    continue;
                }

                _client = client;
                _client.NoDelay = true;
                _stream = client.GetStream();
                _clientEndPoint = client.Client.RemoteEndPoint?.ToString() ?? "";
                _parser.Reset();
                _nextSendAt = DateTime.MinValue;
                _engine.OnClientConnected();
                _log.Info($"接受连接 {_clientEndPoint}");
                StateChanged?.Invoke();
                _readLoop = Task.Run(() => ReadLoop(token), token);
            }
            catch (OperationCanceledException)
            {
                return;
            }
            catch (Exception ex)
            {
                if (!token.IsCancellationRequested)
                {
                    _log.Info($"接受连接失败：{ex.Message}");
                }
            }
        }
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
                    break;
                }

                var frames = _parser.Push(buf.AsSpan(0, n));
                foreach (var frame in frames)
                {
                    await _engine.HandleFrameAsync(frame);
                }
            }
        }
        catch (OperationCanceledException)
        {
        }
        catch (Exception ex)
        {
            _log.Info($"读循环结束：{ex.Message}");
        }

        await DropClientAsync("对端关闭或读失败");
    }

    private async Task SendFrameAsync(ProtocolFrame frame, bool isResponse)
    {
        _ = isResponse;
        byte[] bytes;
        try
        {
            bytes = FrameCodec.Encode(frame);
        }
        catch (Exception ex)
        {
            _log.Info($"组帧失败：{ex.Message}");
            return;
        }

        var injected = false;
        if (_faults.CorruptNextHeader)
        {
            _faults.CorruptNextHeader = false;
            bytes[0] = 0x00;
            injected = true;
            _log.Info("注入：帧头损坏", injected: true);
        }

        if (_faults.CorruptNextLength)
        {
            _faults.CorruptNextLength = false;
            bytes[7] = 0xFF;
            bytes[8] = 0x06; // 1536+ something illegal: 0x06FF = 1791
            injected = true;
            _log.Info("注入：长度非法", injected: true);
        }

        if (_faults.CorruptNextCrc)
        {
            _faults.CorruptNextCrc = false;
            bytes[^1] ^= 0xFF;
            injected = true;
            _log.Info("注入：CRC 错误", injected: true);
        }

        if (_faults.TruncateNextHalf)
        {
            _faults.TruncateNextHalf = false;
            if (bytes.Length > 6)
            {
                bytes = bytes[..(bytes.Length / 2)];
            }

            injected = true;
            _log.Info("注入：半包截断", injected: true);
        }

        var delay = 0;
        if (_config.SatelliteDelayEnabled)
        {
            var min = Math.Max(0, _config.SatelliteDelayMinMs);
            var max = Math.Max(min, _config.SatelliteDelayMaxMs);
            delay = _rng.Next(min, max + 1);
        }

        await DelayFifo(delay);

        NetworkStream? stream;
        lock (_sendGate)
        {
            stream = _stream;
        }

        if (stream is null)
        {
            return;
        }

        try
        {
            await stream.WriteAsync(bytes);
            await stream.FlushAsync();
            _log.Frame("TX", frame, delay > 0 ? $"已发送 延迟{delay}ms" : "已发送", injected);
        }
        catch (Exception ex)
        {
            _log.Info($"发送失败：{ex.Message}");
        }
    }

    private async Task DelayFifo(int delayMs)
    {
        DateTime due;
        lock (_sendGate)
        {
            var now = DateTime.UtcNow;
            var start = _nextSendAt > now ? _nextSendAt : now;
            due = start.AddMilliseconds(delayMs);
            _nextSendAt = due;
        }

        var wait = due - DateTime.UtcNow;
        if (wait > TimeSpan.Zero)
        {
            await Task.Delay(wait);
        }
    }

    private async Task DropClientAsync(string reason)
    {
        TcpClient? client;
        lock (_sendGate)
        {
            client = _client;
            _client = null;
            _stream = null;
            _clientEndPoint = "";
        }

        if (client is null)
        {
            return;
        }

        try { client.Close(); } catch { /* ignore */ }
        _engine.OnClientDisconnected();
        _log.Info($"连接已关闭：{reason}");
        StateChanged?.Invoke();
        await Task.CompletedTask;
    }
}
