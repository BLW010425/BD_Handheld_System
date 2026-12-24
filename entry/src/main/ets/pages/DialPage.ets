import { AppConfig } from '../config/AppConfig';
import { UiClickGuard } from '../common/UiClickGuard';
import { PageScaffold } from '../component/PageScaffold';
import { UiTokens } from '../component/UiTokens';
import { SatState } from '../model/Enums';
import { GlobalUiState } from '../model/GlobalUiState';
import { CallService } from '../service/CallService';
import { StateCenter, StateListener } from '../service/StateCenter';

@Entry
@Component
struct DialPage {
  @State numberText: string = '';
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
      Text(this.numberText.length > 0 ? this.numberText : '请输入号码')
        .fontSize(32)
        .fontColor(this.numberText.length > 0 ? UiTokens.text : UiTokens.muted)
        .width('100%')
        .textAlign(TextAlign.Center)
        .padding({ top: 12, bottom: 20 })
      this.keyRow('1', '2', '3')
      this.keyRow('4', '5', '6')
      this.keyRow('7', '8', '9')
      this.keyRow('+', '0', '删除')
      Column() {
        Text('呼叫')
          .fontSize(16)
          .fontColor(UiTokens.accentText)
      }
      .width(72)
      .height(72)
      .borderRadius(36)
      .backgroundColor(this.canCall() ? UiTokens.ok : UiTokens.panelAlt)
      .justifyContent(FlexAlign.Center)
      .opacity(this.canCall() ? 1 : 0.55)
      .margin({ top: 20 })
      .onClick(() => {
        this.onCall();
      })
      Text(this.callHint())
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
        .textAlign(TextAlign.Center)
        .margin({ top: 12 })
      Column() {
        Text('最近通话')
          .fontSize(15)
          .fontColor(UiTokens.text)
          .width('100%')
        Text('暂无记录。完整通话列表留给后续阶段。')
          .fontSize(13)
          .fontColor(UiTokens.muted)
          .width('100%')
          .margin({ top: 6 })
      }
      .width('100%')
      .padding(14)
      .margin({ top: 24 })
      .backgroundColor(UiTokens.panel)
      .borderRadius(UiTokens.radius)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  keyRow(a: string, b: string, c: string) {
    Row() {
      this.dialKey(a)
      this.dialKey(b)
      this.dialKey(c)
    }
    .width('100%')
    .justifyContent(FlexAlign.SpaceEvenly)
    .margin({ bottom: 12 })
  }

  @Builder
  dialKey(label: string) {
    Column() {
      Text(label)
        .fontSize(label === '删除' ? 16 : 24)
        .fontColor(UiTokens.text)
    }
    .width(UiTokens.keySize)
    .height(UiTokens.keySize)
    .borderRadius(34)
    .backgroundColor(UiTokens.key)
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.onKey(label);
    })
  }

  private onKey(label: string): void {
    if (label === '删除') {
      if (this.numberText.length > 0) {
        this.numberText = this.numberText.substring(0, this.numberText.length - 1);
      }
      return;
    }
    const next: string = this.numberText + label;
    const digits: string = next.charAt(0) === '+' ? next.substring(1) : next;
    if (digits.length > AppConfig.current.numberMaxLen) {
      StateCenter.setHint('号码已达长度上限，请修改号码');
      return;
    }
    this.numberText = next;
  }

  private canCall(): boolean {
    return this.deviceOnline && this.satState === SatState.REGISTERED;
  }

  private callHint(): string {
    if (!this.deviceOnline) {
      return '设备未连接，请等待重新连接';
    }
    if (this.satState === SatState.UNREGISTERED) {
      return '卫星网络未注册，请等待注册完成';
    }
    if (this.satState !== SatState.REGISTERED) {
      return '卫星链路未就绪，请等待卫星状态恢复';
    }
    return '呼叫前会校验号码。完整呼叫业务尚未接通。';
  }

  private onCall(): void {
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
    const hint: string = CallService.validateNumber(this.numberText);
    if (hint.length > 0) {
      StateCenter.setHint(`${hint}，请修改号码`);
      return;
    }
    StateCenter.setHint('阶段 2 骨架：呼叫业务尚未接通');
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
