import { PageScaffold } from '../component/PageScaffold';
import { UiTokens } from '../component/UiTokens';

@Entry
@Component
struct AboutPage {
  @Builder
  body() {
    Column() {
      this.row('软件版本', '1.0.0')
      this.row('协议版本', 'V1.0 / 0x01')
      this.row('设备型号与核心板版本', '未知')
      Text('设备离线或尚未完成状态同步时，设备版本显示「未知」。')
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ top: 4 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  row(label: string, value: string) {
    Column() {
      Text(label)
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
      Text(value)
        .fontSize(18)
        .fontColor(UiTokens.text)
        .width('100%')
        .margin({ top: 4 })
    }
    .width('100%')
    .padding(12)
    .margin({ bottom: 10 })
    .backgroundColor(UiTokens.panel)
    .borderRadius(UiTokens.radius)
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
