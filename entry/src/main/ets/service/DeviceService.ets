import { RequestResult } from '../model/ProtocolFrame';
import { PayloadCodec } from '../protocol/PayloadCodec';
import { ProtocolConstants } from '../protocol/ProtocolConstants';
import { LinkSession } from './LinkSession';
import { StateCenter } from './StateCenter';

/**
 * 设备服务骨架。页面经本服务访问链路，不直接调用 transport。
 * 完整开关/参数/快照业务留给后续阶段。
 */
export class DeviceService {
  static async retryConnect(): Promise<void> {
    await LinkSession.shared().start();
  }

  static isOnline(): boolean {
    return StateCenter.snapshot().deviceOnline;
  }

  static async queryInfo(): Promise<RequestResult> {
    return LinkSession.shared().getQueue().enqueue(ProtocolConstants.CMD_DEV_QUERY_INFO, PayloadCodec.emptyBody());
  }

  static async queryStatus(): Promise<RequestResult> {
    return LinkSession.shared().getQueue().enqueue(ProtocolConstants.CMD_DEV_QUERY_STATUS, PayloadCodec.emptyBody());
  }

  static async setSwitch(switchId: number, value: number): Promise<RequestResult> {
    return LinkSession.shared().getQueue().enqueue(
      ProtocolConstants.CMD_DEV_SWITCH_SET, PayloadCodec.switchSet(switchId, value));
  }
}
