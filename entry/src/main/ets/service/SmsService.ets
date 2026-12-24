import { ByteUtils } from '../common/ByteUtils';
import { NumberRules } from '../common/NumberRules';
import { AppConfig } from '../config/AppConfig';
import { RequestResult } from '../model/ProtocolFrame';
import { ProtocolConstants } from '../protocol/ProtocolConstants';
import { StateCenter } from './StateCenter';

/**
 * 短报文服务骨架。发送前校验长度上限来自配置。完整收发留给后续阶段。
 */
export class SmsService {
  static validate(number: string, text: string): string {
    if (!NumberRules.isValid(number)) {
      return '号码格式不正确';
    }
    if (text.length === 0) {
      return '请输入短报文内容';
    }
    if (ByteUtils.utf8ByteLength(text) > AppConfig.current.smsMaxBytes) {
      return '短报文超过长度上限';
    }
    return '';
  }

  static async send(_smsId: number, number: string, text: string): Promise<RequestResult> {
    const hint = SmsService.validate(number, text);
    const result = new RequestResult();
    if (hint.length > 0) {
      result.ok = false;
      result.failCode = hint.indexOf('超') >= 0
        ? ProtocolConstants.FAIL_SMS_TOO_LONG
        : ProtocolConstants.FAIL_NUMBER_INVALID;
      StateCenter.setHint(hint);
      return result;
    }
    result.ok = false;
    result.failCode = ProtocolConstants.FAIL_DEVICE_OFFLINE;
    StateCenter.setHint('阶段 2 骨架：短报文发送业务尚未接通');
    return result;
  }
}
