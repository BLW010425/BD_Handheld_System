import { router } from '@kit.ArkUI';
import { PageScaffold } from '../component/PageScaffold';
import { UiTokens } from '../component/UiTokens';
import { SmsRecord } from '../model/SmsRecord';
import { SmsRepository } from '../repository/SmsRepository';

@Entry
@Component
struct MessagePage {
  @State items: SmsRecord[] = [];

  aboutToAppear(): void {
    this.items = SmsRepository.list();
  }

  @Builder
  body() {
    Column() {
      Button('编辑并发送')
        .width('100%')
        .height(UiTokens.actionHeight)
        .fontSize(16)
        .backgroundColor(UiTokens.accent)
        .fontColor(UiTokens.accentText)
        .margin({ bottom: 16 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/MessageDetailPage' });
        })
      if (this.items.length === 0) {
        Column() {
          Text('暂无短报文会话')
            .fontSize(18)
            .fontColor(UiTokens.text)
          Text('列表按号码分组的完整展示留给后续阶段。可先进入编辑页查看发送区。')
            .fontSize(14)
            .fontColor(UiTokens.muted)
            .margin({ top: 8 })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(UiTokens.panel)
        .borderRadius(UiTokens.radius)
        .alignItems(HorizontalAlign.Start)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Stack() {
      PageScaffold({
        title: '短报文',
        showBack: true
      }) {
        this.body()
      }
    }
    .width('100%')
    .height('100%')
  }
}
