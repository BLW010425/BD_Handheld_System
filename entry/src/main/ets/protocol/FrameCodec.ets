import { ByteUtils } from '../common/ByteUtils';
import { Crc16 } from '../common/Crc16';
import { ProtocolFrame } from '../model/ProtocolFrame';
import { ProtocolConstants } from './ProtocolConstants';

export class ParsedResponse {
  cmd: number = 0;
  ok: boolean = false;
  failCode: number = 0;
  body: Uint8Array = new Uint8Array(0);
}

/** 组帧与应答负载解析。CRC 覆盖偏移 0 到 8+N。 */
export class FrameCodec {
  static encode(frame: ProtocolFrame): Uint8Array {
    const payload = frame.payload;
    if (payload.length > ProtocolConstants.MAX_PAYLOAD_LENGTH) {
      throw new Error('payload_len 超过 1536');
    }
    if (frame.seq < ProtocolConstants.SEQ_MIN || frame.seq > ProtocolConstants.SEQ_MAX) {
      throw new Error('seq 非法');
    }
    const total: number = ProtocolConstants.HEADER_LENGTH + payload.length + ProtocolConstants.CRC_LENGTH;
    const buf = new Uint8Array(total);
    buf[0] = ProtocolConstants.MAGIC0;
    buf[1] = ProtocolConstants.MAGIC1;
    buf[2] = frame.version & 0xFF;
    buf[3] = frame.devAddr & 0xFF;
    buf[4] = frame.msgType & 0xFF;
    ByteUtils.writeU16LE(buf, 5, frame.seq);
    ByteUtils.writeU16LE(buf, 7, payload.length);
    if (payload.length > 0) {
      buf.set(payload, 9);
    }
    const crc: number = Crc16.compute(buf, 0, 9 + payload.length);
    ByteUtils.writeU16LE(buf, 9 + payload.length, crc);
    return buf;
  }

  static request(seq: number, cmd: number, body: Uint8Array = new Uint8Array(0)): ProtocolFrame {
    const payload = new Uint8Array(1 + body.length);
    payload[0] = cmd & 0xFF;
    if (body.length > 0) {
      payload.set(body, 1);
    }
    const frame = new ProtocolFrame();
    frame.msgType = ProtocolConstants.MSG_REQUEST;
    frame.seq = seq;
    frame.payload = payload;
    return frame;
  }

  static heartbeat(seq: number, uptimeMs: number): ProtocolFrame {
    const payload = new Uint8Array(5);
    payload[0] = ProtocolConstants.ROLE_HANDHELD;
    ByteUtils.writeU32LE(payload, 1, uptimeMs >>> 0);
    const frame = new ProtocolFrame();
    frame.msgType = ProtocolConstants.MSG_HEARTBEAT;
    frame.seq = seq;
    frame.payload = payload;
    return frame;
  }

  static parseResponse(frame: ProtocolFrame): ParsedResponse | null {
    if (frame.msgType !== ProtocolConstants.MSG_RESPONSE || frame.payload.length < 4) {
      return null;
    }
    const parsed = new ParsedResponse();
    parsed.cmd = frame.payload[0] & 0xFF;
    parsed.ok = (frame.payload[1] & 0xFF) === ProtocolConstants.RESULT_OK;
    parsed.failCode = ByteUtils.readU16LE(frame.payload, 2);
    if (parsed.ok && frame.payload.length > 4) {
      parsed.body = ByteUtils.slice(frame.payload, 4, frame.payload.length);
    }
    return parsed;
  }
}
