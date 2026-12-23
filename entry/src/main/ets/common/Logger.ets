import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN: number = 0xB001;

/** 应用日志。帧摘要不写短报文正文。 */
export class Logger {
  static info(tag: string, message: string): void {
    hilog.info(DOMAIN, tag, '%{public}s', message);
  }

  static warn(tag: string, message: string): void {
    hilog.warn(DOMAIN, tag, '%{public}s', message);
  }

  static error(tag: string, message: string): void {
    hilog.error(DOMAIN, tag, '%{public}s', message);
  }
}
