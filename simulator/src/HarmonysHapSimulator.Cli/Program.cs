using HarmonysHapSimulator.Core;

namespace HarmonysHapSimulator.Cli;

internal static class Program
{
    private static async Task<int> Main(string[] args)
    {
        var listen = "0.0.0.0";
        var port = 19001;
        var configPath = Path.Combine(AppContext.BaseDirectory, "simulator.json");
        var runScenarios = false;
        var headless = false;

        for (var i = 0; i < args.Length; i++)
        {
            switch (args[i])
            {
                case "--listen" when i + 1 < args.Length:
                    listen = args[++i];
                    break;
                case "--port" when i + 1 < args.Length:
                    port = int.Parse(args[++i]);
                    break;
                case "--config" when i + 1 < args.Length:
                    configPath = args[++i];
                    break;
                case "--run-scenarios":
                    runScenarios = true;
                    break;
                case "--headless":
                    headless = true;
                    break;
                case "--help":
                    PrintHelp();
                    return 0;
            }
        }

        if (runScenarios)
        {
            var runner = new ScenarioRunner();
            var results = await runner.RunAllAsync();
            var failed = 0;
            foreach (var r in results)
            {
                Console.WriteLine($"{(r.Passed ? "PASS" : "FAIL")} {r.Name} {r.Detail}");
                if (!r.Passed)
                {
                    failed++;
                }
            }

            Console.WriteLine(failed == 0 ? "全部场景通过" : $"{failed} 个场景失败");
            return failed == 0 ? 0 : 1;
        }

        var cfg = SimulatorConfig.LoadOrDefault(File.Exists(configPath) ? configPath : null);
        cfg.ListenAddress = listen;
        cfg.ListenPort = port;
        var log = new SessionLog();
        log.EntryAdded += e => Console.WriteLine(e.Line());
        var host = new TcpSimulatorHost(cfg, log, new FaultInjection());
        host.Start();
        Console.WriteLine($"模拟器监听 {cfg.ListenAddress}:{cfg.ListenPort}，默认卫星时延 {(cfg.SatelliteDelayEnabled ? "开" : "关")}");
        if (headless)
        {
            Console.WriteLine("无界面模式。按 Ctrl+C 退出。");
        }

        var exit = new TaskCompletionSource();
        Console.CancelKeyPress += (_, e) =>
        {
            e.Cancel = true;
            exit.TrySetResult();
        };
        await exit.Task;
        await host.StopAsync();
        return 0;
    }

    private static void PrintHelp()
    {
        Console.WriteLine("Harmonys HAP 协议模拟器 CLI");
        Console.WriteLine("  --listen ADDR     监听地址，默认 0.0.0.0");
        Console.WriteLine("  --port N          监听端口，默认 19001");
        Console.WriteLine("  --config PATH     配置文件");
        Console.WriteLine("  --headless        无界面运行 TCP 服务");
        Console.WriteLine("  --run-scenarios   运行 8 个内置场景并输出通过/失败");
    }
}
