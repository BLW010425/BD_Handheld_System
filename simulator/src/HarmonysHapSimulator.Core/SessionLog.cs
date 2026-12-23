using System.Globalization;
using System.Text;
using HarmonysHapSimulator.Protocol;

namespace HarmonysHapSimulator.Core;

public sealed class LogEntry
{
    public DateTimeOffset Timestamp { get; init; }
    public string Direction { get; init; } = "";
    public string Kind { get; init; } = "";
    public byte MsgType { get; init; }
    public byte Code { get; init; }
    public ushort Seq { get; init; }
    public string Result { get; init; } = "";
    public string Detail { get; init; } = "";
    public bool Injected { get; init; }

    public string Line()
    {
        var ts = Timestamp.ToLocalTime().ToString("HH:mm:ss.fff", CultureInfo.InvariantCulture);
        var inj = Injected ? " [注入]" : "";
        return $"{ts} {Direction,-3} {Kind} type=0x{MsgType:X2} code=0x{Code:X2} seq={Seq} {Result}{inj} {Detail}".TrimEnd();
    }
}

public sealed class SessionLog
{
    private readonly object _gate = new();
    private readonly List<LogEntry> _entries = [];
    public event Action<LogEntry>? EntryAdded;
    public int MaxEntries { get; set; } = 5000;

    public IReadOnlyList<LogEntry> Snapshot()
    {
        lock (_gate)
        {
            return _entries.ToList();
        }
    }

    public void Add(LogEntry entry)
    {
        lock (_gate)
        {
            _entries.Add(entry);
            if (_entries.Count > MaxEntries)
            {
                _entries.RemoveRange(0, _entries.Count - MaxEntries);
            }
        }

        EntryAdded?.Invoke(entry);
    }

    public void Info(string detail, bool injected = false)
    {
        Add(new LogEntry
        {
            Timestamp = DateTimeOffset.Now,
            Direction = "SIM",
            Kind = "info",
            Result = "",
            Detail = detail,
            Injected = injected
        });
    }

    public void Frame(string direction, ProtocolFrame frame, string result, bool injected = false)
    {
        Add(new LogEntry
        {
            Timestamp = DateTimeOffset.Now,
            Direction = direction,
            Kind = "frame",
            MsgType = frame.MsgType,
            Code = frame.CommandOrEvent,
            Seq = frame.Seq,
            Result = result,
            Detail = frame.Summary(),
            Injected = injected
        });
    }

    public void Clear()
    {
        lock (_gate)
        {
            _entries.Clear();
        }
    }

    public void ExportTxt(string path)
    {
        var sb = new StringBuilder();
        foreach (var e in Snapshot())
        {
            sb.AppendLine(e.Line());
        }

        File.WriteAllText(path, sb.ToString(), Encoding.UTF8);
    }

    public void ExportCsv(string path)
    {
        var sb = new StringBuilder();
        sb.AppendLine("timestamp,direction,kind,msg_type,code,seq,result,injected,detail");
        foreach (var e in Snapshot())
        {
            sb.Append(e.Timestamp.ToString("o")).Append(',')
                .Append(e.Direction).Append(',')
                .Append(e.Kind).Append(',')
                .Append(e.MsgType).Append(',')
                .Append(e.Code).Append(',')
                .Append(e.Seq).Append(',')
                .Append(Escape(e.Result)).Append(',')
                .Append(e.Injected ? "1" : "0").Append(',')
                .Append(Escape(e.Detail)).AppendLine();
        }

        File.WriteAllText(path, sb.ToString(), Encoding.UTF8);
    }

    private static string Escape(string s) => "\"" + s.Replace("\"", "\"\"") + "\"";
}
