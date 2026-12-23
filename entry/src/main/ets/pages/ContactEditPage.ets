import { PageScaffold } from '../component/PageScaffold';
import { StateCenter } from '../service/StateCenter';

@Entry
@Component
struct ContactEditPage {
  @State nameText: string = '';
  @State numberText: string = '';

  @Builder
  body() {
    Column() {
      TextInput({ placeholder: '姓名', text: this.nameText })
        .margin({ bottom: 12 })
        .onChange((value: string) => {
          this.nameText = value;
        })
      TextInput({ placeholder: '号码', text: this.numberText })
        .margin({ bottom: 12 })
        .onChange((value: string) => {
          this.numberText = value;
        })
      Button('保存')
        .width('80%')
        .onClick(() => {
          StateCenter.setHint('阶段 2 骨架：联系人写入尚未接通完整仓库');
        })
    }
    .width('100%')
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
