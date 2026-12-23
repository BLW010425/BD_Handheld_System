import { ByteUtils } from '../common/ByteUtils';
import { AppConfig } from '../config/AppConfig';

/**
 * 请求 body 组包。字段布局服从 A1-03 第 4 章。
 * 服务层完整业务尚未接通，本文件只提供骨架编码。
 */
export class PayloadCodec {
  static emptyBody(): Uint8Array {
    return new Uint8Array(0);
  }

  static switchSet(switchId: number, value: number): Uint8Array {
    const body = new Uint8Array(3);
    ByteUtils.writeU16LE(body, 0, switchId);
    body[2] = value & 0xFF;
    return body;
  }

  static callStart(number: string): Uint8Array {
    const num = ByteUtils.asciiEncode(number);
    const body = new Uint8Array(1 + num.length);
    body[0] = num.length & 0xFF;
    body.set(num, 1);
    return body;
  }

  static callIdBody(callId: number): Uint8Array {
    const body = new Uint8Array(4);
    ByteUtils.writeU32LE(body, 0, callId >>> 0);
    return body;
  }

  static smsSend(smsId: number, number: string, text: string): Uint8Array {
    const num = ByteUtils.asciiEncode(number);
    const utf8 = ByteUtils.utf8Encode(text);
    const maxBytes: number = AppConfig.current.smsMaxBytes;
    if (utf8.length < 1 || utf8.length > maxBytes || utf8.length > 140) {
      throw new Error('短报文长度非法');
    }
    const body = new Uint8Array(4 + 1 + num.length + 1 + utf8.length);
    ByteUtils.writeU32LE(body, 0, smsId >>> 0);
    body[4] = num.length & 0xFF;
    body.set(num, 5);
    body[5 + num.length] = utf8.length & 0xFF;
    body.set(utf8, 6 + num.length);
    return body;
  }
}
