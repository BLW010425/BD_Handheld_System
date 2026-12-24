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
      Text('设备')
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ bottom: 8 })
      Column() {
        this.infoRow('型号与版本', '同步后显示')
        this.line()
        this.infoRow('连接', this.deviceOnline ? '在线' : '未连接')
        this.line()
        Row() {
          Text('刷新状态')
            .fontSize(16)
            .fontColor(this.deviceOnline ? UiTokens.accent : UiTokens.muted)
            .layoutWeight(1)
        }
        .width('100%')
        .height(48)
        .padding({ left: 14, right: 14 })
        .onClick(() => {
          if (!DeviceService.isOnline()) {
            StateCenter.setHint('设备未连接，请等待重新连接');
            return;
          }
          StateCenter.setHint('阶段 2 骨架：设备状态同步尚未纳入本阶段');
        })
      }
      .width('100%')
      .backgroundColor(UiTokens.panel)
      .borderRadius(UiTokens.radius)
      Text('控制')
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ top: 20, bottom: 8 })
      Column() {
        this.infoRow('开关与参数', '按设备返回的编号显示')
        this.line()
        this.infoRow('故障', '无故障')
      }
      .width('100%')
      .backgroundColor(UiTokens.panel)
      .borderRadius(UiTokens.radius)
      Text(this.deviceOnline ? '刷新会读取设备状态。完整同步留给后续阶段。' : '设备未连接，请等待重新连接')
        .fontSize(13)
        .fontColor(UiTokens.muted)
        .width('100%')
        .margin({ top: 12 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  infoRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(16)
        .fontColor(UiTokens.text)
        .layoutWeight(1)
      Text(value)
        .fontSize(15)
        .fontColor(UiTokens.muted)
    }
    .width('100%')
    .height(48)
    .padding({ left: 14, right: 14 })
  }

  @Builder
  line() {
    Column()
      .width('100%')
      .height(1)
      .backgroundColor(UiTokens.line)
      .margin({ left: 14 })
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
