import { AppConfig } from '../config/AppConfig';
import { Logger } from '../common/Logger';
import { FrameListener, ITransport, StateListener } from './ITransport';

/**
 * USB CDC-ACM 传输骨架。本期不联调真实驱动。
 *
 * 所需系统 API（硬件到位后在本类内调用，业务层不改）：
 * - `@kit.BasicServicesKit` / `@ohos.usbManager`
 *   - usbManager.getDevices()：按 AppConfig.usbVid / usbPid 过滤（Q-03 未确认）
 *   - usbManager.hasRight(deviceName) / usbManager.requestRight(deviceName)
 *   - usbManager.connectDevice(device)：得到 USBDevicePipe
 *   - usbManager.claimInterface(pipe, iface, force)
 *   - usbManager.bulkTransfer(pipe, endpoint, buffer, timeout)：CDC 数据接口 IN/OUT
 *   - usbManager.releaseInterface / usbManager.closePipe
 * - 权限：ohos.permission.ACCESS_DDK_USB 或产品配置给出的 USB 权限（见后续 A2-04 / A2-05，本阶段不写那两份文档）
 *
 * CDC 仍是字节流。读到的分片经 onFrame 交给 protocol 拆帧。
 */
export class UsbCdcTransport implements ITransport {
  private connected: boolean = false;
  private frameCb: FrameListener | null = null;
  private stateCb: StateListener | null = null;

  async connect(): Promise<void> {
    const cfg: AppConfig = AppConfig.current;
    Logger.warn('UsbCdcTransport',
      `骨架未接入 USB。待调用 usbManager.getDevices，匹配 vid=${cfg.usbVid} pid=${cfg.usbPid} cdcPort=${cfg.cdcPort}`);
    // 系统 API 落点：
    // const devices = usbManager.getDevices();
    // await usbManager.requestRight(target.name);
    // const pipe = usbManager.connectDevice(target);
    // usbManager.claimInterface(pipe, dataInterface, true);
    // 启动 IN 端点循环读取，读到的字节 this.frameCb(chunk)
    this.connected = false;
    this.emitState();
    throw new Error('UsbCdcTransport 尚未实现真实 USB CDC，请使用模拟器通道');
  }

  async disconnect(): Promise<void> {
    // 系统 API 落点：releaseInterface、closePipe
    this.connected = false;
    this.emitState();
  }

  async send(data: Uint8Array): Promise<void> {
    if (data.length === 0) {
      return;
    }
    // 系统 API 落点：usbManager.bulkTransfer(pipe, outEndpoint, buffer, timeout)
    throw new Error('UsbCdcTransport 尚未实现真实 USB CDC 发送');
  }

  onFrame(cb: FrameListener): void {
    this.frameCb = cb;
  }

  onStateChange(cb: StateListener): void {
    this.stateCb = cb;
  }

  isConnected(): boolean {
    return this.connected;
  }

  private emitState(): void {
    if (this.stateCb !== null) {
      this.stateCb(this.connected);
    }
  }
}
