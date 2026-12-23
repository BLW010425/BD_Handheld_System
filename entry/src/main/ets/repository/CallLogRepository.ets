import { CallRecord } from '../model/CallRecord';

/** 通话记录仓库骨架。完整 RDB 不在阶段 2 实现。 */
export class CallLogRepository {
  private static items: CallRecord[] = [];

  static list(): CallRecord[] {
    return CallLogRepository.items;
  }
}
