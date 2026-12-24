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
      Row() {
        Text('会话')
          .fontSize(13)
          .fontColor(UiTokens.muted)
          .layoutWeight(1)
        Text('新建')
          .fontSize(16)
          .fontColor(UiTokens.accent)
          .onClick(() => {
            router.pushUrl({ url: 'pages/MessageDetailPage' });
          })
      }
      .width('100%')
      .margin({ bottom: 12 })
      if (this.items.length === 0) {
        Column() {
          Text('暂无短报文')
            .fontSize(17)
            .fontColor(UiTokens.text)
          Text('点新建，进入编辑页发送。')
            .fontSize(13)
            .fontColor(UiTokens.muted)
            .margin({ top: 8 })
            .textAlign(TextAlign.Center)
        }
        .width('100%')
        .padding({ top: 48, bottom: 48, left: 16, right: 16 })
        .alignItems(HorizontalAlign.Center)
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
