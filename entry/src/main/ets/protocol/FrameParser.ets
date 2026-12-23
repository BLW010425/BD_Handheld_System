import { Crc16 } from '../common/Crc16';
import { Logger } from '../common/Logger';
import { ProtocolFrame } from '../model/ProtocolFrame';
import { ProtocolConstants } from './ProtocolConstants';

export class FrameParseStats {
  crcFailures: number = 0;
  lengthIllegal: number = 0;
  resyncDrops: number = 0;
  framesOk: number = 0;
}

/**
 * 字节流拆帧：粘包、半包、帧头失步、CRC 失败与长度非法。
 * 规则见 A1-03 第 2.2 节。CRC 失败不回业务失败应答。
 */
export class FrameParser {
  private buffer: number[] = [];
  readonly stats: FrameParseStats = new FrameParseStats();

  reset(): void {
    this.buffer = [];
  }

  pendingLength(): number {
    return this.buffer.length;
  }

  push(data: Uint8Array): ProtocolFrame[] {
    for (let i = 0; i < data.length; i++) {
      this.buffer.push(data[i] & 0xFF);
    }
    const frames: ProtocolFrame[] = [];
    while (true) {
      const extracted = this.tryExtract();
      if (extracted.frame !== null) {
        frames.push(extracted.frame);
        continue;
      }
      if (extracted.waitMore) {
        break;
      }
      if (this.buffer.length === 0) {
        break;
      }
      if (this.buffer.length > ProtocolConstants.MAX_FRAME_LENGTH) {
        this.buffer.shift();
        this.stats.resyncDrops += 1;
      }
    }
    return frames;
  }

  private tryExtract(): ExtractResult {
    const result = new ExtractResult();
    const start: number = this.indexOfMagic();
    if (start < 0) {
      if (this.buffer.length > 0 && this.buffer[this.buffer.length - 1] === ProtocolConstants.MAGIC0) {
        if (this.buffer.length > 1) {
          this.stats.resyncDrops += this.buffer.length - 1;
          const last: number = this.buffer[this.buffer.length - 1];
          this.buffer = [last];
        }
      } else if (this.buffer.length > 0) {
        this.stats.resyncDrops += this.buffer.length;
        this.buffer = [];
      }
      result.waitMore = true;
      return result;
    }
    if (start > 0) {
      this.stats.resyncDrops += start;
      this.buffer = this.buffer.slice(start);
    }
    if (this.buffer.length < ProtocolConstants.HEADER_LENGTH) {
      result.waitMore = true;
      return result;
    }
    const payloadLen: number = (this.buffer[7] & 0xFF) | ((this.buffer[8] & 0xFF) << 8);
    if (payloadLen > ProtocolConstants.MAX_PAYLOAD_LENGTH) {
      this.stats.lengthIllegal += 1;
      Logger.warn('FrameParser', 'payload_len 非法，从下一字节继续同步');
      this.buffer.shift();
      result.waitMore = false;
      return result;
    }
    const frameLen: number = ProtocolConstants.HEADER_LENGTH + payloadLen + ProtocolConstants.CRC_LENGTH;
    if (this.buffer.length < frameLen) {
      result.waitMore = true;
      return result;
    }
    const crcExpected: number = (this.buffer[9 + payloadLen] & 0xFF)
      | ((this.buffer[10 + payloadLen] & 0xFF) << 8);
    const head = this.copyRange(0, 9 + payloadLen);
    const crcActual: number = Crc16.compute(head);
    if (crcExpected !== crcActual) {
      this.stats.crcFailures += 1;
      Logger.warn('FrameParser', 'CRC 失败，丢弃候选帧头首字节');
      this.buffer.shift();
      result.waitMore = false;
      return result;
    }
    const seq: number = (this.buffer[5] & 0xFF) | ((this.buffer[6] & 0xFF) << 8);
    const frame = new ProtocolFrame();
    frame.version = this.buffer[2] & 0xFF;
    frame.devAddr = this.buffer[3] & 0xFF;
    frame.msgType = this.buffer[4] & 0xFF;
    frame.seq = seq;
    frame.payload = this.copyRange(9, payloadLen);
    this.stats.framesOk += 1;
    this.buffer = this.buffer.slice(frameLen);
    result.frame = frame;
    return result;
  }

  private indexOfMagic(): number {
    for (let i = 0; i < this.buffer.length - 1; i++) {
      if (this.buffer[i] === ProtocolConstants.MAGIC0 && this.buffer[i + 1] === ProtocolConstants.MAGIC1) {
        return i;
      }
    }
    return -1;
  }

  private copyRange(offset: number, length: number): Uint8Array {
    const out = new Uint8Array(length);
    for (let i = 0; i < length; i++) {
      out[i] = this.buffer[offset + i] & 0xFF;
    }
    return out;
  }
}

class ExtractResult {
  frame: ProtocolFrame | null = null;
  waitMore: boolean = false;
}

/** 供测试或日志使用的帧头摘要，不含短报文正文。 */
export function frameSummary(frame: ProtocolFrame): string {
  const cmdOrEvt: number = frame.payload.length > 0 ? frame.payload[0] & 0xFF : 0;
  return `type=0x${frame.msgType.toString(16)} seq=${frame.seq} cmdEvt=0x${cmdOrEvt.toString(16)} len=${frame.payload.length}`;
}

export function bytesToHexPreview(data: Uint8Array, maxLen: number = 16): string {
  const n: number = data.length < maxLen ? data.length : maxLen;
  let text = '';
  for (let i = 0; i < n; i++) {
    const hex: string = (data[i] & 0xFF).toString(16);
    text += (hex.length === 1 ? '0' : '') + hex;
  }
  return text;
}
