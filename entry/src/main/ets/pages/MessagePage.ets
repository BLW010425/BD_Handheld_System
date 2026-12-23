import { router } from '@kit.ArkUI';
import { PageScaffold } from '../component/PageScaffold';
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
      if (this.items.length === 0) {
        Text('暂无短报文会话。列表骨架，完整收发不在本阶段。')
          .fontSize(14)
          .margin({ bottom: 12 })
      }
      Button('编辑并发送')
        .width('80%')
        .onClick(() => {
          router.pushUrl({ url: 'pages/MessageDetailPage' });
        })
    }
    .width('100%')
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
