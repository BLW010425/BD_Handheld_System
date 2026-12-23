import { router } from '@kit.ArkUI';
import { PageScaffold } from '../component/PageScaffold';
import { Contact } from '../model/Contact';
import { ContactRepository } from '../repository/ContactRepository';

@Entry
@Component
struct ContactPage {
  @State items: Contact[] = [];

  aboutToAppear(): void {
    this.items = ContactRepository.list();
  }

  @Builder
  body() {
    Column() {
      Button('新增联系人')
        .width('80%')
        .margin({ bottom: 12 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/ContactEditPage' });
        })
      if (this.items.length === 0) {
        Text('暂无联系人。本地库骨架，完整持久化不在本阶段。')
          .fontSize(14)
      }
      Button('打开短报文页')
        .width('80%')
        .margin({ top: 12 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/MessagePage' });
        })
      Button('打开拨号页')
        .width('80%')
        .margin({ top: 12 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/DialPage' });
        })
    }
    .width('100%')
  }

  build() {
    Stack() {
      PageScaffold({
        title: '联系人',
        showBack: true
      }) {
        this.body()
      }
    }
    .width('100%')
    .height('100%')
  }
}
