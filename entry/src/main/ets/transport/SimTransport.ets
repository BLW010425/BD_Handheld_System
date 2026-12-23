import { socket } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { AppConfig } from '../config/AppConfig';
import { ByteUtils } from '../common/ByteUtils';
import { Logger } from '../common/Logger';
import { FrameListener, ITransport, StateListener } from './ITransport';

/**
 * 当前默认传输：TCP 客户端，连接协议模拟器。
 * 默认地址 127.0.0.1:19001，主机与端口来自 AppConfig，不写进协议帧。
 */
export class SimTransport implements ITransport {
  private tcp: socket.TCPSocket | null = null;
  private connected: boolean = false;
  private frameCb: FrameListener | null = null;
  private stateCb: StateListener | null = null;

  async connect(): Promise<void> {
    if (this.connected) {
      return;
    }
    await this.disconnect();
    const cfg: AppConfig = AppConfig.current;
    const tcp: socket.TCPSocket = socket.constructTCPSocketInstance();
    this.tcp = tcp;
    tcp.on('message', (info: socket.SocketMessageInfo) => {
      const chunk: Uint8Array = new Uint8Array(info.message);
      if (this.frameCb !== null) {
        this.frameCb(chunk);
      }
    });
    tcp.on('close', () => {
      this.markDisconnected();
    });
    tcp.on('error', (err: BusinessError) => {
      Logger.warn('SimTransport', `socket error: ${err.message}`);
      this.markDisconnected();
    });
    const netAddr: socket.NetAddress = {
      address: cfg.simulatorHost,
      port: cfg.simulatorPort
    };
    const connectOpts: socket.TCPConnectOptions = {
      address: netAddr,
      timeout: cfg.connectAttemptTimeoutMs
    };
    await tcp.connect(connectOpts);
    this.connected = true;
    Logger.info('SimTransport', `connected ${cfg.simulatorHost}:${cfg.simulatorPort}`);
    this.emitState();
  }

  async disconnect(): Promise<void> {
    const tcp: socket.TCPSocket | null = this.tcp;
    this.tcp = null;
    const wasConnected: boolean = this.connected;
    this.connected = false;
    if (tcp !== null) {
      try {
        tcp.off('message');
        tcp.off('close');
        tcp.off('error');
        await tcp.close();
      } catch (err) {
        Logger.warn('SimTransport', 'close ignored');
      }
    }
    if (wasConnected) {
      this.emitState();
    }
  }

  async send(data: Uint8Array): Promise<void> {
    if (!this.connected || this.tcp === null) {
      throw new Error('SimTransport 未连接');
    }
    const sendOpts: socket.TCPSendOptions = {
      data: ByteUtils.toArrayBuffer(data)
    };
    await this.tcp.send(sendOpts);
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

  private markDisconnected(): void {
    if (!this.connected && this.tcp === null) {
      return;
    }
    this.connected = false;
    this.emitState();
  }

  private emitState(): void {
    if (this.stateCb !== null) {
      this.stateCb(this.connected);
    }
  }
}
