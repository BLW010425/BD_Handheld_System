/**
 * CRC-16/CCITT-FALSE：多项式 0x1021，初值 0xFFFF，输入输出不反射，结果异或 0x0000。
 * 对应 A1-03 第 2.1 节。
 */
export class Crc16 {
  static compute(data: Uint8Array, offset: number = 0, length: number = -1): number {
    const end: number = length < 0 ? data.length : offset + length;
    let crc: number = 0xFFFF;
    for (let i = offset; i < end; i++) {
      crc = crc ^ ((data[i] & 0xFF) << 8);
      for (let bit = 0; bit < 8; bit++) {
        if ((crc & 0x8000) !== 0) {
          crc = ((crc << 1) ^ 0x1021) & 0xFFFF;
        } else {
          crc = (crc << 1) & 0xFFFF;
        }
      }
    }
    return crc & 0xFFFF;
  }
}
