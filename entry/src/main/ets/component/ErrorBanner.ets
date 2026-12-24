@Component
export struct ErrorBanner {
  @Prop message: string = '';

  build() {
    Column() {
      if (this.message.length > 0) {
        Text(this.message)
          .fontSize(14)
          .fontColor('#B00020')
          .width('100%')
          .padding(8)
      }
    }
    .width('100%')
    .hitTestBehavior(this.message.length > 0 ? HitTestMode.Default : HitTestMode.None)
  }
}
