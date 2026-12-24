import { CallState, DevicePhase } from '../model/Enums';
import { StateCenter } from '../service/StateCenter';
import { UiTokens } from './UiTokens';

/**
 * 来电浮层骨架。完整接听/拒接业务不在本阶段实现。
 * 仅在 CALL_INCOMING 时覆盖当前页；空闲时不挂载，避免挡住点击。
 */
@Component
export struct IncomingCallOverlay {
  @Prop callState: string = CallState.IDLE;
  @Prop peer: string = '';
  @Prop devicePhase: string = DevicePhase.DISCONNECTED;

  build() {
    Column() {
      if (this.callState === CallState.INCOMING) {
        Column() {
          Text('来电')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(UiTokens.text)
          Text(this.peer.length > 0 ? this.peer : '号码未知')
            .fontSize(28)
            .fontColor(UiTokens.text)
            .margin({ top: 12 })
          Text(`设备：${this.deviceText()}`)
            .fontSize(16)
            .fontColor(UiTokens.muted)
            .margin({ top: 8 })
          Text('接听与拒接按钮已就位，完整通话业务尚未接通')
            .fontSize(14)
            .fontColor(UiTokens.muted)
            .margin({ top: 12 })
          Row() {
            Button('拒接')
              .layoutWeight(1)
              .height(UiTokens.actionHeight)
              .fontSize(18)
              .backgroundColor(UiTokens.danger)
              .fontColor(UiTokens.accentText)
              .margin({ right: 8 })
              .onClick(() => {
                StateCenter.setHint('阶段 2 骨架：拒接业务尚未接通');
              })
            Button('接听')
              .layoutWeight(1)
              .height(UiTokens.actionHeight)
              .fontSize(18)
              .backgroundColor(UiTokens.ok)
              .fontColor(UiTokens.accentText)
              .margin({ left: 8 })
              .onClick(() => {
                StateCenter.setHint('阶段 2 骨架：接听业务尚未接通');
              })
          }
          .width('100%')
          .margin({ top: 24 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .padding(24)
        .backgroundColor(UiTokens.overlay)
      }
    }
    .width(this.callState === CallState.INCOMING ? '100%' : 0)
    .height(this.callState === CallState.INCOMING ? '100%' : 0)
    .hitTestBehavior(this.callState === CallState.INCOMING ? HitTestMode.Default : HitTestMode.None)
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
}
