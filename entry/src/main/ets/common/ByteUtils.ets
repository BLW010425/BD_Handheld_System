/** 小端整数与 UTF-8 / ASCII 读写。协议多字节整数一律小端。 */
export class ByteUtils {
  static readU16LE(data: Uint8Array, offset: number): number {
    return (data[offset] & 0xFF) | ((data[offset + 1] & 0xFF) << 8);
  }

  static writeU16LE(data: Uint8Array, offset: number, value: number): void {
    data[offset] = value & 0xFF;
    data[offset + 1] = (value >> 8) & 0xFF;
  }

  static readU32LE(data: Uint8Array, offset: number): number {
    return ((data[offset] & 0xFF)
      | ((data[offset + 1] & 0xFF) << 8)
      | ((data[offset + 2] & 0xFF) << 16)
      | ((data[offset + 3] & 0xFF) << 24)) >>> 0;
  }

  static writeU32LE(data: Uint8Array, offset: number, value: number): void {
    data[offset] = value & 0xFF;
    data[offset + 1] = (value >> 8) & 0xFF;
    data[offset + 2] = (value >> 16) & 0xFF;
    data[offset + 3] = (value >> 24) & 0xFF;
  }

  static concat(a: Uint8Array, b: Uint8Array): Uint8Array {
    const out = new Uint8Array(a.length + b.length);
    out.set(a, 0);
    out.set(b, a.length);
    return out;
  }

  static slice(data: Uint8Array, start: number, end: number): Uint8Array {
    const from: number = start < 0 ? 0 : start;
    const to: number = end > data.length ? data.length : end;
    const len: number = to > from ? to - from : 0;
    const out = new Uint8Array(len);
    for (let i = 0; i < len; i++) {
      out[i] = data[from + i];
    }
    return out;
  }

  static asciiEncode(text: string): Uint8Array {
    const out = new Uint8Array(text.length);
    for (let i = 0; i < text.length; i++) {
      out[i] = text.charCodeAt(i) & 0x7F;
    }
    return out;
  }

  static asciiDecode(data: Uint8Array): string {
    let text = '';
    for (let i = 0; i < data.length; i++) {
      text += String.fromCharCode(data[i] & 0xFF);
    }
    return text;
  }

  static utf8Encode(text: string): Uint8Array {
    const tmp: number[] = [];
    for (let i = 0; i < text.length; i++) {
      const c: number = text.charCodeAt(i);
      if (c < 0x80) {
        tmp.push(c);
      } else if (c < 0x800) {
        tmp.push(0xC0 | (c >> 6));
        tmp.push(0x80 | (c & 0x3F));
      } else {
        tmp.push(0xE0 | (c >> 12));
        tmp.push(0x80 | ((c >> 6) & 0x3F));
        tmp.push(0x80 | (c & 0x3F));
      }
    }
    const out = new Uint8Array(tmp.length);
    for (let i = 0; i < tmp.length; i++) {
      out[i] = tmp[i];
    }
    return out;
  }

  static utf8Decode(data: Uint8Array): string {
    let text = '';
    let i = 0;
    while (i < data.length) {
      const b0: number = data[i] & 0xFF;
      if (b0 < 0x80) {
        text += String.fromCharCode(b0);
        i += 1;
      } else if ((b0 & 0xE0) === 0xC0 && i + 1 < data.length) {
        const b1: number = data[i + 1] & 0xFF;
        text += String.fromCharCode(((b0 & 0x1F) << 6) | (b1 & 0x3F));
        i += 2;
      } else if ((b0 & 0xF0) === 0xE0 && i + 2 < data.length) {
        const b1: number = data[i + 1] & 0xFF;
        const b2: number = data[i + 2] & 0xFF;
        text += String.fromCharCode(((b0 & 0x0F) << 12) | ((b1 & 0x3F) << 6) | (b2 & 0x3F));
        i += 3;
      } else {
        text += '?';
        i += 1;
      }
    }
    return text;
  }

  static utf8ByteLength(text: string): number {
    return ByteUtils.utf8Encode(text).length;
  }

  static toArrayBuffer(data: Uint8Array): ArrayBuffer {
    const buf = new ArrayBuffer(data.length);
    const view = new Uint8Array(buf);
    view.set(data);
    return buf;
  }
}
