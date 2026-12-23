# Harmonys HAP 协议模拟器

本目录是「设备核心板 + 天通模块」的协议参考实现桩，对应业务与协议基准 **V1.0**（A1-01～A1-06）。模拟器监听 TCP，手薄 HAP 发起连接。帧格式、命令码、事件码、失败码均按 A1-03，不发明协议字段。

本期不模拟 USB/CDC、AT 指令、PCM 音频，也不对接真实短信网关或真实呼叫。

## 工程默认连接

| 项 | 默认值 | 说明 |
|---|---|---|
| 监听地址 | `0.0.0.0` | 可在窗口、配置文件或命令行修改 |
| 监听端口 | `19001` | Q-15 仍开放。此数字是工程约定，不进入协议字段 |
| HAP 连接目标 | 开发机 IP + `19001` | 本机联调可用 `127.0.0.1:19001` |
| 卫星链路时延 | 默认开启，`100～1500 ms` | 落在 A1-01 已公布超时余量内 |
| 协议版本 | `0x01` | 对应文档 V1.0 |
| 设备地址 | `0x01` | |

HAP 侧 `simulator_host` / `simulator_port` 应对准上述地址与端口。

## Windows 构建与运行

需要 [.NET 8 SDK](https://dotnet.microsoft.com/download/dotnet/8.0)。窗口程序使用 WinForms，仅在 Windows 上运行。

```bat
cd simulator
dotnet restore HarmonysHapSimulator.sln
dotnet build src\HarmonysHapSimulator.App\HarmonysHapSimulator.App.csproj -c Release
dotnet run --project src\HarmonysHapSimulator.App\HarmonysHapSimulator.App.csproj
```

也可用 Visual Studio 2022 打开 `HarmonysHapSimulator.sln`，将 `HarmonysHapSimulator.App` 设为启动项目后 F5。

启动后：

1. 确认地址、端口，点「开始监听」。
2. 让 HAP 连接到该地址。
3. 窗口显示连接、卫星、信号、通话状态，并滚动帧日志。
4. 用右侧以外的按钮注入来电、短报文到达、掉线、故障。

配置文件：`src/HarmonysHapSimulator.App/simulator.json`。构建后会复制到输出目录。

## 命令行（无界面 / 场景自测）

Linux 或 Windows 均可编译并运行 CLI。窗口程序在 Linux 上不能启动。

```bash
cd simulator
dotnet run --project src/HarmonysHapSimulator.Cli -- --headless --listen 0.0.0.0 --port 19001
dotnet run --project src/HarmonysHapSimulator.Cli -- --run-scenarios
dotnet test tests/HarmonysHapSimulator.Tests/HarmonysHapSimulator.Tests.csproj
```

`--run-scenarios` 会依次执行 8 个内置场景：呼出成功、呼出失败、来电接听、来电拒接、短报文成功、短报文失败、断线重连、慢链路。自测时关闭默认长时延并缩短注册/通话阶段，但仍走同一套 V1.0 编解码与命令路径。

## 已实现

- TCP 服务端：模拟器监听，HAP 连接；一对一，第二个连接会被拒绝。
- 帧编解码：`0xA5 0x5A` 同步、粘包/半包、长度上限 1536、CRC-16/CCITT-FALSE、失步后从下一字节重扫。
- 序列号、最近 16 条重复请求重放原应答、相同 seq 不同命令返回 `0x0006`。
- 全部 V1.0 命令：查询信息/状态、开关、参数、呼出、接听、挂断、拒接、发送短报文。
- 全部 V1.0 上报：来电、通话状态、短报文到达、短报文回执、卫星状态、信号、设备状态。心跳走消息类型 `0x04`。
- 默认卫星时延；断线期间短报文最多缓存 20 条，同步完成后按原 `sms_id` 补发。
- 窗口：连接与业务状态、帧日志、TXT/CSV 导出、角色文档中的主要故障注入。

## 故障注入（窗口）

| 注入 | 操作 |
|---|---|
| 应答超时 | 勾选「应答永不回」后点应用 |
| 延迟应答 | 填写额外应答延迟 |
| 失败码 | 下拉选择失败码，或勾选对方忙/被拒绝/未注册/短报文回执失败 |
| 帧错误 | CRC 错、长度错、帧头损坏、半包截断（作用于下一帧发出） |
| 重复 / 乱序 | 下一应答发两次、下一应答序列号错配 |
| 链路 | 断开手薄、闪断 2 秒、停止心跳 |
| 卫星 | 注册超时、注册后立即掉线、信号抖动、界面直接改卫星态 |
| 时序 | 通话中仍可注入新来电；断开后注入短报文到达，重连同步后补发 |
| 慢链路 | 「卫星链路时延」默认开启 |

注入项会写进帧日志，并带 `[注入]` 标记。

## 未模拟

- USB CDC 硬件层、真实核心板固件、天通 AT、音频。
- 真实功能开关业务名（Q-09）。模拟器提供通用开关 `0x0001`/`0x0002` 与若干通用参数。
- 产品型号字符串（Q-12）使用占位 `SIM-CORE`。

## 目录

- `src/HarmonysHapSimulator.Protocol`：帧与负载
- `src/HarmonysHapSimulator.Core`：TCP、业务状态机、故障、场景自测
- `src/HarmonysHapSimulator.App`：Windows 窗口
- `src/HarmonysHapSimulator.Cli`：无界面服务与场景命令行
- `tests/`：编解码与 8 场景自测
- `scenarios/`：8 个场景说明
