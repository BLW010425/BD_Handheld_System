# BD_Handheld_System
Personal learning project

协议模拟器源码在 [`simulator/`](simulator/README.md)。该程序是 Windows 上的 C# 窗口应用，按业务与协议基准 V1.0 仿真设备核心板。

OpenHarmony HAP 在 `entry/`。分层说明见 [`docs/A2-02-工程结构与分层说明.md`](docs/A2-02-工程结构与分层说明.md)。当前为阶段 2 骨架：页面可导航，默认经 `SimTransport` 连接 `127.0.0.1:19001`。完整业务与 M3 联调尚未纳入。
