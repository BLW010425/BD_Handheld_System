import { Logger } from '../common/Logger';
import { CallState, DevicePhase, SatState, SmsSendState } from '../model/Enums';
import { GlobalUiState } from '../model/GlobalUiState';

export type StateListener = (state: GlobalUiState) => void;

/**
 * 全局状态中心骨架。页面只订阅，不各自保存业务状态。
 * 阶段 2 只提供发布/订阅与初始落点，完整状态机在后续阶段接入。
 */
export class StateCenter {
  private static state: GlobalUiState = new GlobalUiState();
  private static listeners: StateListener[] = [];

  static snapshot(): GlobalUiState {
    return StateCenter.state.clone();
  }

  static subscribe(listener: StateListener): void {
    StateCenter.listeners.push(listener);
    listener(StateCenter.snapshot());
  }

  static unsubscribe(listener: StateListener): void {
    const next: StateListener[] = [];
    for (let i = 0; i < StateCenter.listeners.length; i++) {
      if (StateCenter.listeners[i] !== listener) {
        next.push(StateCenter.listeners[i]);
      }
    }
    StateCenter.listeners = next;
  }

  static setDevicePhase(phase: string): void {
    StateCenter.state.devicePhase = phase;
    StateCenter.state.deviceOnline = phase === DevicePhase.ONLINE;
    if (phase !== DevicePhase.ONLINE) {
      StateCenter.state.satState = SatState.UNREGISTERED;
    }
    StateCenter.publish();
  }

  static setSatState(satState: string, signalRaw: number): void {
    StateCenter.state.satState = satState;
    StateCenter.state.signalRaw = signalRaw;
    StateCenter.publish();
  }

  static setCallState(callState: string, peer: string): void {
    StateCenter.state.callState = callState;
    StateCenter.state.callPeer = peer;
    StateCenter.publish();
  }

  static setSmsSendState(smsSendState: string): void {
    StateCenter.state.smsSendState = smsSendState;
    StateCenter.publish();
  }

  static setUnreadCount(count: number): void {
    StateCenter.state.unreadCount = count;
    StateCenter.publish();
  }

  static setHint(hint: string): void {
    StateCenter.state.lastHint = hint;
    StateCenter.publish();
  }

  static resetToBoot(): void {
    StateCenter.state = new GlobalUiState();
    StateCenter.state.devicePhase = DevicePhase.DISCONNECTED;
    StateCenter.state.satState = SatState.UNREGISTERED;
    StateCenter.state.callState = CallState.IDLE;
    StateCenter.state.smsSendState = SmsSendState.IDLE;
    StateCenter.publish();
  }

  private static publish(): void {
    const snap: GlobalUiState = StateCenter.snapshot();
    Logger.info('StateCenter',
      `phase=${snap.devicePhase} sat=${snap.satState} call=${snap.callState} unread=${snap.unreadCount}`);
    for (let i = 0; i < StateCenter.listeners.length; i++) {
      StateCenter.listeners[i](snap);
    }
  }
}
