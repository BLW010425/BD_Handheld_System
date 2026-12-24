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
      Blank()
        .layoutWeight(1)
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceEvenly }) {
        this.launcher('拨', '拨号', UiTokens.iconDial, 'pages/DialPage')
        this.launcher('联', '联系人', UiTokens.iconContact, 'pages/ContactPage')
        this.launcher('信', '短报文', UiTokens.iconSms, 'pages/MessagePage')
        this.launcher('设', '设备控制', UiTokens.iconDevice, 'pages/DevicePage')
      }
      .width('100%')
      .padding({ left: 12, right: 12 })
      Blank()
        .layoutWeight(1)
      Row() {
        this.systemEntry('设置', 'pages/SettingsPage')
        this.systemEntry('关于', 'pages/AboutPage')
        Column() {
          Text('重连')
            .fontSize(13)
            .fontColor(UiTokens.muted)
        }
        .layoutWeight(1)
        .height(44)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          DeviceService.retryConnect();
        })
      }
      .width('100%')
      .padding({ left: 8, right: 8, top: 8, bottom: 10 })
      .backgroundColor(UiTokens.dock)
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
          .fontSize(26)
          .fontWeight(FontWeight.Medium)
          .fontColor(UiTokens.accentText)
      }
      .width(UiTokens.iconSize)
      .height(UiTokens.iconSize)
      .borderRadius(UiTokens.iconRadius)
      .backgroundColor(color)
      .justifyContent(FlexAlign.Center)
      Text(name)
        .fontSize(14)
        .fontColor(UiTokens.text)
        .margin({ top: 8 })
    }
    .width('42%')
    .padding({ top: 12, bottom: 12 })
    .alignItems(HorizontalAlign.Center)
    .onClick(() => {
      router.pushUrl({ url: url });
    })
  }

  @Builder
  systemEntry(name: string, url: string) {
    Column() {
      Text(name)
        .fontSize(13)
        .fontColor(UiTokens.muted)
    }
    .layoutWeight(1)
    .height(44)
    .justifyContent(FlexAlign.Center)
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
