import { UiTokens } from './UiTokens';

@Component
export struct ErrorBanner {
  @Prop message: string = '';

  build() {
    Column() {
      if (this.message.length > 0) {
        Text(this.message)
          .fontSize(14)
          .fontColor(UiTokens.text)
          .width('100%')
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
      }
    }
    .width('100%')
    .backgroundColor(this.message.length > 0 ? '#5A2A28' : UiTokens.bg)
    .hitTestBehavior(this.message.length > 0 ? HitTestMode.Default : HitTestMode.None)
  }
}
