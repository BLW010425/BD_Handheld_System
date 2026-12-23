import { CallState, DevicePhase, SatState } from '../model/Enums';

@Component
export struct StatusBar {
  @Prop devicePhase: string = DevicePhase.DISCONNECTED;
  @Prop satState: string = SatState.UNREGISTERED;
  @Prop signalRaw: number = 0xFF;
  @Prop callState: string = CallState.IDLE;
  @Prop deviceOnline: boolean = false;

  build() {
    Column() {
      Text(`设备：${this.deviceText()}`)
        .fontSize(14)
        .width('100%')
      Text(`卫星：${this.satText()}    信号：${this.signalText()}`)
        .fontSize(14)
        .width('100%')
      Text(`通话：${this.callText()}`)
        .fontSize(14)
        .width('100%')
    }
    .width('100%')
    .padding(12)
    .backgroundColor('#EEF3F8')
  }

  private deviceText(): string {
    if (this.devicePhase === DevicePhase.ONLINE) {
      return '在线';
    }
    if (this.devicePhase === DevicePhase.CONNECTING) {
      return '正在连接';
    }
    return '未连接';
  }

  private satText(): string {
    if (this.satState === SatState.REGISTERING) {
      return '搜星注册中';
    }
    if (this.satState === SatState.REGISTERED) {
      return '已注册';
    }
    if (this.satState === SatState.LOST) {
      return '卫星信号丢失';
    }
    return '未注册';
  }

  private signalText(): string {
    if (!this.deviceOnline || this.satState !== SatState.REGISTERED) {
      return '—';
    }
    if (this.signalRaw === 0xFF) {
      return '信号未知';
    }
    if (this.signalRaw === 0) {
      return '无信号';
    }
    if (this.signalRaw <= 8) {
      return '信号弱';
    }
    if (this.signalRaw <= 16) {
      return '信号中';
    }
    if (this.signalRaw <= 24) {
      return '信号良';
    }
    return '信号强';
  }

  private callText(): string {
    if (this.callState === CallState.DIALING) {
      return '呼叫中';
    }
    if (this.callState === CallState.RINGING_OUT) {
      return '对方振铃';
    }
    if (this.callState === CallState.INCOMING) {
      return '来电';
    }
    if (this.callState === CallState.ACTIVE) {
      return '通话中';
    }
    if (this.callState === CallState.ENDING) {
      return '正在挂断';
    }
    return '空闲';
  }
}
