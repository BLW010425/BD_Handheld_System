/**
 * 可调参数集中配置。默认值来自 A1-01 第 6 章工程默认值，不是协议字段。
 * 超时、重试、心跳、号码规则、短报文上限、端口、通道模式均在此读取。
 */
export class AppConfig {
  /** 号码规则，A1-01 §6.1 */
  numberPattern: string = '^\\+?[0-9]{5,20}$';
  /** 号码数字上限，不含可选前导 + */
  numberMaxLen: number = 20;
  /** 号段白名单，空表示不做号段限制 */
  numberPrefixAllowlist: string[] = [];

  /** 短报文 UTF-8 字节上限 */
  smsMaxBytes: number = 140;

  satRegisterTimeoutMs: number = 120000;
  signalReportPeriodMs: number = 5000;
  signalRawMin: number = 0;
  signalRawMax: number = 31;
  /** 展示分档上界：弱 / 中 / 良，其余至 31 为强 */
  signalBandWeakMax: number = 8;
  signalBandMidMax: number = 16;
  signalBandGoodMax: number = 24;

  heartbeatIntervalMs: number = 800;
  heartbeatMissLimit: number = 3;

  timeoutLocalMs: number = 2000;
  retryLocal: number = 2;
  timeoutCallCmdMs: number = 3000;
  retryCallCmd: number = 2;
  timeoutSmsAckMs: number = 3000;
  retrySmsAck: number = 2;
  timeoutCallStartMs: number = 8000;
  retryCallStart: number = 1;

  timeoutDialingMs: number = 20000;
  timeoutRingingOutMs: number = 45000;
  timeoutIncomingMs: number = 45000;
  timeoutCallEndingMs: number = 8000;
  timeoutSmsReportMs: number = 60000;

  reconnectIntervalMs: number = 1000;
  connectAttemptTimeoutMs: number = 3000;
  resyncTimeoutMs: number = 5000;
  uiDebounceMs: number = 500;

  logMaxEntries: number = 5000;
  callLogMax: number = 200;
  smsLogMax: number = 1000;

  /** simulator / device。研发期切换，只改连接对象 */
  channelMode: string = 'simulator';

  /** 工程约定：手薄连接模拟器。Q-15 未定稿 */
  simulatorHost: string = '127.0.0.1';
  simulatorPort: number = 19001;

  /** Q-03 未确认，占位 */
  usbVid: number = 0;
  usbPid: number = 0;
  cdcPort: number = 0;

  static current: AppConfig = new AppConfig();

  static resetToDefaults(): void {
    AppConfig.current = new AppConfig();
  }

  isSimulatorChannel(): boolean {
    return this.channelMode === 'simulator';
  }

  timeoutMsForCmd(cmd: number): number {
    if (cmd === 0x10) {
      return this.timeoutCallStartMs;
    }
    if (cmd === 0x11 || cmd === 0x12 || cmd === 0x13) {
      return this.timeoutCallCmdMs;
    }
    if (cmd === 0x20) {
      return this.timeoutSmsAckMs;
    }
    return this.timeoutLocalMs;
  }

  retryForCmd(cmd: number): number {
    if (cmd === 0x10) {
      return this.retryCallStart;
    }
    if (cmd === 0x11 || cmd === 0x12 || cmd === 0x13) {
      return this.retryCallCmd;
    }
    if (cmd === 0x20) {
      return this.retrySmsAck;
    }
    return this.retryLocal;
  }
}
