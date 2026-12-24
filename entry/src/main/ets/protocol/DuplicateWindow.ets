import { ProtocolConstants } from './ProtocolConstants';

/** 最近 N 条序列号窗口。用于重复应答、重复上报。 */
export class DuplicateWindow {
  private seqs: number[] = [];
  private readonly capacity: number;

  constructor(capacity: number = ProtocolConstants.DUPLICATE_WINDOW) {
    this.capacity = capacity;
  }

  contains(seq: number): boolean {
    for (let i = 0; i < this.seqs.length; i++) {
      if (this.seqs[i] === seq) {
        return true;
      }
    }
    return false;
  }

  remember(seq: number): void {
    if (this.contains(seq)) {
      return;
    }
    this.seqs.push(seq);
    if (this.seqs.length > this.capacity) {
      this.seqs.shift();
    }
  }

  clear(): void {
    this.seqs = [];
  }
}
