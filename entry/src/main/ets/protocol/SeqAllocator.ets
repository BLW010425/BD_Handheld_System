import { ProtocolConstants } from './ProtocolConstants';

/** 序列号从 0x0001 递增，0xFFFF 之后回到 0x0001。0x0000 非法。 */
export class SeqAllocator {
  private nextSeq: number = ProtocolConstants.SEQ_MIN;

  next(): number {
    const value: number = this.nextSeq;
    if (this.nextSeq >= ProtocolConstants.SEQ_MAX) {
      this.nextSeq = ProtocolConstants.SEQ_MIN;
    } else {
      this.nextSeq += 1;
    }
    return value;
  }

  reset(): void {
    this.nextSeq = ProtocolConstants.SEQ_MIN;
  }
}
