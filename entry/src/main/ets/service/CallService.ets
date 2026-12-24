import { NumberRules } from '../common/NumberRules';
import { RequestResult } from '../model/ProtocolFrame';
import { FailCodeText } from '../protocol/FailCodeText';
import { PayloadCodec } from '../protocol/PayloadCodec';
import { ProtocolConstants } from '../protocol/ProtocolConstants';
import { LinkSession } from './LinkSession';
import { StateCenter } from './StateCenter';

/**
 * 通话服务骨架。完整呼出/来电/挂断状态机不在阶段 2 实现。
 */
export class CallService {
  static validateNumber(number: string): string {
    if (!NumberRules.isValid(number)) {
      return FailCodeText.message(ProtocolConstants.FAIL_NUMBER_INVALID);
    }
    return '';
  }

  static async startCall(number: string): Promise<RequestResult> {
    const hint = CallService.validateNumber(number);
    const result = new RequestResult();
    if (hint.length > 0) {
      result.ok = false;
      result.failCode = ProtocolConstants.FAIL_NUMBER_INVALID;
      StateCenter.setHint(hint);
      return result;
    }
    if (!StateCenter.snapshot().deviceOnline) {
      result.ok = false;
      result.failCode = ProtocolConstants.FAIL_DEVICE_OFFLINE;
      StateCenter.setHint('设备未连接');
      return result;
    }
    return LinkSession.shared().getQueue().enqueue(ProtocolConstants.CMD_CALL_START, PayloadCodec.callStart(number));
  }
}
