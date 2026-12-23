using System.Text.Json;
using System.Text.Json.Serialization;

namespace HarmonysHapSimulator.Core;

public sealed class SimulatorConfig
{
    /// <summary>工程约定，Q-15 未定稿。默认监听本机全部网卡。</summary>
    public string ListenAddress { get; set; } = "0.0.0.0";

    /// <summary>工程约定默认端口，不进入协议字段。</summary>
    public int ListenPort { get; set; } = 19001;

    public string Model { get; set; } = "SIM-CORE";
    public string FirmwareVersion { get; set; } = "sim-1.0.0";

    public bool SatelliteDelayEnabled { get; set; } = true;
    public int SatelliteDelayMinMs { get; set; } = 100;
    public int SatelliteDelayMaxMs { get; set; } = 1500;

    public bool AutoRegisterOnConnect { get; set; } = true;
    public int RegisterDurationMs { get; set; } = 3000;
    public int SatRegisterTimeoutMs { get; set; } = 120000;
    public int SignalReportPeriodMs { get; set; } = 5000;
    public byte DefaultSignalRaw { get; set; } = 20;

    public int HeartbeatIntervalMs { get; set; } = 800;
    public int HeartbeatMissLimit { get; set; } = 3;

    public int DialingToRingMs { get; set; } = 1500;
    public int RingToActiveMs { get; set; } = 2500;
    public int IncomingTimeoutMs { get; set; } = 45000;
    public int CallEndingMs { get; set; } = 400;
    public int SmsReportDelayMs { get; set; } = 2000;
    public int SmsMaxBytes { get; set; } = 140;
    public int SmsCacheMax { get; set; } = 20;

    public List<SwitchConfig> Switches { get; set; } =
    [
        new() { Id = 0x0001, Initial = 0 },
        new() { Id = 0x0002, Initial = 1 }
    ];

    public List<ParamConfig> Params { get; set; } =
    [
        new() { Id = 0x0001, ValueType = 0x01, Writable = true, InitialHex = "0A" },
        new() { Id = 0x0002, ValueType = 0x05, Writable = true, InitialHex = "00" },
        new() { Id = 0x0003, ValueType = 0x02, Writable = false, InitialHex = "6400" },
        new() { Id = 0x0004, ValueType = 0x06, Writable = true, InitialText = "lab" }
    ];

    public static SimulatorConfig LoadOrDefault(string? path)
    {
        if (string.IsNullOrWhiteSpace(path) || !File.Exists(path))
        {
            return new SimulatorConfig();
        }

        var json = File.ReadAllText(path);
        return JsonSerializer.Deserialize<SimulatorConfig>(json, JsonOptions()) ?? new SimulatorConfig();
    }

    public void Save(string path)
    {
        File.WriteAllText(path, JsonSerializer.Serialize(this, JsonOptions()));
    }

    public static JsonSerializerOptions JsonOptions() => new()
    {
        WriteIndented = true,
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull
    };

    /// <summary>场景自测用：关闭卫星时延并缩短注册与通话阶段，仍走同一套协议路径。</summary>
    public SimulatorConfig ForFastSelfTest()
    {
        SatelliteDelayEnabled = false;
        AutoRegisterOnConnect = true;
        RegisterDurationMs = 200;
        DialingToRingMs = 150;
        RingToActiveMs = 150;
        SmsReportDelayMs = 150;
        CallEndingMs = 80;
        IncomingTimeoutMs = 3000;
        HeartbeatIntervalMs = 200;
        return this;
    }
}

public sealed class SwitchConfig
{
    public ushort Id { get; set; }
    public byte Initial { get; set; }
}

public sealed class ParamConfig
{
    public ushort Id { get; set; }
    public byte ValueType { get; set; }
    public bool Writable { get; set; }
    public string? InitialHex { get; set; }
    public string? InitialText { get; set; }
}
