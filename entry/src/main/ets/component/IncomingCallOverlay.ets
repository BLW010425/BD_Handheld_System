import { CallState } from '../model/Enums';

/**
 * 来电浮层骨架。完整接听/拒接业务不在阶段 2 实现。
 * 当 StateCenter 通话态为 CALL_INCOMING 时覆盖当前页。
 */
@Component
export struct IncomingCallOverlay {
  @Prop callState: string = CallState.IDLE;
  @Prop peer: string = '';

  build() {
    Column() {
      if (this.callState === CallState.INCOMING) {
        Column() {
          Text('来电')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
          Text(this.peer.length > 0 ? this.peer : '号码未知')
            .fontSize(18)
            .margin({ top: 12 })
          Text('阶段 2 仅保留浮层骨架，接听与拒接尚未接通')
            .fontSize(14)
            .margin({ top: 12 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#CC000000')
      }
    }
    .width(this.callState === CallState.INCOMING ? '100%' : 0)
    .height(this.callState === CallState.INCOMING ? '100%' : 0)
    .hitTestBehavior(this.callState === CallState.INCOMING ? HitTestMode.Default : HitTestMode.None)
  }
}
