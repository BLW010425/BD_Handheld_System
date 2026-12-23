import { AppConfig } from '../config/AppConfig';
import { Logger } from '../common/Logger';
import { DevicePhase } from '../model/Enums';
import { ProtocolFrame, RequestResult } from '../model/ProtocolFrame';
import { FrameParser } from '../protocol/FrameParser';
import { ProtocolEngine } from '../protocol/ProtocolEngine';
import { ITransport } from '../transport/ITransport';
import { TransportFactory } from '../transport/TransportFactory';
import { RequestQueue } from './RequestQueue';
import { StateCenter } from './StateCenter';

/**
 * 链路会话：唯一持有 TransportFactory 取出的传输实例。
 * 页面禁止走到本类去操作 USB；页面只通过业务服务或 StateCenter。
 * 阶段 2 建立拆帧与心跳骨架，不做 M3 的同步验收。
 */
export class LinkSession {
  private static sharedInstance: LinkSession | null = null;

  private transport: ITransport;
  private readonly parser: FrameParser = new FrameParser();
  private readonly engine: ProtocolEngine = new ProtocolEngine();
  private queue: RequestQueue;
  private heartbeatTimer: number = -1;
  private missTimer: number = -1;
  private startedAt: number = 0;
  private lastPeerFrameAt: number = 0;
  private started: boolean = false;

  private constructor() {
    this.transport = TransportFactory.getTransport();
    this.queue = new RequestQueue(this.transport, this.engine);
    this.bindTransport();
    this.engine.onReport((frame: ProtocolFrame) => {
      this.lastPeerFrameAt = Date.now();
      Logger.info('LinkSession', `report payload0=0x${(frame.payload[0] & 0xFF).toString(16)}`);
    });
    this.engine.onHeartbeat((_frame: ProtocolFrame) => {
      this.lastPeerFrameAt = Date.now();
    });
    this.engine.onResponse((_result: RequestResult) => {
      this.lastPeerFrameAt = Date.now();
    });
  }

  static shared(): LinkSession {
    if (LinkSession.sharedInstance === null) {
      LinkSession.sharedInstance = new LinkSession();
    }
    return LinkSession.sharedInstance;
  }

  getQueue(): RequestQueue {
    return this.queue;
  }

  getEngine(): ProtocolEngine {
    return this.engine;
  }

  isLinkUp(): boolean {
    return this.transport.isConnected();
  }

  async start(): Promise<void> {
    if (this.started) {
      return;
    }
    this.started = true;
    this.startedAt = Date.now();
    StateCenter.setDevicePhase(DevicePhase.CONNECTING);
    try {
      await this.transport.connect();
      this.lastPeerFrameAt = Date.now();
      this.startHeartbeat();
      // 阶段 2 不把「已连上 TCP」标成 DEV_ONLINE。完整同步见 A1-02，留给 M3。
      StateCenter.setDevicePhase(DevicePhase.CONNECTING);
      StateCenter.setHint('传输已连接，状态同步尚未纳入本阶段');
    } catch (err) {
      Logger.warn('LinkSession', `connect failed: ${JSON.stringify(err)}`);
      StateCenter.setDevicePhase(DevicePhase.DISCONNECTED);
      StateCenter.setHint('设备未连接');
      this.scheduleReconnect();
    }
  }

  async stop(): Promise<void> {
    this.started = false;
    this.stopHeartbeat();
    this.queue.abortAllOffline();
    await this.transport.disconnect();
    this.parser.reset();
    this.engine.resetSession();
    StateCenter.setDevicePhase(DevicePhase.DISCONNECTED);
  }

  async reconnectWithConfig(): Promise<void> {
    await this.stop();
    TransportFactory.reset();
    this.transport = TransportFactory.getTransport();
    this.queue = new RequestQueue(this.transport, this.engine);
    this.bindTransport();
    this.started = false;
    await this.start();
  }

  private bindTransport(): void {
    this.transport.onFrame((chunk: Uint8Array) => {
      const frames = this.parser.push(chunk);
      for (let i = 0; i < frames.length; i++) {
        this.lastPeerFrameAt = Date.now();
        this.engine.handleFrame(frames[i]);
      }
    });
    this.transport.onStateChange((connected: boolean) => {
      if (!connected) {
        this.queue.abortAllOffline();
        this.stopHeartbeat();
        StateCenter.setDevicePhase(DevicePhase.DISCONNECTED);
        StateCenter.setHint('设备未连接');
        if (this.started) {
          this.scheduleReconnect();
        }
      }
    });
  }

  private startHeartbeat(): void {
    this.stopHeartbeat();
    const interval: number = AppConfig.current.heartbeatIntervalMs;
    this.heartbeatTimer = setInterval(() => {
      this.sendHeartbeat();
    }, interval);
    this.missTimer = setInterval(() => {
      this.checkMiss();
    }, interval);
  }

  private stopHeartbeat(): void {
    if (this.heartbeatTimer >= 0) {
      clearInterval(this.heartbeatTimer);
      this.heartbeatTimer = -1;
    }
    if (this.missTimer >= 0) {
      clearInterval(this.missTimer);
      this.missTimer = -1;
    }
  }

  private sendHeartbeat(): void {
    if (!this.transport.isConnected()) {
      return;
    }
    const uptime: number = Date.now() - this.startedAt;
    const bytes = this.engine.encodeHeartbeat(uptime);
    this.transport.send(bytes).catch((err: Error) => {
      Logger.warn('LinkSession', `heartbeat send failed: ${err.message}`);
    });
  }

  private checkMiss(): void {
    if (!this.transport.isConnected()) {
      return;
    }
    const limit: number = AppConfig.current.heartbeatMissLimit * AppConfig.current.heartbeatIntervalMs;
    if (Date.now() - this.lastPeerFrameAt >= limit) {
      Logger.warn('LinkSession', '心跳连续丢失，判定离线');
      this.transport.disconnect().catch((_err: Error) => {
      });
    }
  }

  private scheduleReconnect(): void {
    const delay: number = AppConfig.current.reconnectIntervalMs;
    setTimeout(() => {
      if (!this.started) {
        return;
      }
      if (this.transport.isConnected()) {
        return;
      }
      this.started = false;
      this.start().catch((_err: Error) => {
      });
    }, delay);
  }
}
