import { router } from '@kit.ArkUI';
import { PageScaffold } from '../component/PageScaffold';
import { UiTokens } from '../component/UiTokens';
import { DeviceService } from '../service/DeviceService';

@Entry
@Component
struct MainPage {
  @Builder
  body() {
    Column() {
      Text('专用手持终端')
        .fontSize(14)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ bottom: 12 })
      Grid() {
        GridItem() {
          Button('拨号')
            .width('100%')
            .height('100%')
            .fontSize(20)
            .fontWeight(FontWeight.Medium)
            .backgroundColor(UiTokens.accent)
            .fontColor(UiTokens.accentText)
            .borderRadius(UiTokens.radius)
            .onClick(() => {
              router.pushUrl({ url: 'pages/DialPage' });
            })
        }
        GridItem() {
          Button('联系人')
            .width('100%')
            .height('100%')
            .fontSize(20)
            .fontWeight(FontWeight.Medium)
            .backgroundColor(UiTokens.accent)
            .fontColor(UiTokens.accentText)
            .borderRadius(UiTokens.radius)
            .onClick(() => {
              router.pushUrl({ url: 'pages/ContactPage' });
            })
        }
        GridItem() {
          Button('短报文')
            .width('100%')
            .height('100%')
            .fontSize(20)
            .fontWeight(FontWeight.Medium)
            .backgroundColor(UiTokens.accent)
            .fontColor(UiTokens.accentText)
            .borderRadius(UiTokens.radius)
            .onClick(() => {
              router.pushUrl({ url: 'pages/MessagePage' });
            })
        }
        GridItem() {
          Button('设备控制')
            .width('100%')
            .height('100%')
            .fontSize(20)
            .fontWeight(FontWeight.Medium)
            .backgroundColor(UiTokens.accent)
            .fontColor(UiTokens.accentText)
            .borderRadius(UiTokens.radius)
            .onClick(() => {
              router.pushUrl({ url: 'pages/DevicePage' });
            })
        }
      }
      .columnsTemplate('1fr 1fr')
      .rowsTemplate('1fr 1fr')
      .columnsGap(12)
      .rowsGap(12)
      .width('100%')
      .height(220)
      Row() {
        Button('设置')
          .layoutWeight(1)
          .height(UiTokens.actionHeight)
          .fontSize(16)
          .backgroundColor(UiTokens.panelAlt)
          .fontColor(UiTokens.text)
          .margin({ right: 6 })
          .onClick(() => {
            router.pushUrl({ url: 'pages/SettingsPage' });
          })
        Button('关于')
          .layoutWeight(1)
          .height(UiTokens.actionHeight)
          .fontSize(16)
          .backgroundColor(UiTokens.panelAlt)
          .fontColor(UiTokens.text)
          .margin({ left: 6 })
          .onClick(() => {
            router.pushUrl({ url: 'pages/AboutPage' });
          })
      }
      .width('100%')
      .margin({ top: 16 })
      Button('重试连接')
        .width('100%')
        .height(UiTokens.actionHeight)
        .fontSize(16)
        .backgroundColor(UiTokens.accent)
        .fontColor(UiTokens.accentText)
        .margin({ top: 12 })
        .onClick(() => {
          DeviceService.retryConnect();
        })
      Text('设备未连接时仍可进入业务页。呼叫、发送和刷新会提示当前不能执行的原因。')
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ top: 12 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Stack() {
      PageScaffold({
        title: '主界面',
        showBack: false
      }) {
        this.body()
      }
    }
    .width('100%')
    .height('100%')
  }
}
