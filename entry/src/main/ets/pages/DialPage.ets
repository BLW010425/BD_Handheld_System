import { PageScaffold } from '../component/PageScaffold';
import { CallService } from '../service/CallService';
import { StateCenter } from '../service/StateCenter';

@Entry
@Component
struct DialPage {
  @State numberText: string = '';

  @Builder
  body() {
    Column() {
      Text(this.numberText.length > 0 ? this.numberText : '请输入号码')
        .fontSize(24)
        .margin({ bottom: 12 })
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
        this.dialKey('1')
        this.dialKey('2')
        this.dialKey('3')
        this.dialKey('4')
        this.dialKey('5')
        this.dialKey('6')
        this.dialKey('7')
        this.dialKey('8')
        this.dialKey('9')
        this.dialKey('+')
        this.dialKey('0')
        Button('删除')
          .width(90)
          .margin(6)
          .onClick(() => {
            if (this.numberText.length > 0) {
              this.numberText = this.numberText.substring(0, this.numberText.length - 1);
            }
          })
      }
      Button('呼叫')
        .width('80%')
        .margin({ top: 16 })
        .onClick(() => {
          const hint: string = CallService.validateNumber(this.numberText);
          if (hint.length > 0) {
            StateCenter.setHint(hint);
            return;
          }
          StateCenter.setHint('阶段 2 骨架：呼叫业务尚未接通');
        })
      Text('最近通话：暂无（骨架）')
        .fontSize(14)
        .margin({ top: 16 })
    }
    .width('100%')
  }

  @Builder
  dialKey(label: string) {
    Button(label)
      .width(90)
      .margin(6)
      .onClick(() => {
        this.numberText = this.numberText + label;
      })
  }

  build() {
    Stack() {
      PageScaffold({
        title: '拨号',
        showBack: true
      }) {
        this.body()
      }
    }
    .width('100%')
    .height('100%')
  }
}
