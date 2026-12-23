import { router } from '@kit.ArkUI';
import { PageScaffold } from '../component/PageScaffold';
import { DeviceService } from '../service/DeviceService';

@Entry
@Component
struct MainPage {
  @Builder
  body() {
    Column() {
      Text('手薄主界面')
        .fontSize(22)
        .margin({ bottom: 16 })
      Text('阶段 2 骨架：页面可导航。完整业务与模拟器联调留给后续阶段。')
        .fontSize(14)
        .margin({ bottom: 16 })
      Button('拨号')
        .width('80%')
        .margin({ bottom: 12 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/DialPage' });
        })
      Button('联系人')
        .width('80%')
        .margin({ bottom: 12 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/ContactPage' });
        })
      Button('短报文')
        .width('80%')
        .margin({ bottom: 12 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/MessagePage' });
        })
      Button('设备控制')
        .width('80%')
        .margin({ bottom: 12 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/DevicePage' });
        })
      Button('设置')
        .width('80%')
        .margin({ bottom: 12 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/SettingsPage' });
        })
      Button('关于')
        .width('80%')
        .margin({ bottom: 12 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/AboutPage' });
        })
      Button('重试连接')
        .width('80%')
        .onClick(() => {
          DeviceService.retryConnect();
        })
    }
    .width('100%')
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
