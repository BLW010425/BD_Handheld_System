import { Contact } from '../model/Contact';

/**
 * 联系人仓库骨架。完整 RDB 持久化不在阶段 2 实现。
 * 当前仅内存列表，供页面导航与空态展示。
 */
export class ContactRepository {
  private static items: Contact[] = [];
  private static ready: boolean = false;

  static ensureReady(): void {
    ContactRepository.ready = true;
  }

  static list(): Contact[] {
    return ContactRepository.items;
  }

  static isReady(): boolean {
    return ContactRepository.ready;
  }
}
