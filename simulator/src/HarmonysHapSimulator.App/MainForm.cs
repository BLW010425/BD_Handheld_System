using HarmonysHapSimulator.Core;
using HarmonysHapSimulator.Protocol;

namespace HarmonysHapSimulator.App;

internal sealed class MainForm : Form
{
    private readonly SimulatorConfig _config;
    private readonly SessionLog _log = new();
    private readonly FaultInjection _faults = new();
    private TcpSimulatorHost? _host;

    private readonly TextBox _addr = new() { Text = "0.0.0.0", Width = 110 };
    private readonly NumericUpDown _port = new() { Minimum = 1, Maximum = 65535, Value = 19001, Width = 80 };
    private readonly Label _listenState = new() { AutoSize = true, Text = "未监听" };
    private readonly Label _linkState = new() { AutoSize = true, Text = "手薄未连接" };
    private readonly Label _satState = new() { AutoSize = true, Text = "卫星：未注册" };
    private readonly Label _callState = new() { AutoSize = true, Text = "通话：空闲" };
    private readonly Label _signalState = new() { AutoSize = true, Text = "信号：—" };
    private readonly Label _faultState = new() { AutoSize = true, Text = "故障：无" };
    private readonly ListBox _frames = new() { Dock = DockStyle.Fill, HorizontalScrollbar = true, Font = new Font("Consolas", 9f) };
    private readonly CheckBox _delayOn = new() { Text = "卫星链路时延（默认开）", Checked = true, AutoSize = true };
    private readonly NumericUpDown _delayMin = new() { Minimum = 0, Maximum = 5000, Value = 100, Width = 70 };
    private readonly NumericUpDown _delayMax = new() { Minimum = 0, Maximum = 5000, Value = 1500, Width = 70 };
    private readonly TextBox _incomingNumber = new() { Text = "13800138000", Width = 120 };
    private readonly TextBox _smsNumber = new() { Text = "13800138000", Width = 120 };
    private readonly TextBox _smsText = new() { Text = "模拟短报文", Width = 160 };
    private readonly CheckBox _dropRsp = Flag("应答永不回");
    private readonly CheckBox _dupRsp = Flag("下一应答发两次");
    private readonly CheckBox _badSeq = Flag("下一应答序列号错配");
    private readonly CheckBox _crc = Flag("下一帧 CRC 错");
    private readonly CheckBox _len = Flag("下一帧长度错");
    private readonly CheckBox _hdr = Flag("下一帧帧头损坏");
    private readonly CheckBox _half = Flag("下一帧半包截断");
    private readonly CheckBox _noHb = Flag("停止心跳");
    private readonly CheckBox _regTimeout = Flag("注册超时");
    private readonly CheckBox _dropAfter = Flag("注册后立即掉线");
    private readonly CheckBox _jitter = Flag("信号抖动");
    private readonly CheckBox _peerBusy = Flag("呼出对方忙");
    private readonly CheckBox _rejected = Flag("呼出被拒绝");
    private readonly CheckBox _unreg = Flag("强制未注册");
    private readonly CheckBox _smsFail = Flag("短报文回执失败");
    private readonly NumericUpDown _extraDelay = new() { Minimum = 0, Maximum = 20000, Value = 0, Width = 70 };
    private readonly ComboBox _failCode = new() { DropDownStyle = ComboBoxStyle.DropDownList, Width = 180 };

    public MainForm()
    {
        var cfgPath = Path.Combine(AppContext.BaseDirectory, "simulator.json");
        _config = SimulatorConfig.LoadOrDefault(File.Exists(cfgPath) ? cfgPath : null);
        Text = "Harmonys HAP 协议模拟器 V1.0";
        Width = 1180;
        Height = 760;
        StartPosition = FormStartPosition.CenterScreen;
        Font = new Font("Microsoft YaHei UI", 9f);

        _addr.Text = _config.ListenAddress;
        _port.Value = _config.ListenPort;
        _delayOn.Checked = _config.SatelliteDelayEnabled;
        _delayMin.Value = _config.SatelliteDelayMinMs;
        _delayMax.Value = _config.SatelliteDelayMaxMs;

        _failCode.Items.Add("不强制失败");
        foreach (var code in new ushort[]
                 {
                     ProtocolConstants.FailUnregistered, ProtocolConstants.FailPeerBusy, ProtocolConstants.FailBusyLine,
                     ProtocolConstants.FailRejected, ProtocolConstants.FailChecksum, ProtocolConstants.FailParamInvalid,
                     ProtocolConstants.FailDeviceBusy, ProtocolConstants.FailUnsupported, ProtocolConstants.FailLinkNotReady,
                     ProtocolConstants.FailStateNotAllowed, ProtocolConstants.FailNumberInvalid, ProtocolConstants.FailFaultReject,
                     ProtocolConstants.FailInternal, ProtocolConstants.FailVersionMismatch, ProtocolConstants.FailAddrInvalid,
                     ProtocolConstants.FailSmsTooLong
                 })
        {
            _failCode.Items.Add($"0x{code:X4} {ProtocolConstants.FailName(code)}");
        }

        _failCode.SelectedIndex = 0;
        _log.EntryAdded += OnLog;
        BuildLayout();
        var timer = new System.Windows.Forms.Timer { Interval = 300 };
        timer.Tick += (_, _) => RefreshState();
        timer.Start();
        FormClosed += async (_, _) =>
        {
            if (_host != null)
            {
                await _host.StopAsync();
            }
        };
    }

    private static CheckBox Flag(string text) => new() { Text = text, AutoSize = true };

    private void BuildLayout()
    {
        var root = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 2, RowCount = 1 };
        root.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 430));
        root.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));

        var left = new FlowLayoutPanel { Dock = DockStyle.Fill, AutoScroll = true, FlowDirection = FlowDirection.TopDown, WrapContents = false, Padding = new Padding(8) };
        left.Controls.Add(Header("连接"));
        left.Controls.Add(Row(new Label { Text = "地址", AutoSize = true }, _addr, new Label { Text = "端口", AutoSize = true }, _port));
        left.Controls.Add(Row(Btn("开始监听", OnStart), Btn("停止监听", OnStop), Btn("断开手薄", OnDisconnect), Btn("闪断 2 秒", OnFlash)));
        left.Controls.Add(_listenState);
        left.Controls.Add(_linkState);

        left.Controls.Add(Header("设备 / 卫星 / 通话"));
        left.Controls.Add(_satState);
        left.Controls.Add(_signalState);
        left.Controls.Add(_callState);
        left.Controls.Add(_faultState);
        left.Controls.Add(Row(Btn("开始注册", () => _host?.Engine.StartRegister()), Btn("信号丢失", () => _host?.Engine.SetSatState(ProtocolConstants.SatLost)), Btn("已注册", () => _host?.Engine.SetSatState(ProtocolConstants.SatRegistered, 20))));
        left.Controls.Add(Row(Btn("对端挂断", () => _host?.Engine.RemoteHangup()), Btn("对端取消来电", () => _host?.Engine.RemoteCancelIncoming()), Btn("注入故障码 1", () => _host?.Engine.SetFault(1)), Btn("清除故障", () => _host?.Engine.SetFault(0))));

        left.Controls.Add(Header("主动上报"));
        left.Controls.Add(Row(new Label { Text = "来电号码", AutoSize = true }, _incomingNumber, Btn("注入来电", () => _host?.Engine.InjectIncomingCall(_incomingNumber.Text.Trim()))));
        left.Controls.Add(Row(new Label { Text = "短信号码", AutoSize = true }, _smsNumber));
        left.Controls.Add(Row(_smsText, Btn("注入短报文到达", () => _host?.Engine.InjectSmsReceived(_smsNumber.Text.Trim(), _smsText.Text))));

        left.Controls.Add(Header("链路时延"));
        left.Controls.Add(_delayOn);
        left.Controls.Add(Row(new Label { Text = "最小 ms", AutoSize = true }, _delayMin, new Label { Text = "最大 ms", AutoSize = true }, _delayMax));

        left.Controls.Add(Header("故障注入"));
        foreach (var c in new Control[] { _dropRsp, _dupRsp, _badSeq, _crc, _len, _hdr, _half, _noHb, _regTimeout, _dropAfter, _jitter, _peerBusy, _rejected, _unreg, _smsFail })
        {
            left.Controls.Add(c);
        }

        left.Controls.Add(Row(new Label { Text = "额外应答延迟 ms", AutoSize = true }, _extraDelay));
        left.Controls.Add(_failCode);
        left.Controls.Add(Btn("应用故障开关", ApplyFaults));
        left.Controls.Add(Btn("运行 8 个场景自测", OnRunScenarios));
        left.Controls.Add(Row(Btn("导出 TXT", () => Export(false)), Btn("导出 CSV", () => Export(true)), Btn("清空日志", () => { _log.Clear(); _frames.Items.Clear(); })));

        var right = new Panel { Dock = DockStyle.Fill, Padding = new Padding(8) };
        right.Controls.Add(_frames);
        right.Controls.Add(new Label { Text = "帧日志 / 时间线", Dock = DockStyle.Top, Height = 24 });

        root.Controls.Add(left, 0, 0);
        root.Controls.Add(right, 1, 0);
        Controls.Add(root);
    }

    private static Label Header(string text) => new() { Text = text, AutoSize = true, Font = new Font("Microsoft YaHei UI", 10f, FontStyle.Bold), Margin = new Padding(0, 10, 0, 4) };

    private static FlowLayoutPanel Row(params Control[] controls)
    {
        var p = new FlowLayoutPanel { AutoSize = true, WrapContents = false };
        p.Controls.AddRange(controls);
        return p;
    }

    private static Button Btn(string text, Action click)
    {
        var b = new Button { Text = text, AutoSize = true };
        b.Click += (_, _) => click();
        return b;
    }

    private static Button Btn(string text, Func<Task> click)
    {
        var b = new Button { Text = text, AutoSize = true };
        b.Click += async (_, _) => await click();
        return b;
    }

    private void OnStart()
    {
        ApplyFaults();
        _config.ListenAddress = _addr.Text.Trim();
        _config.ListenPort = (int)_port.Value;
        _config.SatelliteDelayEnabled = _delayOn.Checked;
        _config.SatelliteDelayMinMs = (int)_delayMin.Value;
        _config.SatelliteDelayMaxMs = (int)_delayMax.Value;
        _host = new TcpSimulatorHost(_config, _log, _faults);
        _host.StateChanged += () => BeginInvoke(RefreshState);
        _host.Engine.StateChanged += () => BeginInvoke(RefreshState);
        _host.Start();
        RefreshState();
    }

    private async void OnStop()
    {
        if (_host != null)
        {
            await _host.StopAsync();
            _host = null;
        }

        RefreshState();
    }

    private async void OnDisconnect()
    {
        if (_host != null)
        {
            await _host.DisconnectClientAsync("界面断开");
        }
    }

    private async void OnFlash()
    {
        if (_host != null)
        {
            await _host.FlashDisconnectAsync();
        }
    }

    private void ApplyFaults()
    {
        _faults.DropResponses = _dropRsp.Checked;
        _faults.DuplicateNextResponse = _dupRsp.Checked;
        _faults.MismatchNextResponseSeq = _badSeq.Checked;
        _faults.CorruptNextCrc = _crc.Checked;
        _faults.CorruptNextLength = _len.Checked;
        _faults.CorruptNextHeader = _hdr.Checked;
        _faults.TruncateNextHalf = _half.Checked;
        _faults.StopHeartbeat = _noHb.Checked;
        _faults.RegisterTimeout = _regTimeout.Checked;
        _faults.DropAfterRegister = _dropAfter.Checked;
        _faults.SignalJitter = _jitter.Checked;
        _faults.ForcePeerBusy = _peerBusy.Checked;
        _faults.ForceCallRejected = _rejected.Checked;
        _faults.ForceUnregistered = _unreg.Checked;
        _faults.SmsReportFail = _smsFail.Checked;
        _faults.ExtraResponseDelayMs = (int)_extraDelay.Value;
        if (_failCode.SelectedIndex <= 0)
        {
            _faults.ForcedFailCode = null;
        }
        else
        {
            var text = _failCode.SelectedItem?.ToString() ?? "";
            _faults.ForcedFailCode = Convert.ToUInt16(text.Substring(2, 4), 16);
        }

        _config.SatelliteDelayEnabled = _delayOn.Checked;
        _config.SatelliteDelayMinMs = (int)_delayMin.Value;
        _config.SatelliteDelayMaxMs = (int)_delayMax.Value;
        _log.Info("已应用故障与时延开关", injected: true);
    }

    private async void OnRunScenarios()
    {
        var runner = new ScenarioRunner();
        var results = await runner.RunAllAsync();
        foreach (var r in results)
        {
            _log.Info($"{(r.Passed ? "PASS" : "FAIL")} {r.Name} {r.Detail}");
        }
    }

    private void Export(bool csv)
    {
        using var dlg = new SaveFileDialog
        {
            Filter = csv ? "CSV|*.csv" : "文本|*.txt",
            FileName = csv ? "frame-log.csv" : "frame-log.txt"
        };
        if (dlg.ShowDialog(this) != DialogResult.OK)
        {
            return;
        }

        if (csv) _log.ExportCsv(dlg.FileName);
        else _log.ExportTxt(dlg.FileName);
    }

    private void OnLog(LogEntry entry)
    {
        if (IsDisposed)
        {
            return;
        }

        void Add()
        {
            _frames.Items.Add(entry.Line());
            _frames.TopIndex = _frames.Items.Count - 1;
        }

        if (InvokeRequired) BeginInvoke(Add);
        else Add();
    }

    private void RefreshState()
    {
        if (_host is null)
        {
            _listenState.Text = "未监听";
            _linkState.Text = "手薄未连接";
            return;
        }

        _listenState.Text = _host.IsListening ? $"监听中 {_config.ListenAddress}:{_config.ListenPort}" : "未监听";
        _linkState.Text = _host.IsClientConnected ? $"手薄已连接 {_host.ClientEndPoint}" : "手薄未连接";
        var snap = _host.Engine.Snapshot();
        _satState.Text = "卫星：" + snap.SatState switch
        {
            ProtocolConstants.SatUnregistered => "未注册",
            ProtocolConstants.SatRegistering => "搜星注册中",
            ProtocolConstants.SatRegistered => "已注册",
            ProtocolConstants.SatLost => "卫星信号丢失",
            _ => snap.SatState.ToString()
        };
        _signalState.Text = snap.SatState == ProtocolConstants.SatRegistered
            ? $"信号原始值：{snap.SignalRaw}"
            : "信号：—";
        _callState.Text = "通话：" + snap.CallState switch
        {
            ProtocolConstants.CallIdle => "空闲",
            ProtocolConstants.CallDialing => "呼叫中",
            ProtocolConstants.CallRingingOut => "对方振铃",
            ProtocolConstants.CallIncoming => "来电 " + snap.PeerNumber,
            ProtocolConstants.CallActive => "通话中 " + snap.PeerNumber,
            ProtocolConstants.CallEnding => "正在挂断",
            _ => snap.CallState.ToString()
        };
        _faultState.Text = snap.FaultCode == 0 ? "故障：无" : $"故障：设备故障 {snap.FaultCode}";
        var stats = _host.ParseStats;
        _faultState.Text += $"    CRC失败 {stats.CrcFailures}  长度非法 {stats.LengthIllegal}";
    }
}
