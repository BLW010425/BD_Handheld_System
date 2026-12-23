import { AppConfig } from '../config/AppConfig';
import { PageScaffold } from '../component/PageScaffold';

@Entry
@Component
struct SettingsPage {
  @Builder
  body() {
    Column() {
      Text(`通道模式：${AppConfig.current.channelMode}`)
        .fontSize(14)
        .margin({ bottom: 8 })
      Text(`模拟器：${AppConfig.current.simulatorHost}:${AppConfig.current.simulatorPort}`)
        .fontSize(14)
        .margin({ bottom: 8 })
      Text(`心跳：${AppConfig.current.heartbeatIntervalMs} ms × ${AppConfig.current.heartbeatMissLimit}`)
        .fontSize(14)
        .margin({ bottom: 8 })
      Text(`短报文上限：${AppConfig.current.smsMaxBytes} 字节`)
        .fontSize(14)
        .margin({ bottom: 8 })
      Text(`号码规则：${AppConfig.current.numberPattern}`)
        .fontSize(14)
        .margin({ bottom: 8 })
      Text(`本地超时 ${AppConfig.current.timeoutLocalMs} ms，重试 ${AppConfig.current.retryLocal}`)
        .fontSize(14)
        .margin({ bottom: 8 })
      Text('设置项编辑与通道切换界面留给后续阶段，数值已集中在 config。')
        .fontSize(14)
    }
    .width('100%')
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
