@Component
export struct ErrorBanner {
  @Prop message: string = '';

  build() {
    if (this.message.length > 0) {
      Text(this.message)
        .fontSize(14)
        .fontColor('#B00020')
        .width('100%')
        .padding(8)
    }
  }
}
