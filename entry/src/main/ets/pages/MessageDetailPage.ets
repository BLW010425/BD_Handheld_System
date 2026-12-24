import { AppConfig } from '../config/AppConfig';
import { ByteUtils } from '../common/ByteUtils';
import { UiClickGuard } from '../common/UiClickGuard';
import { PageScaffold } from '../component/PageScaffold';
import { UiTokens } from '../component/UiTokens';
import { SatState } from '../model/Enums';
import { GlobalUiState } from '../model/GlobalUiState';
import { SmsService } from '../service/SmsService';
import { StateCenter, StateListener } from '../service/StateCenter';

@Entry
@Component
struct MessageDetailPage {
  @State numberText: string = '';
  @State bodyText: string = '';
  @State deviceOnline: boolean = false;
  @State satState: string = SatState.UNREGISTERED;
  private listener: StateListener | null = null;

  aboutToAppear(): void {
    const listener: StateListener = (state: GlobalUiState) => {
      this.deviceOnline = state.deviceOnline;
      this.satState = state.satState;
    };
    this.listener = listener;
    StateCenter.subscribe(listener);
  }

  aboutToDisappear(): void {
    if (this.listener !== null) {
      StateCenter.unsubscribe(this.listener);
    }
  }

  @Builder
  body() {
    Column() {
      Row() {
        Text('收件人')
          .fontSize(16)
          .fontColor(UiTokens.text)
          .width(64)
        TextInput({ placeholder: '请输入对端号码', text: this.numberText })
          .layoutWeight(1)
          .height(48)
          .fontSize(16)
          .fontColor(UiTokens.text)
          .backgroundColor(UiTokens.panel)
          .onChange((value: string) => {
            this.numberText = value;
          })
      }
      .width('100%')
      .padding({ left: 14, right: 8 })
      .backgroundColor(UiTokens.panel)
      .borderRadius(UiTokens.radius)
      TextArea({ placeholder: '请输入短报文内容', text: this.bodyText })
        .width('100%')
        .height(160)
        .fontSize(16)
        .fontColor(UiTokens.text)
        .backgroundColor(UiTokens.panel)
        .borderRadius(UiTokens.radius)
        .margin({ top: 12 })
        .onChange((value: string) => {
          this.bodyText = value;
        })
      Row() {
        Text(`已用 ${ByteUtils.utf8ByteLength(this.bodyText)} / ${AppConfig.current.smsMaxBytes} 字节`)
          .fontSize(13)
          .fontColor(this.overLimit() ? UiTokens.danger : UiTokens.muted)
          .layoutWeight(1)
      }
      .width('100%')
      .margin({ top: 8 })
      Text(this.sendHint())
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ top: 8, bottom: 16 })
      Button('发送')
        .width('100%')
        .height(UiTokens.actionHeight)
        .fontSize(16)
        .backgroundColor(this.canSend() ? UiTokens.accent : UiTokens.panelAlt)
        .fontColor(UiTokens.accentText)
        .borderRadius(UiTokens.radius)
        .opacity(this.canSend() ? 1 : 0.55)
        .onClick(() => {
          this.onSend();
        })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  private overLimit(): boolean {
    return ByteUtils.utf8ByteLength(this.bodyText) > AppConfig.current.smsMaxBytes;
  }

  private canSend(): boolean {
    return this.deviceOnline && this.satState === SatState.REGISTERED && !this.overLimit()
      && this.numberText.length > 0 && this.bodyText.length > 0;
  }

  private sendHint(): string {
    if (!this.deviceOnline) {
      return '设备未连接，请等待重新连接';
    }
    if (this.satState === SatState.UNREGISTERED) {
      return '卫星网络未注册，请等待注册完成';
    }
    if (this.satState !== SatState.REGISTERED) {
      return '卫星链路未就绪，请等待卫星状态恢复';
    }
    if (this.bodyText.length === 0) {
      return '请输入短报文内容';
    }
    if (this.overLimit()) {
      return '短报文超过长度上限，请删减内容';
    }
    if (this.numberText.length === 0) {
      return '请输入对端号码';
    }
    return '发送前会校验号码和长度。完整收发留给后续阶段。';
  }

  private sendFailHint(hint: string): string {
    if (hint === '号码格式不正确') {
      return '号码格式不正确，请修改号码';
    }
    if (hint === '短报文超过长度上限') {
      return '短报文超过长度上限，请删减内容';
    }
    return hint;
  }

  private onSend(): void {
    if (!UiClickGuard.allow()) {
      return;
    }
    if (!this.deviceOnline) {
      StateCenter.setHint('设备未连接，请等待重新连接');
      return;
    }
    if (this.satState === SatState.UNREGISTERED) {
      StateCenter.setHint('卫星网络未注册，请等待注册完成');
      return;
    }
    if (this.satState !== SatState.REGISTERED) {
      StateCenter.setHint('卫星链路未就绪，请等待卫星状态恢复');
      return;
    }
    const hint: string = SmsService.validate(this.numberText, this.bodyText);
    if (hint.length > 0) {
      StateCenter.setHint(this.sendFailHint(hint));
      return;
    }
    StateCenter.setHint('阶段 2 骨架：短报文发送业务尚未接通');
  }

  build() {
    Stack() {
      PageScaffold({
        title: '新短报文',
        showBack: true
      }) {
        this.body()
      }
    }
    .width('100%')
    .height('100%')
  }
}
