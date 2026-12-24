import { CallState, DevicePhase, SatState } from '../model/Enums';
import { UiTokens } from './UiTokens';

@Component
export struct StatusBar {
  @Prop devicePhase: string = DevicePhase.DISCONNECTED;
  @Prop satState: string = SatState.UNREGISTERED;
  @Prop signalRaw: number = 0xFF;
  @Prop callState: string = CallState.IDLE;
  @Prop deviceOnline: boolean = false;

  build() {
    Column() {
      Row() {
        this.cell('设备', this.deviceText(), this.deviceColor())
        this.cell('卫星', this.satText(), this.satColor())
      }
      .width('100%')
      Row() {
        this.cell('信号', this.signalText(), UiTokens.text)
        this.cell('通话', this.callText(), this.callColor())
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .backgroundColor(UiTokens.panel)
  }

  @Builder
  cell(label: string, value: string, valueColor: string) {
    Column() {
      Text(label)
        .fontSize(12)
        .fontColor(UiTokens.muted)
        .width('100%')
      Text(value)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(valueColor)
        .width('100%')
        .margin({ top: 2 })
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
    .padding({ left: 8, right: 8, top: 6, bottom: 6 })
    .backgroundColor(UiTokens.panelAlt)
    .borderRadius(UiTokens.radius)
    .margin({ left: 4, right: 4 })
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

  private deviceColor(): string {
    if (this.devicePhase === DevicePhase.ONLINE) {
      return UiTokens.ok;
    }
    if (this.devicePhase === DevicePhase.CONNECTING) {
      return UiTokens.warn;
    }
    return UiTokens.danger;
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

  private satColor(): string {
    if (this.satState === SatState.REGISTERED) {
      return UiTokens.ok;
    }
    if (this.satState === SatState.REGISTERING) {
      return UiTokens.warn;
    }
    return UiTokens.muted;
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

  private callColor(): string {
    if (this.callState === CallState.IDLE) {
      return UiTokens.text;
    }
    return UiTokens.warn;
  }
}
