import { PageScaffold } from '../component/PageScaffold';
import { DeviceService } from '../service/DeviceService';
import { StateCenter } from '../service/StateCenter';

@Entry
@Component
struct DevicePage {
  @Builder
  body() {
    Column() {
      Text('设备信息、开关与参数将按查询结果渲染。当前为骨架。')
        .fontSize(14)
        .margin({ bottom: 12 })
      Text('故障：无故障（骨架占位）')
        .fontSize(14)
        .margin({ bottom: 12 })
      Button('刷新设备状态')
        .width('80%')
        .onClick(() => {
          if (!DeviceService.isOnline()) {
            StateCenter.setHint('设备未连接');
            return;
          }
          StateCenter.setHint('阶段 2 骨架：设备状态同步尚未纳入本阶段');
        })
    }
    .width('100%')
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
