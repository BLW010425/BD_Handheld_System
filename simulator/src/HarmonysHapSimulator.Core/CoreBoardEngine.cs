using System.Buffers.Binary;
using System.Text;
using HarmonysHapSimulator.Protocol;

namespace HarmonysHapSimulator.Core;

/// <summary>
/// 核心板业务仿真。命令、事件、失败码只使用 A1-03 已定义取值。
/// </summary>
public sealed class CoreBoardEngine
{
    private readonly object _gate = new();
    private readonly SimulatorConfig _config;
    private readonly SessionLog _log;
    private readonly FaultInjection _faults;
    private readonly DuplicateCache _dup = new();
    private readonly SeqCounter _boardSeq = new();
    private readonly Random _rng = new();
    private readonly Dictionary<ushort, byte> _switches = new();
    private readonly Dictionary<ushort, ParamValue> _params = new();
    private readonly List<ParamDescriptor> _paramDesc = [];
    private readonly List<CachedSms> _smsCache = [];
    private readonly Dictionary<uint, SubmittedSms> _submittedSms = [];
    private readonly List<ushort> _recentReportSeq = [];

    private byte _satState = ProtocolConstants.SatUnregistered;
    private byte _signalRaw = ProtocolConstants.SignalUnknown;
    private byte _callState = ProtocolConstants.CallIdle;
    private byte _callDir = ProtocolConstants.CallDirNone;
    private uint _callId;
    private string _peerNumber = "";
    private ushort _faultCode;
    private uint _nextCallId = 1;
    private uint _nextRxSmsId = 1;
    private bool _connected;
    private bool _synced;
    private bool _queriedInfo;
    private bool _queriedStatus;
    private DateTimeOffset _lastPeerFrame = DateTimeOffset.MinValue;
    private DateTimeOffset _started = DateTimeOffset.UtcNow;
    private CancellationTokenSource? _sessionCts;
    private readonly List<Task> _timers = [];

    public CoreBoardEngine(SimulatorConfig config, SessionLog log, FaultInjection faults)
    {
        _config = config;
        _log = log;
        _faults = faults;
        ResetDeviceTable();
    }

    public event Action? StateChanged;
    public event Func<ProtocolFrame, bool, Task>? OutboundFrame;

    public SimulatorConfig Config => _config;
    public FaultInjection Faults => _faults;

    public BoardSnapshotView Snapshot()
    {
        lock (_gate)
        {
            return new BoardSnapshotView
            {
                ClientConnected = _connected,
                SatState = _satState,
                SignalRaw = _signalRaw,
                CallState = _callState,
                CallDir = _callDir,
                CallId = _callId,
                PeerNumber = _peerNumber,
                FaultCode = _faultCode,
                ActiveFaults = _faults.ActiveLabels(),
                Switches = _switches.Select(kv => (kv.Key, kv.Value)).ToList()
            };
        }
    }

    public void OnClientConnected()
    {
        lock (_gate)
        {
            _connected = true;
            _synced = false;
            _queriedInfo = false;
            _queriedStatus = false;
            _dup.Clear();
            _boardSeq.Reset();
            _recentReportSeq.Clear();
            _lastPeerFrame = DateTimeOffset.Now;
            _sessionCts?.Cancel();
            _sessionCts = new CancellationTokenSource();
            _started = DateTimeOffset.UtcNow;
        }

        _log.Info("手薄已连接，开始心跳与卫星注册流程");
        var token = _sessionCts!.Token;
        _ = RunHeartbeatLoop(token);
        _ = RunSignalLoop(token);
        _ = RunOfflineWatch(token);
        if (_config.AutoRegisterOnConnect)
        {
            _ = RunRegisterSequence(token);
        }

        RaiseState();
    }

    public void OnClientDisconnected()
    {
        lock (_gate)
        {
            _connected = false;
            _synced = false;
            _sessionCts?.Cancel();
            _sessionCts = null;
        }

        _log.Info("手薄链路断开。核心板停止业务上报，通话与卫星态保留到超时或本地操作");
        RaiseState();
    }

    public async Task HandleFrameAsync(ProtocolFrame frame)
    {
        lock (_gate)
        {
            _lastPeerFrame = DateTimeOffset.Now;
        }

        _log.Frame("RX", frame, "收到");

        if (frame.Seq == 0)
        {
            _log.Info("丢弃 seq=0 的完整帧");
            return;
        }

        if (frame.Version != ProtocolConstants.Version)
        {
            if (frame.MsgType == ProtocolConstants.MsgRequest && frame.Payload.Length >= 1)
            {
                await ReplyFail(frame.Seq, frame.Payload[0], ProtocolConstants.FailVersionMismatch);
            }
            else
            {
                _log.Info($"版本不兼容 0x{frame.Version:X2}，非请求帧丢弃");
            }

            return;
        }

        if (frame.DevAddr != ProtocolConstants.DevAddr)
        {
            if (frame.MsgType == ProtocolConstants.MsgRequest && frame.Payload.Length >= 1)
            {
                await ReplyFail(frame.Seq, frame.Payload[0], ProtocolConstants.FailAddrInvalid);
            }

            _log.Info($"地址非法 0x{frame.DevAddr:X2}，帧已处理为丢弃/失败应答");
            return;
        }

        if (frame.MsgType == ProtocolConstants.MsgHeartbeat)
        {
            return;
        }

        if (frame.MsgType != ProtocolConstants.MsgRequest)
        {
            _log.Info($"忽略非请求/心跳消息 type=0x{frame.MsgType:X2}");
            return;
        }

        if (frame.Payload.Length < 1)
        {
            _log.Info("请求负载短于必填长度，返回校验错");
            await ReplyFail(frame.Seq, 0, ProtocolConstants.FailChecksum);
            return;
        }

        var cmd = frame.Payload[0];
        var body = frame.Payload.Length > 1 ? frame.Payload[1..] : [];

        ProtocolFrame? replay = null;
        var mismatch = false;
        var duplicate = false;
        lock (_gate)
        {
            duplicate = _dup.TryReplay(frame.Seq, cmd, out replay, out mismatch);
        }

        if (duplicate || mismatch)
        {
            if (mismatch)
            {
                await ReplyFail(frame.Seq, cmd, ProtocolConstants.FailChecksum);
                return;
            }

            _log.Info($"重复请求 seq={frame.Seq} cmd=0x{cmd:X2}，重发原应答");
            if (replay != null)
            {
                await EmitAsync(replay, isResponse: true);
            }

            return;
        }

        await DispatchAsync(frame.Seq, cmd, body);
    }

    public void StartRegister()
    {
        var token = _sessionCts?.Token ?? CancellationToken.None;
        _ = RunRegisterSequence(token);
    }

    public void SetSatState(byte state, byte? signal = null)
    {
        lock (_gate)
        {
            ApplySatLocked(state, signal);
        }

        _ = ReportSatAsync();
        if (state != ProtocolConstants.SatRegistered && CallInProgress())
        {
            _ = EndCallAsync(ProtocolConstants.FailLinkNotReady);
        }

        RaiseState();
    }

    public void SetSignal(byte raw)
    {
        lock (_gate)
        {
            _signalRaw = raw;
        }

        _ = ReportSignalAsync();
        RaiseState();
    }

    public void SetFault(ushort code)
    {
        lock (_gate)
        {
            _faultCode = code;
        }

        _ = ReportDevAsync();
        RaiseState();
    }

    public void InjectIncomingCall(string number)
    {
        uint callId;
        lock (_gate)
        {
            if (_callState != ProtocolConstants.CallIdle)
            {
                callId = _nextCallId++;
                _log.Info($"通话进行中注入新来电 call_id={callId}（忙线来电）", injected: true);
            }
            else
            {
                callId = _nextCallId++;
                _callId = callId;
                _callDir = ProtocolConstants.CallDirIn;
                _peerNumber = number;
                _callState = ProtocolConstants.CallIncoming;
            }
        }

        _ = ReportIncomingAsync(callId, number);
        if (Snapshot().CallState == ProtocolConstants.CallIncoming && Snapshot().CallId == callId)
        {
            _ = WatchIncomingTimeout(callId, _sessionCts?.Token ?? CancellationToken.None);
        }

        RaiseState();
    }

    public void InjectSmsReceived(string number, string text)
    {
        var bytes = Encoding.UTF8.GetBytes(text ?? "");
        if (bytes.Length is 0 or > 140)
        {
            _log.Info("注入短报文到达失败：正文长度非法");
            return;
        }

        if (!Payloads.IsValidNumber(number))
        {
            _log.Info("注入短报文到达失败：号码非法");
            return;
        }

        CachedSms item;
        lock (_gate)
        {
            item = new CachedSms
            {
                SmsId = _nextRxSmsId++,
                RecvTime = (uint)DateTimeOffset.UtcNow.ToUnixTimeSeconds(),
                Number = number,
                Text = bytes
            };
            if (!_connected)
            {
                if (_smsCache.Count >= _config.SmsCacheMax)
                {
                    _smsCache.RemoveAt(0);
                    _log.Info("断线短报文缓存已满，丢弃最旧一条", injected: true);
                }

                _smsCache.Add(item);
                _log.Info($"断线期间缓存短报文到达 sms_id={item.SmsId}", injected: true);
                return;
            }
        }

        _ = ReportSmsReceivedAsync(item);
    }

    public void RemoteHangup()
    {
        if (!CallInProgress())
        {
            return;
        }

        _ = EndCallAsync(ProtocolConstants.FailOk);
    }

    public void RemoteCancelIncoming()
    {
        lock (_gate)
        {
            if (_callState != ProtocolConstants.CallIncoming)
            {
                return;
            }
        }

        _ = EndCallAsync(ProtocolConstants.FailOk);
    }

    private async Task DispatchAsync(ushort seq, byte cmd, byte[] body)
    {
        if (!ProtocolConstants.IsKnownCommand(cmd))
        {
            await ReplyAndRemember(seq, cmd, false, ProtocolConstants.FailUnsupported, []);
            return;
        }

        if (_faults.ForcedFailCode is { } forced &&
            (_faults.ForcedFailCommand is null || _faults.ForcedFailCommand == cmd))
        {
            _log.Info($"强制失败注入 cmd=0x{cmd:X2} code=0x{forced:X4}", injected: true);
            await ReplyAndRemember(seq, cmd, false, forced, []);
            return;
        }

        if (_faultCode != 0 && cmd is ProtocolConstants.CmdDevSwitchSet or ProtocolConstants.CmdDevParamSet
            or ProtocolConstants.CmdCallStart or ProtocolConstants.CmdSmsSend)
        {
            await ReplyAndRemember(seq, cmd, false, ProtocolConstants.FailFaultReject, []);
            return;
        }

        switch (cmd)
        {
            case ProtocolConstants.CmdDevQueryInfo:
                await HandleQueryInfo(seq, body);
                break;
            case ProtocolConstants.CmdDevQueryStatus:
                await HandleQueryStatus(seq, body);
                break;
            case ProtocolConstants.CmdDevSwitchSet:
                await HandleSwitch(seq, body);
                break;
            case ProtocolConstants.CmdDevParamSet:
                await HandleParam(seq, body);
                break;
            case ProtocolConstants.CmdCallStart:
                await HandleCallStart(seq, body);
                break;
            case ProtocolConstants.CmdCallAnswer:
                await HandleCallAnswer(seq, body);
                break;
            case ProtocolConstants.CmdCallHangup:
                await HandleCallHangup(seq, body);
                break;
            case ProtocolConstants.CmdCallReject:
                await HandleCallReject(seq, body);
                break;
            case ProtocolConstants.CmdSmsSend:
                await HandleSmsSend(seq, body);
                break;
        }
    }

    private async Task HandleQueryInfo(ushort seq, byte[] body)
    {
        _ = body;
        byte[] payload;
        lock (_gate)
        {
            payload = Payloads.QueryInfoBody(
                _config.Model,
                _config.FirmwareVersion,
                ProtocolConstants.Version,
                _switches.Keys.OrderBy(x => x).ToList(),
                _paramDesc);
            _queriedInfo = true;
        }

        await ReplyAndRemember(seq, ProtocolConstants.CmdDevQueryInfo, true, 0, payload);
        await MaybeFinishSync();
    }

    private async Task HandleQueryStatus(ushort seq, byte[] body)
    {
        _ = body;
        byte[] payload;
        lock (_gate)
        {
            payload = Payloads.QueryStatusBody(BuildSnapshotLocked());
            _queriedStatus = true;
        }

        await ReplyAndRemember(seq, ProtocolConstants.CmdDevQueryStatus, true, 0, payload);
        await MaybeFinishSync();
    }

    private async Task HandleSwitch(ushort seq, byte[] body)
    {
        if (body.Length < 3)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdDevSwitchSet, false, ProtocolConstants.FailChecksum, []);
            return;
        }

        var id = BinaryPrimitives.ReadUInt16LittleEndian(body);
        var value = body[2];
        if (id is 0x0000 or 0xFFFF || value > 1)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdDevSwitchSet, false, ProtocolConstants.FailParamInvalid, []);
            return;
        }

        byte actual;
        lock (_gate)
        {
            if (!_switches.ContainsKey(id))
            {
                actual = 0xFF;
            }
            else
            {
                _switches[id] = value;
                actual = _switches[id];
            }
        }

        if (actual == 0xFF)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdDevSwitchSet, false, ProtocolConstants.FailUnsupported, []);
            return;
        }

        var rsp = new byte[3];
        BinaryPrimitives.WriteUInt16LittleEndian(rsp, id);
        rsp[2] = actual;
        await ReplyAndRemember(seq, ProtocolConstants.CmdDevSwitchSet, true, 0, rsp);
        await ReportDevAsync();
        RaiseState();
    }

    private async Task HandleParam(ushort seq, byte[] body)
    {
        if (!Payloads.TryReadParamSet(body, out var id, out var type, out var value))
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdDevParamSet, false, ProtocolConstants.FailChecksum, []);
            return;
        }

        ParamDescriptor? desc;
        lock (_gate)
        {
            desc = _paramDesc.FirstOrDefault(p => p.ParamId == id);
        }

        if (desc is null)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdDevParamSet, false, ProtocolConstants.FailUnsupported, []);
            return;
        }

        if (!desc.Writable || desc.ValueType != type || !Payloads.ValueEncodingValid(type, value))
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdDevParamSet, false, ProtocolConstants.FailParamInvalid, []);
            return;
        }

        lock (_gate)
        {
            _params[id] = new ParamValue { ParamId = id, ValueType = type, Value = value };
        }

        using var ms = new MemoryStream();
        Payloads.WriteU16(ms, id);
        ms.WriteByte(type);
        ms.WriteByte((byte)value.Length);
        ms.Write(value);
        await ReplyAndRemember(seq, ProtocolConstants.CmdDevParamSet, true, 0, ms.ToArray());
        await ReportDevAsync();
        RaiseState();
    }

    private async Task HandleCallStart(ushort seq, byte[] body)
    {
        if (body.Length < 1)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallStart, false, ProtocolConstants.FailChecksum, []);
            return;
        }

        var nlen = body[0];
        if (nlen is < 5 or > 21 || body.Length < 1 + nlen)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallStart, false, ProtocolConstants.FailChecksum, []);
            return;
        }

        var numberBytes = body[1..(1 + nlen)];
        if (!Payloads.TryReadAsciiNumber(numberBytes, out var number) || !Payloads.IsValidNumber(number))
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallStart, false, ProtocolConstants.FailNumberInvalid, []);
            return;
        }

        if (_faults.ForceUnregistered || _satState == ProtocolConstants.SatUnregistered)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallStart, false, ProtocolConstants.FailUnregistered, []);
            return;
        }

        if (_satState is ProtocolConstants.SatRegistering or ProtocolConstants.SatLost)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallStart, false, ProtocolConstants.FailLinkNotReady, []);
            return;
        }

        if (_faults.ForcePeerBusy)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallStart, false, ProtocolConstants.FailPeerBusy, []);
            return;
        }

        if (_faults.ForceCallRejected)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallStart, false, ProtocolConstants.FailRejected, []);
            return;
        }

        uint callId;
        lock (_gate)
        {
            if (_callState != ProtocolConstants.CallIdle)
            {
                callId = 0;
            }
            else
            {
                callId = _nextCallId++;
                _callId = callId;
                _callDir = ProtocolConstants.CallDirOut;
                _peerNumber = number;
                _callState = ProtocolConstants.CallDialing;
            }
        }

        if (callId == 0)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallStart, false, ProtocolConstants.FailBusyLine, []);
            return;
        }

        var okBody = new byte[4];
        BinaryPrimitives.WriteUInt32LittleEndian(okBody, callId);
        await ReplyAndRemember(seq, ProtocolConstants.CmdCallStart, true, 0, okBody);
        RaiseState();
        _ = RunOutboundCall(callId, _sessionCts?.Token ?? CancellationToken.None);
    }

    private async Task HandleCallAnswer(ushort seq, byte[] body)
    {
        if (body.Length < 4)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallAnswer, false, ProtocolConstants.FailChecksum, []);
            return;
        }

        var callId = BinaryPrimitives.ReadUInt32LittleEndian(body);
        if (_satState == ProtocolConstants.SatUnregistered)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallAnswer, false, ProtocolConstants.FailUnregistered, []);
            return;
        }

        if (_satState is ProtocolConstants.SatLost or ProtocolConstants.SatRegistering)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallAnswer, false, ProtocolConstants.FailLinkNotReady, []);
            return;
        }

        bool allowed;
        lock (_gate)
        {
            allowed = _callState == ProtocolConstants.CallIncoming && _callId == callId;
            if (allowed)
            {
                _callState = ProtocolConstants.CallActive;
            }
        }

        if (!allowed)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallAnswer, false, ProtocolConstants.FailStateNotAllowed, []);
            return;
        }

        await ReplyAndRemember(seq, ProtocolConstants.CmdCallAnswer, true, 0, []);
        await ReportCallAsync(callId, ProtocolConstants.CallActive, 0);
        RaiseState();
    }

    private async Task HandleCallHangup(ushort seq, byte[] body)
    {
        if (body.Length < 4)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallHangup, false, ProtocolConstants.FailChecksum, []);
            return;
        }

        var callId = BinaryPrimitives.ReadUInt32LittleEndian(body);
        var idle = false;
        var mismatch = false;
        lock (_gate)
        {
            if (_callState == ProtocolConstants.CallIdle)
            {
                idle = true;
            }
            else if (callId != 0 && callId != _callId)
            {
                mismatch = true;
            }
            else
            {
                _callState = ProtocolConstants.CallEnding;
            }
        }

        if (idle)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallHangup, true, 0, []);
            return;
        }

        if (mismatch)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallHangup, false, ProtocolConstants.FailStateNotAllowed, []);
            return;
        }

        await ReplyAndRemember(seq, ProtocolConstants.CmdCallHangup, true, 0, []);
        var id = Snapshot().CallId;
        await ReportCallAsync(id, ProtocolConstants.CallEnding, 0);
        await Task.Delay(_config.CallEndingMs);
        await FinishIdleAsync(id, 0);
    }

    private async Task HandleCallReject(ushort seq, byte[] body)
    {
        if (body.Length < 4)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallReject, false, ProtocolConstants.FailChecksum, []);
            return;
        }

        var callId = BinaryPrimitives.ReadUInt32LittleEndian(body);
        var rejectActive = false;
        var rejectIncoming = false;
        var rejectBusyOther = false;
        lock (_gate)
        {
            if (_callState == ProtocolConstants.CallActive && _callId == callId)
            {
                rejectActive = true;
            }
            else if (_callState == ProtocolConstants.CallIncoming && (callId == 0 || callId == _callId))
            {
                _callState = ProtocolConstants.CallEnding;
                rejectIncoming = true;
            }
            else if (_callState != ProtocolConstants.CallIdle && _callId != callId)
            {
                rejectBusyOther = true;
            }
        }

        if (rejectActive)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallReject, false, ProtocolConstants.FailStateNotAllowed, []);
            return;
        }

        if (rejectBusyOther)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdCallReject, true, 0, []);
            return;
        }

        _ = rejectIncoming;

        await ReplyAndRemember(seq, ProtocolConstants.CmdCallReject, true, 0, []);
        if (Snapshot().CallState == ProtocolConstants.CallEnding)
        {
            var id = Snapshot().CallId;
            await ReportCallAsync(id, ProtocolConstants.CallEnding, 0);
            await Task.Delay(_config.CallEndingMs);
            await FinishIdleAsync(id, 0);
        }
    }

    private async Task HandleSmsSend(ushort seq, byte[] body)
    {
        if (body.Length < 6)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdSmsSend, false, ProtocolConstants.FailChecksum, []);
            return;
        }

        var smsId = BinaryPrimitives.ReadUInt32LittleEndian(body);
        if (smsId == 0)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdSmsSend, false, ProtocolConstants.FailParamInvalid, []);
            return;
        }

        var nlen = body[4];
        if (nlen is < 5 or > 21 || body.Length < 6 + nlen)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdSmsSend, false, ProtocolConstants.FailChecksum, []);
            return;
        }

        var numberBytes = body[5..(5 + nlen)];
        if (!Payloads.TryReadAsciiNumber(numberBytes, out var number) || !Payloads.IsValidNumber(number))
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdSmsSend, false, ProtocolConstants.FailNumberInvalid, []);
            return;
        }

        var tlen = body[5 + nlen];
        if (body.Length < 6 + nlen + tlen)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdSmsSend, false, ProtocolConstants.FailChecksum, []);
            return;
        }

        var text = body[(6 + nlen)..(6 + nlen + tlen)];
        if (tlen == 0)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdSmsSend, false, ProtocolConstants.FailParamInvalid, []);
            return;
        }

        if (tlen > _config.SmsMaxBytes || tlen > 140)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdSmsSend, false, ProtocolConstants.FailSmsTooLong, []);
            return;
        }

        if (!Payloads.IsUtf8(text))
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdSmsSend, false, ProtocolConstants.FailParamInvalid, []);
            return;
        }

        if (_satState == ProtocolConstants.SatUnregistered)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdSmsSend, false, ProtocolConstants.FailUnregistered, []);
            return;
        }

        if (_satState is ProtocolConstants.SatRegistering or ProtocolConstants.SatLost)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdSmsSend, false, ProtocolConstants.FailLinkNotReady, []);
            return;
        }

        var sameSms = false;
        var smsConflict = false;
        var firstSubmit = false;
        lock (_gate)
        {
            if (_submittedSms.TryGetValue(smsId, out var prev))
            {
                sameSms = prev.Number == number && prev.Text.AsSpan().SequenceEqual(text);
                smsConflict = !sameSms;
            }
            else
            {
                _submittedSms[smsId] = new SubmittedSms { SmsId = smsId, Number = number, Text = text };
                firstSubmit = true;
            }
        }

        if (smsConflict)
        {
            await ReplyAndRemember(seq, ProtocolConstants.CmdSmsSend, false, ProtocolConstants.FailParamInvalid, []);
            return;
        }

        await ReplyAndRemember(seq, ProtocolConstants.CmdSmsSend, true, 0, SubmittedBody(smsId));
        if (firstSubmit)
        {
            _ = ReportSmsLater(smsId, _sessionCts?.Token ?? CancellationToken.None);
        }

        _ = sameSms;
    }

    private static byte[] SubmittedBody(uint smsId)
    {
        var b = new byte[5];
        BinaryPrimitives.WriteUInt32LittleEndian(b, smsId);
        b[4] = ProtocolConstants.SmsStageSubmitted;
        return b;
    }

    private async Task ReportSmsLater(uint smsId, CancellationToken token)
    {
        try
        {
            await Task.Delay(_config.SmsReportDelayMs, token);
        }
        catch (OperationCanceledException)
        {
            return;
        }

        var fail = _faults.SmsReportFail;
        var body = new byte[7];
        BinaryPrimitives.WriteUInt32LittleEndian(body, smsId);
        body[4] = fail ? ProtocolConstants.SmsStageFailed : ProtocolConstants.SmsStageSent;
        BinaryPrimitives.WriteUInt16LittleEndian(body.AsSpan(5, 2), fail ? ProtocolConstants.FailInternal : ProtocolConstants.FailOk);
        await EmitReport(ProtocolConstants.EvtSmsReport, body);
    }

    private async Task RunOutboundCall(uint callId, CancellationToken token)
    {
        try
        {
            await ReportCallAsync(callId, ProtocolConstants.CallDialing, 0);
            await Task.Delay(_config.DialingToRingMs, token);
            lock (_gate)
            {
                if (_callId != callId || _callState != ProtocolConstants.CallDialing)
                {
                    return;
                }

                _callState = ProtocolConstants.CallRingingOut;
            }

            await ReportCallAsync(callId, ProtocolConstants.CallRingingOut, 0);
            RaiseState();
            await Task.Delay(_config.RingToActiveMs, token);
            lock (_gate)
            {
                if (_callId != callId || _callState != ProtocolConstants.CallRingingOut)
                {
                    return;
                }

                _callState = ProtocolConstants.CallActive;
            }

            await ReportCallAsync(callId, ProtocolConstants.CallActive, 0);
            RaiseState();
        }
        catch (OperationCanceledException)
        {
            // 会话结束
        }
    }

    private async Task WatchIncomingTimeout(uint callId, CancellationToken token)
    {
        try
        {
            await Task.Delay(_config.IncomingTimeoutMs, token);
        }
        catch (OperationCanceledException)
        {
            return;
        }

        lock (_gate)
        {
            if (_callId != callId || _callState != ProtocolConstants.CallIncoming)
            {
                return;
            }
        }

        _log.Info($"来电超时未处理 call_id={callId}");
        await EndCallAsync(ProtocolConstants.FailOk);
    }

    private async Task EndCallAsync(ushort fail)
    {
        uint id;
        lock (_gate)
        {
            if (_callState == ProtocolConstants.CallIdle)
            {
                return;
            }

            id = _callId;
            _callState = ProtocolConstants.CallEnding;
        }

        await ReportCallAsync(id, ProtocolConstants.CallEnding, 0);
        await Task.Delay(_config.CallEndingMs);
        await FinishIdleAsync(id, fail);
    }

    private async Task FinishIdleAsync(uint callId, ushort fail)
    {
        lock (_gate)
        {
            if (_callId != callId && _callState != ProtocolConstants.CallIdle)
            {
                // 仍收束当前通话
            }

            _callState = ProtocolConstants.CallIdle;
            _callDir = ProtocolConstants.CallDirNone;
            _callId = 0;
            _peerNumber = "";
        }

        await ReportCallAsync(callId, ProtocolConstants.CallIdle, fail);
        RaiseState();
    }

    private async Task RunRegisterSequence(CancellationToken token)
    {
        try
        {
            if (_faults.ForceUnregistered)
            {
                SetSatState(ProtocolConstants.SatUnregistered, ProtocolConstants.SignalUnknown);
                return;
            }

            SetSatState(ProtocolConstants.SatRegistering, ProtocolConstants.SignalUnknown);
            var wait = _faults.RegisterTimeout ? _config.SatRegisterTimeoutMs + 500 : _config.RegisterDurationMs;
            if (_faults.RegisterTimeout)
            {
                await Task.Delay(_config.SatRegisterTimeoutMs, token);
                SetSatState(ProtocolConstants.SatUnregistered, ProtocolConstants.SignalUnknown);
                _log.Info("注册超时，卫星态回到未注册", injected: true);
                return;
            }

            await Task.Delay(wait, token);
            SetSatState(ProtocolConstants.SatRegistered, _config.DefaultSignalRaw);
            if (_faults.DropAfterRegister)
            {
                await Task.Delay(300, token);
                SetSatState(ProtocolConstants.SatLost, ProtocolConstants.SignalUnknown);
                _log.Info("注册后立即掉线", injected: true);
            }
        }
        catch (OperationCanceledException)
        {
        }
    }

    private async Task RunHeartbeatLoop(CancellationToken token)
    {
        while (!token.IsCancellationRequested)
        {
            try
            {
                await Task.Delay(_config.HeartbeatIntervalMs, token);
                if (_faults.StopHeartbeat)
                {
                    continue;
                }

                uint uptime;
                ushort seq;
                lock (_gate)
                {
                    if (!_connected)
                    {
                        return;
                    }

                    seq = _boardSeq.Next();
                    uptime = (uint)(DateTimeOffset.UtcNow - _started).TotalMilliseconds;
                }

                await EmitAsync(FrameCodec.Heartbeat(seq, ProtocolConstants.RoleCore, uptime), isResponse: false);
            }
            catch (OperationCanceledException)
            {
                return;
            }
        }
    }

    private async Task RunSignalLoop(CancellationToken token)
    {
        while (!token.IsCancellationRequested)
        {
            try
            {
                await Task.Delay(_config.SignalReportPeriodMs, token);
                byte sat;
                lock (_gate)
                {
                    sat = _satState;
                    if (_faults.SignalJitter && sat == ProtocolConstants.SatRegistered)
                    {
                        _signalRaw = (byte)_rng.Next(0, 32);
                    }
                }

                if (sat == ProtocolConstants.SatRegistered)
                {
                    await ReportSignalAsync();
                    RaiseState();
                }
            }
            catch (OperationCanceledException)
            {
                return;
            }
        }
    }

    private async Task RunOfflineWatch(CancellationToken token)
    {
        var missMs = _config.HeartbeatIntervalMs * _config.HeartbeatMissLimit;
        while (!token.IsCancellationRequested)
        {
            try
            {
                await Task.Delay(_config.HeartbeatIntervalMs, token);
                DateTimeOffset last;
                lock (_gate)
                {
                    last = _lastPeerFrame;
                }

                if ((DateTimeOffset.Now - last).TotalMilliseconds > missMs)
                {
                    _log.Info("连续未收到手薄合法帧，核心板判定链路离线");
                    return;
                }
            }
            catch (OperationCanceledException)
            {
                return;
            }
        }
    }

    private async Task MaybeFinishSync()
    {
        List<CachedSms> replay;
        lock (_gate)
        {
            if (_synced || !_queriedInfo || !_queriedStatus)
            {
                return;
            }

            _synced = true;
            replay = _smsCache.ToList();
            _smsCache.Clear();
        }

        _log.Info("状态同步完成，开始补发缓存短报文");
        foreach (var item in replay)
        {
            await ReportSmsReceivedAsync(item);
        }
    }

    private async Task ReplyFail(ushort seq, byte cmd, ushort fail) =>
        await ReplyAndRemember(seq, cmd, false, fail, []);

    private async Task ReplyAndRemember(ushort seq, byte cmd, bool ok, ushort fail, byte[] body)
    {
        var frame = FrameCodec.Response(seq, cmd, ok, fail, body);
        lock (_gate)
        {
            _dup.Remember(seq, cmd, frame);
        }

        if (_faults.DropResponses)
        {
            _log.Info($"注入：丢弃应答 seq={seq} cmd=0x{cmd:X2}", injected: true);
            return;
        }

        if (_faults.ExtraResponseDelayMs > 0)
        {
            _log.Info($"注入：应答额外延迟 {_faults.ExtraResponseDelayMs} ms", injected: true);
            await Task.Delay(_faults.ExtraResponseDelayMs);
        }

        if (_faults.MismatchNextResponseSeq)
        {
            _faults.MismatchNextResponseSeq = false;
            var wrong = seq == 0xFFFF ? (ushort)1 : (ushort)(seq + 1);
            frame = FrameCodec.Response(wrong, cmd, ok, fail, body);
            _log.Info($"注入：应答序列号错配 {seq} -> {wrong}", injected: true);
        }

        await EmitAsync(frame, isResponse: true);

        if (_faults.DuplicateNextResponse)
        {
            _faults.DuplicateNextResponse = false;
            _log.Info("注入：同一应答再发一次", injected: true);
            await EmitAsync(frame, isResponse: true);
        }
    }

    private async Task ReportSatAsync()
    {
        byte[] body;
        lock (_gate)
        {
            body = [_satState, _signalRaw];
        }

        await EmitReport(ProtocolConstants.EvtSatState, body);
    }

    private async Task ReportSignalAsync()
    {
        byte raw;
        lock (_gate)
        {
            raw = _signalRaw;
        }

        await EmitReport(ProtocolConstants.EvtSignal, [raw]);
    }

    private async Task ReportDevAsync()
    {
        byte[] body;
        lock (_gate)
        {
            body = Payloads.DevStateBody(_faultCode, SwitchListLocked(), ParamListLocked());
        }

        await EmitReport(ProtocolConstants.EvtDevState, body);
    }

    private async Task ReportCallAsync(uint callId, byte state, ushort fail)
    {
        var body = new byte[7];
        BinaryPrimitives.WriteUInt32LittleEndian(body, callId);
        body[4] = state;
        BinaryPrimitives.WriteUInt16LittleEndian(body.AsSpan(5, 2), fail);
        await EmitReport(ProtocolConstants.EvtCallState, body);
    }

    private async Task ReportIncomingAsync(uint callId, string number)
    {
        var num = Encoding.ASCII.GetBytes(number ?? "");
        if (num.Length > 21)
        {
            num = num[..21];
        }

        var body = new byte[5 + num.Length];
        BinaryPrimitives.WriteUInt32LittleEndian(body, callId);
        body[4] = (byte)num.Length;
        num.CopyTo(body.AsSpan(5));
        await EmitReport(ProtocolConstants.EvtIncomingCall, body);
    }

    private async Task ReportSmsReceivedAsync(CachedSms item)
    {
        var num = Encoding.ASCII.GetBytes(item.Number);
        var body = new byte[10 + num.Length + item.Text.Length];
        BinaryPrimitives.WriteUInt32LittleEndian(body, item.SmsId);
        BinaryPrimitives.WriteUInt32LittleEndian(body.AsSpan(4, 4), item.RecvTime);
        body[8] = (byte)num.Length;
        num.CopyTo(body.AsSpan(9));
        body[9 + num.Length] = (byte)item.Text.Length;
        item.Text.CopyTo(body.AsSpan(10 + num.Length));
        await EmitReport(ProtocolConstants.EvtSmsReceived, body);
    }

    private async Task EmitReport(byte evt, byte[] body)
    {
        if (!IsConnected())
        {
            _log.Info($"链路未连接，抑制上报 {ProtocolConstants.EventName(evt)}");
            return;
        }

        ushort seq;
        lock (_gate)
        {
            seq = _boardSeq.Next();
            _recentReportSeq.Add(seq);
            if (_recentReportSeq.Count > ProtocolConstants.DuplicateWindow)
            {
                _recentReportSeq.RemoveAt(0);
            }
        }

        await EmitAsync(FrameCodec.Report(seq, evt, body), isResponse: false);
    }

    private async Task EmitAsync(ProtocolFrame frame, bool isResponse)
    {
        var handler = OutboundFrame;
        if (handler is null)
        {
            return;
        }

        await handler(frame, isResponse);
    }

    private bool IsConnected()
    {
        lock (_gate)
        {
            return _connected;
        }
    }

    private bool CallInProgress()
    {
        lock (_gate)
        {
            return _callState != ProtocolConstants.CallIdle;
        }
    }

    private void ApplySatLocked(byte state, byte? signal)
    {
        _satState = state;
        if (signal is { } s)
        {
            _signalRaw = s;
        }
        else if (state != ProtocolConstants.SatRegistered)
        {
            _signalRaw = ProtocolConstants.SignalUnknown;
        }
    }

    private StatusSnapshot BuildSnapshotLocked() => new()
    {
        SatState = _satState,
        SignalRaw = _signalRaw,
        CallState = _callState,
        CallDir = _callDir,
        CallId = _callId,
        PeerNumber = _peerNumber,
        FaultCode = _faultCode,
        Switches = SwitchListLocked(),
        Params = ParamListLocked()
    };

    private List<SwitchValue> SwitchListLocked() =>
        _switches.OrderBy(kv => kv.Key).Select(kv => new SwitchValue { SwitchId = kv.Key, Value = kv.Value }).ToList();

    private List<ParamValue> ParamListLocked() =>
        _params.OrderBy(kv => kv.Key).Select(kv => kv.Value).ToList();

    private void ResetDeviceTable()
    {
        _switches.Clear();
        foreach (var s in _config.Switches)
        {
            _switches[s.Id] = s.Initial;
        }

        _params.Clear();
        _paramDesc.Clear();
        foreach (var p in _config.Params)
        {
            _paramDesc.Add(new ParamDescriptor { ParamId = p.Id, ValueType = p.ValueType, Writable = p.Writable });
            _params[p.Id] = new ParamValue
            {
                ParamId = p.Id,
                ValueType = p.ValueType,
                Value = DecodeInitial(p)
            };
        }
    }

    private static byte[] DecodeInitial(ParamConfig p)
    {
        if (p.ValueType == ProtocolConstants.ValueTypeText)
        {
            return Payloads.TruncateUtf8(p.InitialText ?? "", 32);
        }

        if (!string.IsNullOrWhiteSpace(p.InitialHex))
        {
            var hex = p.InitialHex.Replace(" ", "");
            var bytes = new byte[hex.Length / 2];
            for (var i = 0; i < bytes.Length; i++)
            {
                bytes[i] = Convert.ToByte(hex.Substring(i * 2, 2), 16);
            }

            return bytes;
        }

        return p.ValueType switch
        {
            ProtocolConstants.ValueTypeU16 => [0, 0],
            ProtocolConstants.ValueTypeU32 or ProtocolConstants.ValueTypeI32 => [0, 0, 0, 0],
            _ => [0]
        };
    }

    private void RaiseState() => StateChanged?.Invoke();
}
