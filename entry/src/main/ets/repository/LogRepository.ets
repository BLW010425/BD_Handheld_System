import { AppConfig } from '../config/AppConfig';
import { TimeFormat } from '../common/TimeFormat';

export class LogEntry {
  ts: number = 0;
  level: string = 'info';
  category: string = 'ui';
  summary: string = '';
}

/** 运行日志仓库骨架。导出与滚动上限留给后续阶段。 */
export class LogRepository {
  private static items: LogEntry[] = [];

  static append(level: string, category: string, summary: string): void {
    const entry = new LogEntry();
    entry.ts = TimeFormat.nowMs();
    entry.level = level;
    entry.category = category;
    entry.summary = summary;
    LogRepository.items.push(entry);
    const max: number = AppConfig.current.logMaxEntries;
    if (LogRepository.items.length > max) {
      LogRepository.items.shift();
    }
  }

  static list(): LogEntry[] {
    return LogRepository.items;
  }
}
