import { PageScaffold } from '../component/PageScaffold';
import { UiTokens } from '../component/UiTokens';
import { GlobalUiState } from '../model/GlobalUiState';
import { DeviceService } from '../service/DeviceService';
import { StateCenter, StateListener } from '../service/StateCenter';

@Entry
@Component
struct DevicePage {
  @State deviceOnline: boolean = false;
  private listener: StateListener | null = null;

  aboutToAppear(): void {
    const listener: StateListener = (state: GlobalUiState) => {
      this.deviceOnline = state.deviceOnline;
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
      this.section('设备信息', '型号、版本将在状态同步后按查询结果渲染。当前为骨架。')
      this.section('开关与参数', '按设备返回的编号列表显示。无显示名时显示编号。当前没有可操作项。')
      this.section('故障', '无故障')
      Button('刷新设备状态')
        .width('100%')
        .height(UiTokens.actionHeight)
        .fontSize(16)
        .margin({ top: 8 })
        .backgroundColor(this.deviceOnline ? UiTokens.accent : UiTokens.panelAlt)
        .fontColor(UiTokens.accentText)
        .opacity(this.deviceOnline ? 1 : 0.55)
        .onClick(() => {
          if (!DeviceService.isOnline()) {
            StateCenter.setHint('设备未连接，请等待重新连接');
            return;
          }
          StateCenter.setHint('阶段 2 骨架：设备状态同步尚未纳入本阶段');
        })
      Text(this.deviceOnline ? '刷新会读取设备状态。完整同步留给后续阶段。' : '设备未连接，请等待重新连接')
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ top: 8 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  section(title: string, detail: string) {
    Column() {
      Text(title)
        .fontSize(16)
        .fontColor(UiTokens.text)
        .width('100%')
      Text(detail)
        .fontSize(14)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ top: 6 })
    }
    .width('100%')
    .padding(14)
    .margin({ bottom: 12 })
    .backgroundColor(UiTokens.panel)
    .borderRadius(UiTokens.radius)
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Stack() {
      PageScaffold({
        title: '设备控制',
        showBack: true
      }) {
        this.body()
      }
    }
    .width('100%')
    .height('100%')
  }
}
