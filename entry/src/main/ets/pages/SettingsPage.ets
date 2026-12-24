import { AppConfig } from '../config/AppConfig';
import { PageScaffold } from '../component/PageScaffold';
import { UiTokens } from '../component/UiTokens';
import { DeviceService } from '../service/DeviceService';

@Entry
@Component
struct SettingsPage {
  @Builder
  body() {
    Column() {
      Text('连接')
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ bottom: 8 })
      Column() {
        this.row('通道模式', AppConfig.current.channelMode)
        this.line()
        this.row('模拟器地址', `${AppConfig.current.simulatorHost}:${AppConfig.current.simulatorPort}`)
        this.line()
        Row() {
          Text('重新连接')
            .fontSize(16)
            .fontColor(UiTokens.accent)
            .layoutWeight(1)
        }
        .width('100%')
        .height(48)
        .padding({ left: 14, right: 14 })
        .onClick(() => {
          DeviceService.retryConnect();
        })
      }
      .width('100%')
      .backgroundColor(UiTokens.panel)
      .borderRadius(UiTokens.radius)
      Text('通话与短报文')
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ top: 20, bottom: 8 })
      Column() {
        this.row('号码规则', AppConfig.current.numberPattern)
        this.line()
        this.row('短报文上限', `${AppConfig.current.smsMaxBytes} 字节`)
      }
      .width('100%')
      .backgroundColor(UiTokens.panel)
      .borderRadius(UiTokens.radius)
      Text('链路')
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ top: 20, bottom: 8 })
      Column() {
        this.row('心跳', `${AppConfig.current.heartbeatIntervalMs} ms × ${AppConfig.current.heartbeatMissLimit}`)
        this.line()
        this.row('本地超时', `${AppConfig.current.timeoutLocalMs} ms，重试 ${AppConfig.current.retryLocal}`)
      }
      .width('100%')
      .backgroundColor(UiTokens.panel)
      .borderRadius(UiTokens.radius)
      Text('以上数值来自配置，本页只读。通道切换和超时编辑留给后续阶段。设备离线时仍可查看。')
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ top: 12 })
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
        .fontSize(16)
        .fontColor(UiTokens.text)
        .width('100%')
        .margin({ top: 4 })
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 12, bottom: 12 })
    .alignItems(HorizontalAlign.Start)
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
        title: '设置',
        showBack: true
      }) {
        this.body()
      }
    }
    .width('100%')
    .height('100%')
  }
}
