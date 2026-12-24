import { router } from '@kit.ArkUI';
import { CallState, DevicePhase, SatState } from '../model/Enums';
import { UiTokens } from './UiTokens';

/** 系统状态栏：固定四项。桌面模式在右侧放设置、关于入口。 */
@Component
export struct StatusBar {
  @Prop devicePhase: string = DevicePhase.DISCONNECTED;
  @Prop satState: string = SatState.UNREGISTERED;
  @Prop signalRaw: number = 0xFF;
  @Prop callState: string = CallState.IDLE;
  @Prop deviceOnline: boolean = false;
  @Prop showSystemEntries: boolean = false;

  build() {
    Row() {
      Row() {
        this.item('设备', this.deviceText(), this.deviceColor())
        this.item('卫星', this.satText(), this.satColor())
        this.item('信号', this.signalText(), UiTokens.text)
        this.item('通话', this.callText(), this.callColor())
      }
      .layoutWeight(1)
      .height('100%')
      .onClick(() => {
        if (this.showSystemEntries) {
          router.pushUrl({ url: 'pages/SettingsPage' });
        }
      })
      if (this.showSystemEntries) {
        this.systemIcon('设', 'pages/SettingsPage')
        this.systemIcon('i', 'pages/AboutPage')
      }
    }
    .width('100%')
    .height(40)
    .padding({ left: 8, right: 8 })
    .backgroundColor(UiTokens.statusBar)
  }

  @Builder
  item(label: string, value: string, valueColor: string) {
    Row() {
      Text(label)
        .fontSize(11)
        .fontColor(UiTokens.muted)
      Text(value)
        .fontSize(12)
        .fontColor(valueColor)
        .margin({ left: 3 })
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  systemIcon(mark: string, url: string) {
    Column() {
      Text(mark)
        .fontSize(12)
        .fontColor(UiTokens.text)
    }
    .width(28)
    .height(28)
    .borderRadius(8)
    .backgroundColor(UiTokens.panelAlt)
    .justifyContent(FlexAlign.Center)
    .margin({ left: 6 })
    .onClick(() => {
      router.pushUrl({ url: url });
    })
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
