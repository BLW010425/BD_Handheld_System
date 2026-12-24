import { router } from '@kit.ArkUI';
import { CallState } from '../model/Enums';
import { GlobalUiState } from '../model/GlobalUiState';
import { StateCenter, StateListener } from '../service/StateCenter';
import { ErrorBanner } from './ErrorBanner';
import { IncomingCallOverlay } from './IncomingCallOverlay';
import { StatusBar } from './StatusBar';

/**
 * 页面公共骨架：状态区 + 返回 + 来电浮层占位。
 * 本组件与 pages 一样，禁止 import transport。
 */
@Component
export struct PageScaffold {
  @Prop title: string = '';
  @Prop showBack: boolean = true;
  @BuilderParam content: () => void = this.emptyContent;

  @Builder
  emptyContent() {
    Column() {
    }
  }
  @State ui: GlobalUiState = new GlobalUiState();
  private listener: StateListener | null = null;

  aboutToAppear(): void {
    const listener: StateListener = (state: GlobalUiState) => {
      this.ui = state;
    };
    this.listener = listener;
    StateCenter.subscribe(listener);
  }

  aboutToDisappear(): void {
    if (this.listener !== null) {
      StateCenter.unsubscribe(this.listener);
    }
  }

  build() {
    Stack() {
      Column() {
        StatusBar({
          devicePhase: this.ui.devicePhase,
          satState: this.ui.satState,
          signalRaw: this.ui.signalRaw,
          callState: this.ui.callState,
          deviceOnline: this.ui.deviceOnline
        })
        Row() {
          if (this.showBack) {
            Button('返回')
              .onClick(() => {
                router.back();
              })
          }
          Text(this.title)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .margin({ left: 12 })
        }
        .width('100%')
        .padding(12)
        ErrorBanner({ message: this.ui.lastHint })
        Column() {
          this.content();
        }
        .layoutWeight(1)
        .width('100%')
        .padding({ left: 12, right: 12, bottom: 12 })
      }
      .width('100%')
      .height('100%')
      if (this.ui.callState === CallState.INCOMING) {
        IncomingCallOverlay({
          callState: this.ui.callState,
          peer: this.ui.callPeer
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}
