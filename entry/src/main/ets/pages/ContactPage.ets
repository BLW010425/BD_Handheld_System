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
      Button('新增联系人')
        .width('100%')
        .height(UiTokens.actionHeight)
        .fontSize(16)
        .backgroundColor(UiTokens.accent)
        .fontColor(UiTokens.accentText)
        .margin({ bottom: 16 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/ContactEditPage' });
        })
      if (this.items.length === 0) {
        Column() {
          Text('暂无联系人')
            .fontSize(18)
            .fontColor(UiTokens.text)
          Text('新增后可在此查看。完整本地库留给后续阶段。设备离线时仍可维护联系人。')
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
