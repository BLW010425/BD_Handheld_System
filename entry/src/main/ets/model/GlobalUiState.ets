import { CallState, DevicePhase, SatState, SmsSendState } from './Enums';

/** StateCenter 向页面发布的全局界面状态，见 A1-04 第 7 章。 */
export class GlobalUiState {
  deviceOnline: boolean = false;
  devicePhase: string = DevicePhase.DISCONNECTED;
  satState: string = SatState.UNREGISTERED;
  signalRaw: number = 0xFF;
  callState: string = CallState.IDLE;
  callPeer: string = '';
  unreadCount: number = 0;
  smsSendState: string = SmsSendState.IDLE;
  lastHint: string = '';

  clone(): GlobalUiState {
    const copy = new GlobalUiState();
    copy.deviceOnline = this.deviceOnline;
    copy.devicePhase = this.devicePhase;
    copy.satState = this.satState;
    copy.signalRaw = this.signalRaw;
    copy.callState = this.callState;
    copy.callPeer = this.callPeer;
    copy.unreadCount = this.unreadCount;
    copy.smsSendState = this.smsSendState;
    copy.lastHint = this.lastHint;
    return copy;
  }
}
