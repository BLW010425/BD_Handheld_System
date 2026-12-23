import { AppConfig } from '../config/AppConfig';
import { Logger } from '../common/Logger';
import { RequestResult } from '../model/ProtocolFrame';
import { ProtocolConstants } from '../protocol/ProtocolConstants';
import { ProtocolEngine } from '../protocol/ProtocolEngine';
import { ITransport } from '../transport/ITransport';

class QueueItem {
  cmd: number = 0;
  body: Uint8Array = new Uint8Array(0);
  seq: number = 0;
  timeoutMs: number = 0;
  retriesLeft: number = 0;
  encoded: Uint8Array = new Uint8Array(0);
  timerId: number = -1;
  resolve: ((result: RequestResult) => void) | null = null;
}

/**
 * 请求队列骨架：串行发送、超时后用原序列号立即重试、失败码透传。
 * A1-03 允许查询类最多 2 条在途；阶段 2 先全部串行，后续再按命令类别放开。
 */
export class RequestQueue {
  private readonly transport: ITransport;
  private readonly engine: ProtocolEngine;
  private waiting: QueueItem[] = [];
  private current: QueueItem | null = null;

  constructor(transport: ITransport, engine: ProtocolEngine) {
    this.transport = transport;
    this.engine = engine;
    this.engine.onResponse((result: RequestResult) => {
      this.onMatchedResponse(result);
    });
  }

  enqueue(cmd: number, body: Uint8Array): Promise<RequestResult> {
    return new Promise<RequestResult>((resolve: (result: RequestResult) => void) => {
      if (!this.transport.isConnected()) {
        resolve(RequestQueue.localFail(cmd, 0, ProtocolConstants.FAIL_DEVICE_OFFLINE));
        return;
      }
      const item = new QueueItem();
      item.cmd = cmd;
      item.body = body;
      item.seq = this.engine.allocRequestSeq();
      item.timeoutMs = AppConfig.current.timeoutMsForCmd(cmd);
      item.retriesLeft = AppConfig.current.retryForCmd(cmd);
      item.encoded = this.engine.encodeRequest(item.seq, cmd, body);
      item.resolve = resolve;
      this.waiting.push(item);
      this.pump();
    });
  }

  abortAllOffline(): void {
    if (this.current !== null) {
      this.finishCurrent(RequestQueue.localFail(this.current.cmd, this.current.seq, ProtocolConstants.FAIL_DEVICE_OFFLINE));
    }
    while (this.waiting.length > 0) {
      const item = this.waiting.shift();
      if (item !== undefined && item.resolve !== null) {
        item.resolve(RequestQueue.localFail(item.cmd, item.seq, ProtocolConstants.FAIL_DEVICE_OFFLINE));
      }
    }
  }

  private pump(): void {
    if (this.current !== null) {
      return;
    }
    if (this.waiting.length === 0) {
      return;
    }
    const next = this.waiting.shift();
    if (next === undefined) {
      return;
    }
    this.current = next;
    this.sendCurrent();
  }

  private sendCurrent(): void {
    const item = this.current;
    if (item === null) {
      return;
    }
    if (!this.transport.isConnected()) {
      this.finishCurrent(RequestQueue.localFail(item.cmd, item.seq, ProtocolConstants.FAIL_DEVICE_OFFLINE));
      return;
    }
    this.engine.markInFlight(item.seq);
    this.transport.send(item.encoded).then(() => {
      Logger.info('RequestQueue', `sent cmd=0x${item.cmd.toString(16)} seq=${item.seq}`);
    }).catch((err: Error) => {
      Logger.warn('RequestQueue', `send failed: ${err.message}`);
    });
    item.timerId = setTimeout(() => {
      this.onTimeout();
    }, item.timeoutMs);
  }

  private onTimeout(): void {
    const item = this.current;
    if (item === null) {
      return;
    }
    if (item.retriesLeft > 0) {
      item.retriesLeft -= 1;
      Logger.warn('RequestQueue', `超时重试 cmd=0x${item.cmd.toString(16)} seq=${item.seq} left=${item.retriesLeft}`);
      this.sendCurrent();
      return;
    }
    this.engine.clearInFlight(item.seq);
    this.finishCurrent(RequestQueue.localFail(item.cmd, item.seq, ProtocolConstants.FAIL_LINK_TIMEOUT));
  }

  private onMatchedResponse(result: RequestResult): void {
    const item = this.current;
    if (item === null || item.seq !== result.seq) {
      return;
    }
    this.finishCurrent(result);
  }

  private finishCurrent(result: RequestResult): void {
    const item = this.current;
    this.current = null;
    if (item !== null) {
      if (item.timerId >= 0) {
        clearTimeout(item.timerId);
      }
      if (item.resolve !== null) {
        item.resolve(result);
      }
    }
    this.pump();
  }

  private static localFail(cmd: number, seq: number, failCode: number): RequestResult {
    const result = new RequestResult();
    result.ok = false;
    result.failCode = failCode;
    result.cmd = cmd;
    result.seq = seq;
    return result;
  }
}
