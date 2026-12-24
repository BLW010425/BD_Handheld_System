import { SmsRecord } from '../model/SmsRecord';

/** 短报文记录仓库骨架。完整 RDB 不在阶段 2 实现。 */
export class SmsRepository {
  private static items: SmsRecord[] = [];

  static list(): SmsRecord[] {
    return SmsRepository.items;
  }

  static unreadCount(): number {
    let n = 0;
    for (let i = 0; i < SmsRepository.items.length; i++) {
      if (SmsRepository.items[i].unread) {
        n += 1;
      }
    }
    return n;
  }
}
