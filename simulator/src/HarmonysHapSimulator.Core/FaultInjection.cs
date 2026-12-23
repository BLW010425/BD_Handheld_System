namespace HarmonysHapSimulator.Core;

/// <summary>
/// 角色文档第 4.3 节的故障注入开关。全部默认关闭（卫星链路时延由配置默认开启）。
/// </summary>
public sealed class FaultInjection
{
    public bool DropResponses { get; set; }
    public int ExtraResponseDelayMs { get; set; }
    public ushort? ForcedFailCode { get; set; }
    public byte? ForcedFailCommand { get; set; }

    public bool CorruptNextCrc { get; set; }
    public bool CorruptNextLength { get; set; }
    public bool CorruptNextHeader { get; set; }
    public bool TruncateNextHalf { get; set; }

    public bool DuplicateNextResponse { get; set; }
    public bool MismatchNextResponseSeq { get; set; }

    public bool StopHeartbeat { get; set; }

    public bool RegisterTimeout { get; set; }
    public bool DropAfterRegister { get; set; }
    public bool SignalJitter { get; set; }

    public bool ForcePeerBusy { get; set; }
    public bool ForceCallRejected { get; set; }
    public bool ForceUnregistered { get; set; }
    public bool SmsReportFail { get; set; }

    public void ClearTransient()
    {
        CorruptNextCrc = false;
        CorruptNextLength = false;
        CorruptNextHeader = false;
        TruncateNextHalf = false;
        DuplicateNextResponse = false;
        MismatchNextResponseSeq = false;
    }

    public IReadOnlyList<string> ActiveLabels()
    {
        var list = new List<string>();
        if (DropResponses) list.Add("应答丢弃");
        if (ExtraResponseDelayMs > 0) list.Add($"应答延迟 {ExtraResponseDelayMs} ms");
        if (ForcedFailCode is { } c) list.Add($"强制失败 0x{c:X4}");
        if (CorruptNextCrc) list.Add("下一帧 CRC 错");
        if (CorruptNextLength) list.Add("下一帧长度错");
        if (CorruptNextHeader) list.Add("下一帧帧头损坏");
        if (TruncateNextHalf) list.Add("下一帧半包截断");
        if (DuplicateNextResponse) list.Add("下一应答重复发送");
        if (MismatchNextResponseSeq) list.Add("下一应答序列号错配");
        if (StopHeartbeat) list.Add("停止心跳");
        if (RegisterTimeout) list.Add("注册超时");
        if (DropAfterRegister) list.Add("注册后立即掉线");
        if (SignalJitter) list.Add("信号抖动");
        if (ForcePeerBusy) list.Add("呼出对方忙");
        if (ForceCallRejected) list.Add("呼出被拒绝");
        if (ForceUnregistered) list.Add("强制未注册");
        if (SmsReportFail) list.Add("短报文回执失败");
        return list;
    }
}
