import { router } from '@kit.ArkUI';
import { CallState } from '../model/Enums';
import { GlobalUiState } from '../model/GlobalUiState';
import { StateCenter, StateListener } from '../service/StateCenter';
import { ErrorBanner } from './ErrorBanner';
import { IncomingCallOverlay } from './IncomingCallOverlay';
import { StatusBar } from './StatusBar';
import { UiTokens } from './UiTokens';

/**
 * 页面公共骨架：系统状态栏 + 应用导航栏 + 来电浮层。
 * 主界面用 desktop 模式，不显示应用标题栏。
 * 本组件与 pages 一样，禁止 import transport。
 */
@Component
export struct PageScaffold {
  @Prop title: string = '';
  @Prop showBack: boolean = true;
  @Prop desktop: boolean = false;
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
          deviceOnline: this.ui.deviceOnline,
          showSystemEntries: this.desktop
        })
        if (!this.desktop) {
          Row() {
            if (this.showBack) {
              Text('返回')
                .fontSize(16)
                .fontColor(UiTokens.accent)
                .width(56)
                .onClick(() => {
                  router.back();
                })
            } else {
              Text('')
                .width(56)
            }
            Text(this.title)
              .fontSize(17)
              .fontWeight(FontWeight.Medium)
              .fontColor(UiTokens.text)
              .layoutWeight(1)
              .textAlign(TextAlign.Center)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text('')
              .width(56)
          }
          .width('100%')
          .height(UiTokens.navHeight)
          .padding({ left: 8, right: 8 })
          .backgroundColor(UiTokens.navBar)
        }
        ErrorBanner({ message: this.ui.lastHint })
        if (this.desktop) {
          Column() {
            this.content();
          }
          .layoutWeight(1)
          .width('100%')
        } else {
          Scroll() {
            Column() {
              this.content();
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
          }
          .layoutWeight(1)
          .width('100%')
          .scrollBar(BarState.Auto)
          .padding({ left: UiTokens.pagePad, right: UiTokens.pagePad, top: 12, bottom: 20 })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.desktop ? UiTokens.desktopTop : UiTokens.bg)
      if (this.ui.callState === CallState.INCOMING) {
        IncomingCallOverlay({
          callState: this.ui.callState,
          peer: this.ui.callPeer,
          devicePhase: this.ui.devicePhase
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}
