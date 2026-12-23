using System.Buffers.Binary;
using HarmonysHapSimulator.Protocol;

namespace HarmonysHapSimulator.Core;

public sealed class ScenarioResult
{
    public string Name { get; init; } = "";
    public bool Passed { get; init; }
    public string Detail { get; init; } = "";
}

public static class ScenarioCatalog
{
    public static IReadOnlyList<string> Names { get; } =
    [
        "outbound-success",
        "outbound-fail",
        "incoming-answer",
        "incoming-reject",
        "sms-success",
        "sms-fail",
        "disconnect-reconnect",
        "slow-link"
    ];
}

public sealed class ScenarioRunner
{
    public async Task<IReadOnlyList<ScenarioResult>> RunAllAsync(CancellationToken token = default)
    {
        var results = new List<ScenarioResult>();
        foreach (var name in ScenarioCatalog.Names)
        {
            results.Add(await RunAsync(name, token));
        }

        return results;
    }

    public async Task<ScenarioResult> RunAsync(string name, CancellationToken token = default)
    {
        try
        {
            return name switch
            {
                "outbound-success" => await OutboundSuccess(token),
                "outbound-fail" => await OutboundFail(token),
                "incoming-answer" => await IncomingAnswer(token),
                "incoming-reject" => await IncomingReject(token),
                "sms-success" => await SmsSuccess(token),
                "sms-fail" => await SmsFail(token),
                "disconnect-reconnect" => await DisconnectReconnect(token),
                "slow-link" => await SlowLink(token),
                _ => new ScenarioResult { Name = name, Passed = false, Detail = "未知场景" }
            };
        }
        catch (Exception ex)
        {
            return new ScenarioResult { Name = name, Passed = false, Detail = ex.Message };
        }
    }

    private static SimulatorConfig FastConfig(int port)
    {
        var cfg = new SimulatorConfig { ListenAddress = "127.0.0.1", ListenPort = port };
        return cfg.ForFastSelfTest();
    }

    private static async Task<(TcpSimulatorHost host, HapProbeClient hap, SessionLog log)> StartPair(SimulatorConfig cfg, CancellationToken token)
    {
        var log = new SessionLog();
        var faults = new FaultInjection();
        var host = new TcpSimulatorHost(cfg, log, faults);
        host.Start();
        await Task.Delay(50, token);
        var hap = new HapProbeClient();
        await hap.ConnectAsync(cfg.ListenAddress, cfg.ListenPort, token);
        return (host, hap, log);
    }

    private static async Task SyncAndRegister(TcpSimulatorHost host, HapProbeClient hap, CancellationToken token)
    {
        var info = await hap.RequestAsync(ProtocolConstants.CmdDevQueryInfo, [], 2000, token);
        AssertOk(info);
        var st = await hap.RequestAsync(ProtocolConstants.CmdDevQueryStatus, [], 2000, token);
        AssertOk(st);
        await hap.WaitEventAsync(ProtocolConstants.EvtSatState, 3000, f => f.Payload.Length > 1 && f.Payload[1] == ProtocolConstants.SatRegistered, token);
    }

    private static async Task<ScenarioResult> OutboundSuccess(CancellationToken token)
    {
        var cfg = FastConfig(19101);
        var (host, hap, _) = await StartPair(cfg, token);
        await using var _h = host;
        await using var _c = hap;
        await SyncAndRegister(host, hap, token);
        var rsp = await hap.RequestAsync(ProtocolConstants.CmdCallStart, HapProbeClient.CallStartBody("12345678"), 8000, token);
        AssertOk(rsp);
        FrameCodec.TryParseResponse(rsp, out _, out _, out _, out var body);
        var callId = BinaryPrimitives.ReadUInt32LittleEndian(body);
        await hap.WaitEventAsync(ProtocolConstants.EvtCallState, 3000, f => f.Payload.Length > 5 && f.Payload[5] == ProtocolConstants.CallActive, token);
        var hang = await hap.RequestAsync(ProtocolConstants.CmdCallHangup, HapProbeClient.CallIdBody(callId), 3000, token);
        AssertOk(hang);
        await hap.WaitEventAsync(ProtocolConstants.EvtCallState, 3000, f => f.Payload.Length > 5 && f.Payload[5] == ProtocolConstants.CallIdle, token);
        return Pass("outbound-success");
    }

    private static async Task<ScenarioResult> OutboundFail(CancellationToken token)
    {
        var cfg = FastConfig(19102);
        var (host, hap, _) = await StartPair(cfg, token);
        await using var _h = host;
        await using var _c = hap;
        await SyncAndRegister(host, hap, token);
        host.Engine.Faults.ForcePeerBusy = true;
        var rsp = await hap.RequestAsync(ProtocolConstants.CmdCallStart, HapProbeClient.CallStartBody("12345678"), 8000, token);
        FrameCodec.TryParseResponse(rsp, out _, out var ok, out var fail, out _);
        if (ok || fail != ProtocolConstants.FailPeerBusy)
        {
            return Fail("outbound-fail", $"期望对方忙，实际 ok={ok} fail=0x{fail:X4}");
        }

        return Pass("outbound-fail");
    }

    private static async Task<ScenarioResult> IncomingAnswer(CancellationToken token)
    {
        var cfg = FastConfig(19103);
        var (host, hap, _) = await StartPair(cfg, token);
        await using var _h = host;
        await using var _c = hap;
        await SyncAndRegister(host, hap, token);
        host.Engine.InjectIncomingCall("87654321");
        var incoming = await hap.WaitEventAsync(ProtocolConstants.EvtIncomingCall, 3000, token: token);
        var callId = BinaryPrimitives.ReadUInt32LittleEndian(incoming.Payload.AsSpan(1, 4));
        var ans = await hap.RequestAsync(ProtocolConstants.CmdCallAnswer, HapProbeClient.CallIdBody(callId), 3000, token);
        AssertOk(ans);
        await hap.WaitEventAsync(ProtocolConstants.EvtCallState, 3000, f => f.Payload.Length > 5 && f.Payload[5] == ProtocolConstants.CallActive, token);
        return Pass("incoming-answer");
    }

    private static async Task<ScenarioResult> IncomingReject(CancellationToken token)
    {
        var cfg = FastConfig(19104);
        var (host, hap, _) = await StartPair(cfg, token);
        await using var _h = host;
        await using var _c = hap;
        await SyncAndRegister(host, hap, token);
        host.Engine.InjectIncomingCall("87654321");
        var incoming = await hap.WaitEventAsync(ProtocolConstants.EvtIncomingCall, 3000, token: token);
        var callId = BinaryPrimitives.ReadUInt32LittleEndian(incoming.Payload.AsSpan(1, 4));
        var rej = await hap.RequestAsync(ProtocolConstants.CmdCallReject, HapProbeClient.CallIdBody(callId), 3000, token);
        AssertOk(rej);
        await hap.WaitEventAsync(ProtocolConstants.EvtCallState, 3000, f => f.Payload.Length > 5 && f.Payload[5] == ProtocolConstants.CallIdle, token);
        return Pass("incoming-reject");
    }

    private static async Task<ScenarioResult> SmsSuccess(CancellationToken token)
    {
        var cfg = FastConfig(19105);
        var (host, hap, _) = await StartPair(cfg, token);
        await using var _h = host;
        await using var _c = hap;
        await SyncAndRegister(host, hap, token);
        var rsp = await hap.RequestAsync(ProtocolConstants.CmdSmsSend, HapProbeClient.SmsSendBody(11, "12345678", "hello"), 3000, token);
        AssertOk(rsp);
        await hap.WaitEventAsync(ProtocolConstants.EvtSmsReport, 3000, f => f.Payload.Length > 5 && f.Payload[5] == ProtocolConstants.SmsStageSent, token);
        return Pass("sms-success");
    }

    private static async Task<ScenarioResult> SmsFail(CancellationToken token)
    {
        var cfg = FastConfig(19106);
        var (host, hap, _) = await StartPair(cfg, token);
        await using var _h = host;
        await using var _c = hap;
        await SyncAndRegister(host, hap, token);
        host.Engine.Faults.SmsReportFail = true;
        var rsp = await hap.RequestAsync(ProtocolConstants.CmdSmsSend, HapProbeClient.SmsSendBody(12, "12345678", "hello"), 3000, token);
        AssertOk(rsp);
        await hap.WaitEventAsync(ProtocolConstants.EvtSmsReport, 3000, f => f.Payload.Length > 5 && f.Payload[5] == ProtocolConstants.SmsStageFailed, token);
        return Pass("sms-fail");
    }

    private static async Task<ScenarioResult> DisconnectReconnect(CancellationToken token)
    {
        var cfg = FastConfig(19107);
        var (host, hap, _) = await StartPair(cfg, token);
        await using var _h = host;
        await SyncAndRegister(host, hap, token);
        host.Engine.InjectSmsReceived("12345678", "cached");
        await hap.DisposeAsync();
        await Task.Delay(100, token);
        host.Engine.InjectSmsReceived("12345678", "offline-sms");
        var hap2 = new HapProbeClient();
        await using var _c2 = hap2;
        await hap2.ConnectAsync(cfg.ListenAddress, cfg.ListenPort, token);
        var info = await hap2.RequestAsync(ProtocolConstants.CmdDevQueryInfo, [], 2000, token);
        AssertOk(info);
        var st = await hap2.RequestAsync(ProtocolConstants.CmdDevQueryStatus, [], 2000, token);
        AssertOk(st);
        await hap2.WaitEventAsync(ProtocolConstants.EvtSmsReceived, 3000, token: token);
        return Pass("disconnect-reconnect");
    }

    private static async Task<ScenarioResult> SlowLink(CancellationToken token)
    {
        var cfg = FastConfig(19108);
        cfg.SatelliteDelayEnabled = true;
        cfg.SatelliteDelayMinMs = 100;
        cfg.SatelliteDelayMaxMs = 200;
        var (host, hap, _) = await StartPair(cfg, token);
        await using var _h = host;
        await using var _c = hap;
        var sw = System.Diagnostics.Stopwatch.StartNew();
        var info = await hap.RequestAsync(ProtocolConstants.CmdDevQueryInfo, [], 2000, token);
        sw.Stop();
        AssertOk(info);
        if (sw.ElapsedMilliseconds < 80)
        {
            return Fail("slow-link", $"时延未生效，耗时 {sw.ElapsedMilliseconds} ms");
        }

        return Pass("slow-link", $"查询耗时 {sw.ElapsedMilliseconds} ms");
    }

    private static void AssertOk(ProtocolFrame rsp)
    {
        if (!FrameCodec.TryParseResponse(rsp, out _, out var ok, out var fail, out _) || !ok)
        {
            throw new InvalidOperationException($"应答失败 0x{fail:X4}");
        }
    }

    private static ScenarioResult Pass(string name, string detail = "通过") =>
        new() { Name = name, Passed = true, Detail = detail };

    private static ScenarioResult Fail(string name, string detail) =>
        new() { Name = name, Passed = false, Detail = detail };
}
