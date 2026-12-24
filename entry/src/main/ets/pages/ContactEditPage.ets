import { PageScaffold } from '../component/PageScaffold';
import { UiTokens } from '../component/UiTokens';
import { StateCenter } from '../service/StateCenter';

@Entry
@Component
struct ContactEditPage {
  @State nameText: string = '';
  @State numberText: string = '';

  @Builder
  body() {
    Column() {
      Text('姓名')
        .fontSize(14)
        .fontColor(UiTokens.muted)
        .width('100%')
      TextInput({ placeholder: '请输入姓名', text: this.nameText })
        .width('100%')
        .height(44)
        .fontSize(16)
        .fontColor(UiTokens.text)
        .backgroundColor(UiTokens.panel)
        .margin({ top: 6, bottom: 16 })
        .onChange((value: string) => {
          this.nameText = value;
        })
      Text('号码')
        .fontSize(14)
        .fontColor(UiTokens.muted)
        .width('100%')
      TextInput({ placeholder: '请输入号码', text: this.numberText })
        .width('100%')
        .height(44)
        .fontSize(16)
        .fontColor(UiTokens.text)
        .backgroundColor(UiTokens.panel)
        .margin({ top: 6, bottom: 8 })
        .onChange((value: string) => {
          this.numberText = value;
        })
      Text(this.formHint())
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ bottom: 16 })
      Button('保存')
        .width('100%')
        .height(UiTokens.actionHeight)
        .fontSize(16)
        .backgroundColor(UiTokens.accent)
        .fontColor(UiTokens.accentText)
        .onClick(() => {
          StateCenter.setHint('阶段 2 骨架：联系人写入尚未接通完整仓库');
        })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  private formHint(): string {
    if (this.nameText.length === 0) {
      return '姓名不能为空';
    }
    if (this.numberText.length === 0) {
      return '请输入号码';
    }
    return '保存时将校验号码格式。完整仓库写入留给后续阶段。';
  }

  build() {
    Stack() {
      PageScaffold({
        title: '联系人编辑',
        showBack: true
      }) {
        this.body()
      }
    }
    .width('100%')
    .height('100%')
  }
}
