import { AppConfig } from '../config/AppConfig';

/** 拨号、发送等提交操作的防连点。间隔来自配置，默认 500 ms。 */
export class UiClickGuard {
  private static lastAt: number = 0;

  static allow(): boolean {
    const now: number = Date.now();
    if (now - UiClickGuard.lastAt < AppConfig.current.uiDebounceMs) {
      return false;
    }
    UiClickGuard.lastAt = now;
    return true;
  }
}
