import { router } from '@kit.ArkUI';
import { PageScaffold } from '../component/PageScaffold';
import { UiTokens } from '../component/UiTokens';

@Entry
@Component
struct MainPage {
  @Builder
  body() {
    Column() {
      Blank()
        .layoutWeight(1)
      Column() {
        Row() {
          this.launcher('拨', '拨号', UiTokens.iconDial, 'pages/DialPage')
          this.launcher('联', '联系人', UiTokens.iconContact, 'pages/ContactPage')
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceEvenly)
        Row() {
          this.launcher('信', '短报文', UiTokens.iconSms, 'pages/MessagePage')
          this.launcher('设', '设备控制', UiTokens.iconDevice, 'pages/DevicePage')
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceEvenly)
        .margin({ top: 28 })
      }
      .width('100%')
      Blank()
        .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(UiTokens.desktopTop)
  }

  @Builder
  launcher(mark: string, name: string, color: string, url: string) {
    Column() {
      Column() {
        Text(mark)
          .fontSize(24)
          .fontWeight(FontWeight.Medium)
          .fontColor(UiTokens.accentText)
      }
      .width(UiTokens.iconSize)
      .height(UiTokens.iconSize)
      .borderRadius(UiTokens.iconRadius)
      .backgroundColor(color)
      .justifyContent(FlexAlign.Center)
      Text(name)
        .fontSize(13)
        .fontColor(UiTokens.text)
        .margin({ top: 8 })
    }
    .width(96)
    .alignItems(HorizontalAlign.Center)
    .onClick(() => {
      router.pushUrl({ url: url });
    })
  }

  build() {
    Stack() {
      PageScaffold({
        title: '',
        showBack: false,
        desktop: true
      }) {
        this.body()
      }
    }
    .width('100%')
    .height('100%')
  }
}
