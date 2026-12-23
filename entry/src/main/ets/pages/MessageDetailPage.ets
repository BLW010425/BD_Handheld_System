import { AppConfig } from '../config/AppConfig';
import { ByteUtils } from '../common/ByteUtils';
import { PageScaffold } from '../component/PageScaffold';
import { SmsService } from '../service/SmsService';
import { StateCenter } from '../service/StateCenter';

@Entry
@Component
struct MessageDetailPage {
  @State numberText: string = '';
  @State bodyText: string = '';

  @Builder
  body() {
    Column() {
      TextInput({ placeholder: '对端号码', text: this.numberText })
        .margin({ bottom: 12 })
        .onChange((value: string) => {
          this.numberText = value;
        })
      TextArea({ placeholder: '短报文内容', text: this.bodyText })
        .margin({ bottom: 12 })
        .onChange((value: string) => {
          this.bodyText = value;
        })
      Text(`已用 ${ByteUtils.utf8ByteLength(this.bodyText)} / ${AppConfig.current.smsMaxBytes} 字节`)
        .fontSize(14)
        .margin({ bottom: 12 })
      Button('发送')
        .width('80%')
        .onClick(() => {
          const hint: string = SmsService.validate(this.numberText, this.bodyText);
          if (hint.length > 0) {
            StateCenter.setHint(hint);
            return;
          }
          StateCenter.setHint('阶段 2 骨架：短报文发送业务尚未接通');
        })
    }
    .width('100%')
  }

  build() {
    Stack() {
      PageScaffold({
        title: '短报文详情',
        showBack: true
      }) {
        this.body()
      }
    }
    .width('100%')
    .height('100%')
  }
}
