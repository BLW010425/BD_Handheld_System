import { PageScaffold } from '../component/PageScaffold';
import { UiTokens } from '../component/UiTokens';

@Entry
@Component
struct AboutPage {
  @Builder
  body() {
    Column() {
      Column() {
        Text('专')
          .fontSize(28)
          .fontColor(UiTokens.accentText)
      }
      .width(72)
      .height(72)
      .borderRadius(18)
      .backgroundColor(UiTokens.iconAbout)
      .justifyContent(FlexAlign.Center)
      Text('专用手持终端')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor(UiTokens.text)
        .margin({ top: 12 })
      Text('业务软件')
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .margin({ top: 4, bottom: 24 })
      Column() {
        this.row('软件版本', '1.0.0')
        this.line()
        this.row('协议版本', 'V1.0 / 0x01')
        this.line()
        this.row('设备型号与核心板版本', '未知')
      }
      .width('100%')
      .backgroundColor(UiTokens.panel)
      .borderRadius(UiTokens.radius)
      Text('设备离线或尚未完成状态同步时，设备版本显示「未知」。')
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ top: 12 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  row(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(16)
        .fontColor(UiTokens.text)
        .layoutWeight(1)
      Text(value)
        .fontSize(15)
        .fontColor(UiTokens.muted)
    }
    .width('100%')
    .height(48)
    .padding({ left: 14, right: 14 })
  }

  @Builder
  line() {
    Column()
      .width('100%')
      .height(1)
      .backgroundColor(UiTokens.line)
      .margin({ left: 14 })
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
