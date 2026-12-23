namespace HarmonysHapSimulator.Protocol;

/// <summary>
/// V1.0 协议常量。取值全部来自 A1-03，不发明命令码或失败码。
/// </summary>
public static class ProtocolConstants
{
    public const byte Magic0 = 0xA5;
    public const byte Magic1 = 0x5A;
    public const byte Version = 0x01;
    public const byte DevAddr = 0x01;

    public const int HeaderLength = 9;
    public const int CrcLength = 2;
    public const int MinFrameLength = 11;
    public const int MaxPayloadLength = 1536;
    public const int MaxFrameLength = 1547;

    public const byte MsgRequest = 0x01;
    public const byte MsgResponse = 0x02;
    public const byte MsgReport = 0x03;
    public const byte MsgHeartbeat = 0x04;

    public const byte RoleHandheld = 0x01;
    public const byte RoleCore = 0x02;

    public const byte CmdDevQueryInfo = 0x01;
    public const byte CmdDevQueryStatus = 0x02;
    public const byte CmdDevSwitchSet = 0x03;
    public const byte CmdDevParamSet = 0x04;
    public const byte CmdCallStart = 0x10;
    public const byte CmdCallAnswer = 0x11;
    public const byte CmdCallHangup = 0x12;
    public const byte CmdCallReject = 0x13;
    public const byte CmdSmsSend = 0x20;

    public const byte EvtIncomingCall = 0x81;
    public const byte EvtCallState = 0x82;
    public const byte EvtSmsReceived = 0x83;
    public const byte EvtSmsReport = 0x84;
    public const byte EvtSatState = 0x85;
    public const byte EvtSignal = 0x86;
    public const byte EvtDevState = 0x87;
    public const byte EvtHeartbeatReserved = 0x88;

    public const ushort FailOk = 0x0000;
    public const ushort FailUnregistered = 0x0001;
    public const ushort FailPeerBusy = 0x0002;
    public const ushort FailBusyLine = 0x0003;
    public const ushort FailLinkTimeout = 0x0004;
    public const ushort FailRejected = 0x0005;
    public const ushort FailChecksum = 0x0006;
    public const ushort FailParamInvalid = 0x0007;
    public const ushort FailDeviceBusy = 0x0008;
    public const ushort FailUnsupported = 0x0009;
    public const ushort FailLinkNotReady = 0x000A;
    public const ushort FailStateNotAllowed = 0x000B;
    public const ushort FailNumberInvalid = 0x000C;
    public const ushort FailFaultReject = 0x000D;
    public const ushort FailDeviceOffline = 0x000E;
    public const ushort FailInternal = 0x000F;
    public const ushort FailVersionMismatch = 0x0010;
    public const ushort FailAddrInvalid = 0x0011;
    public const ushort FailSmsTooLong = 0x0012;

    public const byte ResultOk = 0x00;
    public const byte ResultFail = 0x01;

    public const byte SatUnregistered = 0x00;
    public const byte SatRegistering = 0x01;
    public const byte SatRegistered = 0x02;
    public const byte SatLost = 0x03;

    public const byte CallIdle = 0x00;
    public const byte CallDialing = 0x01;
    public const byte CallRingingOut = 0x02;
    public const byte CallIncoming = 0x03;
    public const byte CallActive = 0x04;
    public const byte CallEnding = 0x05;

    public const byte CallDirNone = 0x00;
    public const byte CallDirOut = 0x01;
    public const byte CallDirIn = 0x02;

    public const byte SmsStageSubmitted = 0x01;
    public const byte SmsStageSent = 0x02;
    public const byte SmsStageFailed = 0x03;

    public const byte ValueTypeU8 = 0x01;
    public const byte ValueTypeU16 = 0x02;
    public const byte ValueTypeU32 = 0x03;
    public const byte ValueTypeI32 = 0x04;
    public const byte ValueTypeBool = 0x05;
    public const byte ValueTypeText = 0x06;

    public const byte SignalUnknown = 0xFF;
    public const int DuplicateWindow = 16;
    public const int SmsCacheMaxDefault = 20;
    public const int SmsMaxBytesDefault = 140;
    public const int NumberMaxLenDefault = 20;

    public static string CommandName(byte cmd) => cmd switch
    {
        CmdDevQueryInfo => "CMD_DEV_QUERY_INFO",
        CmdDevQueryStatus => "CMD_DEV_QUERY_STATUS",
        CmdDevSwitchSet => "CMD_DEV_SWITCH_SET",
        CmdDevParamSet => "CMD_DEV_PARAM_SET",
        CmdCallStart => "CMD_CALL_START",
        CmdCallAnswer => "CMD_CALL_ANSWER",
        CmdCallHangup => "CMD_CALL_HANGUP",
        CmdCallReject => "CMD_CALL_REJECT",
        CmdSmsSend => "CMD_SMS_SEND",
        _ => $"CMD_0x{cmd:X2}"
    };

    public static string EventName(byte evt) => evt switch
    {
        EvtIncomingCall => "EVT_INCOMING_CALL",
        EvtCallState => "EVT_CALL_STATE",
        EvtSmsReceived => "EVT_SMS_RECEIVED",
        EvtSmsReport => "EVT_SMS_REPORT",
        EvtSatState => "EVT_SAT_STATE",
        EvtSignal => "EVT_SIGNAL",
        EvtDevState => "EVT_DEV_STATE",
        EvtHeartbeatReserved => "EVT_HEARTBEAT",
        _ => $"EVT_0x{evt:X2}"
    };

    public static string FailName(ushort code) => code switch
    {
        FailOk => "成功",
        FailUnregistered => "未注册",
        FailPeerBusy => "对方忙",
        FailBusyLine => "忙线",
        FailLinkTimeout => "链路超时",
        FailRejected => "被拒绝",
        FailChecksum => "校验错",
        FailParamInvalid => "参数非法",
        FailDeviceBusy => "设备忙",
        FailUnsupported => "不支持",
        FailLinkNotReady => "链路未就绪",
        FailStateNotAllowed => "状态不允许",
        FailNumberInvalid => "号码非法",
        FailFaultReject => "故障拒绝",
        FailDeviceOffline => "设备离线",
        FailInternal => "内部失败",
        FailVersionMismatch => "版本不兼容",
        FailAddrInvalid => "地址非法",
        FailSmsTooLong => "短报文超长",
        _ => $"未知失败码 0x{code:X4}"
    };

    public static bool IsKnownCommand(byte cmd) => cmd is
        CmdDevQueryInfo or CmdDevQueryStatus or CmdDevSwitchSet or CmdDevParamSet
        or CmdCallStart or CmdCallAnswer or CmdCallHangup or CmdCallReject or CmdSmsSend;

    public static bool IsQueryCommand(byte cmd) =>
        cmd is CmdDevQueryInfo or CmdDevQueryStatus;
}
