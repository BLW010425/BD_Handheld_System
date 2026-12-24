import { AppConfig } from '../config/AppConfig';
import { PageScaffold } from '../component/PageScaffold';
import { UiTokens } from '../component/UiTokens';

@Entry
@Component
struct SettingsPage {
  @Builder
  body() {
    Column() {
      this.row('通道模式', AppConfig.current.channelMode)
      this.row('模拟器地址', `${AppConfig.current.simulatorHost}:${AppConfig.current.simulatorPort}`)
      this.row('心跳', `${AppConfig.current.heartbeatIntervalMs} ms × ${AppConfig.current.heartbeatMissLimit}`)
      this.row('短报文上限', `${AppConfig.current.smsMaxBytes} 字节`)
      this.row('号码规则', AppConfig.current.numberPattern)
      this.row('本地超时', `${AppConfig.current.timeoutLocalMs} ms，重试 ${AppConfig.current.retryLocal}`)
      Text('以上数值来自配置，本页只读。通道切换和超时编辑留给后续阶段。设备离线时仍可查看。')
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ top: 8 })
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
    .padding(12)
    .margin({ bottom: 10 })
    .backgroundColor(UiTokens.panel)
    .borderRadius(UiTokens.radius)
    .alignItems(HorizontalAlign.Start)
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
