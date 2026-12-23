import { PageScaffold } from '../component/PageScaffold';

@Entry
@Component
struct AboutPage {
  @Builder
  body() {
    Column() {
      Text('软件版本：1.0.0')
        .fontSize(16)
        .margin({ bottom: 8 })
      Text('协议版本：V1.0 / 0x01')
        .fontSize(16)
        .margin({ bottom: 8 })
      Text('设备型号与核心板版本：未知（尚未完成状态同步）')
        .fontSize(16)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Stack() {
      PageScaffold({
        title: '关于',
        showBack: true
      }) {
        this.body()
      }
    }
    .width('100%')
    .height('100%')
  }
}
