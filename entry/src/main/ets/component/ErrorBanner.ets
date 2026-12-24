import { UiTokens } from './UiTokens';

@Component
export struct ErrorBanner {
  @Prop message: string = '';

  build() {
    Column() {
      if (this.message.length > 0) {
        Text(this.message)
          .fontSize(13)
          .fontColor(UiTokens.text)
          .width('100%')
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
      }
    }
    .width('100%')
    .backgroundColor(this.message.length > 0 ? '#5A2A28' : '#00000000')
    .hitTestBehavior(this.message.length > 0 ? HitTestMode.Default : HitTestMode.None)
  }
}
