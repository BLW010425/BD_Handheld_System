import { router } from '@kit.ArkUI';
import { PageScaffold } from '../component/PageScaffold';
import { UiTokens } from '../component/UiTokens';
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
      Row() {
        Text('全部联系人')
          .fontSize(13)
          .fontColor(UiTokens.muted)
          .layoutWeight(1)
        Text('新增')
          .fontSize(16)
          .fontColor(UiTokens.accent)
          .onClick(() => {
            router.pushUrl({ url: 'pages/ContactEditPage' });
          })
      }
      .width('100%')
      .margin({ bottom: 12 })
      if (this.items.length === 0) {
        Column() {
          Text('暂无联系人')
            .fontSize(17)
            .fontColor(UiTokens.text)
          Text('点新增后可在此查看。设备离线时仍可维护联系人。')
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
