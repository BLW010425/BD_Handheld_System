import { Logger } from '../common/Logger';
import { ProtocolFrame, RequestResult } from '../model/ProtocolFrame';
import { DuplicateWindow } from './DuplicateWindow';
import { FrameCodec, ParsedResponse } from './FrameCodec';
import { frameSummary } from './FrameParser';
import { ProtocolConstants } from './ProtocolConstants';
import { SeqAllocator } from './SeqAllocator';

export type ResponseListener = (result: RequestResult) => void;
export type ReportListener = (frame: ProtocolFrame) => void;
export type HeartbeatListener = (frame: ProtocolFrame) => void;

/**
 * 协议引擎：序列号、应答匹配、重复帧。
 * 请求 seq 与心跳 seq 分空间，见 A1-03 第 2.3 节。
 */
export class ProtocolEngine {
  private readonly requestSeq: SeqAllocator = new SeqAllocator();
  private readonly heartbeatSeq: SeqAllocator = new SeqAllocator();
  private readonly completedResponses: DuplicateWindow = new DuplicateWindow();
  private readonly seenReports: DuplicateWindow = new DuplicateWindow();
  private inFlight: number[] = [];
  private responseCbs: ResponseListener[] = [];
  private reportCbs: ReportListener[] = [];
  private heartbeatCbs: HeartbeatListener[] = [];

  onResponse(cb: ResponseListener): void {
    this.responseCbs.push(cb);
  }

  onReport(cb: ReportListener): void {
    this.reportCbs.push(cb);
  }

  onHeartbeat(cb: HeartbeatListener): void {
    this.heartbeatCbs.push(cb);
  }

  resetSession(): void {
    this.inFlight = [];
    this.completedResponses.clear();
    this.seenReports.clear();
  }

  allocRequestSeq(): number {
    return this.requestSeq.next();
  }

  markInFlight(seq: number): void {
    if (!this.isInFlight(seq)) {
      this.inFlight.push(seq);
    }
  }

  clearInFlight(seq: number): void {
    const next: number[] = [];
    for (let i = 0; i < this.inFlight.length; i++) {
      if (this.inFlight[i] !== seq) {
        next.push(this.inFlight[i]);
      }
    }
    this.inFlight = next;
  }

  encodeRequest(seq: number, cmd: number, body: Uint8Array): Uint8Array {
    return FrameCodec.encode(FrameCodec.request(seq, cmd, body));
  }

  encodeHeartbeat(uptimeMs: number): Uint8Array {
    const seq: number = this.heartbeatSeq.next();
    return FrameCodec.encode(FrameCodec.heartbeat(seq, uptimeMs));
  }

  handleFrame(frame: ProtocolFrame): void {
    if (frame.version !== ProtocolConstants.VERSION) {
      Logger.warn('ProtocolEngine', `版本不兼容 version=${frame.version}`);
    }
    if (frame.devAddr !== ProtocolConstants.DEV_ADDR) {
      Logger.warn('ProtocolEngine', `地址非法 addr=${frame.devAddr}，丢弃`);
      return;
    }
    if (frame.seq === 0) {
      Logger.warn('ProtocolEngine', 'seq 0x0000 非法，丢弃');
      return;
    }
    if (frame.msgType === ProtocolConstants.MSG_RESPONSE) {
      this.handleResponse(frame);
      return;
    }
    if (frame.msgType === ProtocolConstants.MSG_REPORT) {
      this.handleReport(frame);
      return;
    }
    if (frame.msgType === ProtocolConstants.MSG_HEARTBEAT) {
      for (let i = 0; i < this.heartbeatCbs.length; i++) {
        this.heartbeatCbs[i](frame);
      }
      return;
    }
    Logger.warn('ProtocolEngine', `未知消息类型 0x${frame.msgType.toString(16)}`);
  }

  private handleResponse(frame: ProtocolFrame): void {
    const parsed: ParsedResponse | null = FrameCodec.parseResponse(frame);
    if (parsed === null) {
      Logger.warn('ProtocolEngine', '应答负载过短');
      return;
    }
    if (this.completedResponses.contains(frame.seq)) {
      Logger.info('ProtocolEngine', `重复应答 seq=${frame.seq}，丢弃`);
      return;
    }
    if (!this.isInFlight(frame.seq)) {
      Logger.warn('ProtocolEngine', `应答 seq=${frame.seq} 对不上在途请求，丢弃`);
      return;
    }
    this.clearInFlight(frame.seq);
    this.completedResponses.remember(frame.seq);
    const result = new RequestResult();
    result.ok = parsed.ok;
    result.failCode = parsed.ok ? ProtocolConstants.FAIL_OK : parsed.failCode;
    result.cmd = parsed.cmd;
    result.seq = frame.seq;
    result.body = parsed.body;
    Logger.info('ProtocolEngine', `应答 ${frameSummary(frame)} fail=0x${result.failCode.toString(16)}`);
    for (let i = 0; i < this.responseCbs.length; i++) {
      this.responseCbs[i](result);
    }
  }

  private handleReport(frame: ProtocolFrame): void {
    if (frame.payload.length < 1) {
      Logger.warn('ProtocolEngine', '上报负载为空');
      return;
    }
    const evt: number = frame.payload[0] & 0xFF;
    if (evt === ProtocolConstants.EVT_HEARTBEAT_RESERVED) {
      Logger.info('ProtocolEngine', '收到保留事件 0x88，丢弃');
      return;
    }
    if (this.seenReports.contains(frame.seq)) {
      Logger.info('ProtocolEngine', `重复上报 seq=${frame.seq}，丢弃`);
      return;
    }
    this.seenReports.remember(frame.seq);
    if (evt < ProtocolConstants.EVT_INCOMING_CALL || evt > ProtocolConstants.EVT_DEV_STATE) {
      Logger.warn('ProtocolEngine', `未知上报事件 0x${evt.toString(16)}，丢弃`);
      return;
    }
    Logger.info('ProtocolEngine', `上报 ${frameSummary(frame)}`);
    for (let i = 0; i < this.reportCbs.length; i++) {
      this.reportCbs[i](frame);
    }
  }

  private isInFlight(seq: number): boolean {
    for (let i = 0; i < this.inFlight.length; i++) {
      if (this.inFlight[i] === seq) {
        return true;
      }
    }
    return false;
  }
}
