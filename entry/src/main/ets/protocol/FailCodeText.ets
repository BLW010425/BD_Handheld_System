import { ProtocolConstants } from './ProtocolConstants';

/** 失败码中文文案，与 A1-03 第 6 章、A1-05 第 7 章一致。 */
export class FailCodeText {
  static message(code: number): string {
    if (code === ProtocolConstants.FAIL_OK) {
      return '成功';
    }
    if (code === ProtocolConstants.FAIL_UNREGISTERED) {
      return '卫星网络未注册';
    }
    if (code === ProtocolConstants.FAIL_PEER_BUSY) {
      return '对方忙';
    }
    if (code === ProtocolConstants.FAIL_BUSY_LINE) {
      return '当前忙线';
    }
    if (code === ProtocolConstants.FAIL_LINK_TIMEOUT) {
      return '设备应答超时';
    }
    if (code === ProtocolConstants.FAIL_REJECTED) {
      return '对方已拒绝';
    }
    if (code === ProtocolConstants.FAIL_CHECKSUM) {
      return '数据校验失败';
    }
    if (code === ProtocolConstants.FAIL_PARAM_INVALID) {
      return '参数不正确';
    }
    if (code === ProtocolConstants.FAIL_DEVICE_BUSY) {
      return '设备忙';
    }
    if (code === ProtocolConstants.FAIL_UNSUPPORTED) {
      return '设备不支持该操作';
    }
    if (code === ProtocolConstants.FAIL_LINK_NOT_READY) {
      return '卫星链路未就绪';
    }
    if (code === ProtocolConstants.FAIL_STATE_NOT_ALLOWED) {
      return '当前状态不能执行该操作';
    }
    if (code === ProtocolConstants.FAIL_NUMBER_INVALID) {
      return '号码格式不正确';
    }
    if (code === ProtocolConstants.FAIL_FAULT_REJECT) {
      return '设备故障，操作未执行';
    }
    if (code === ProtocolConstants.FAIL_DEVICE_OFFLINE) {
      return '设备未连接';
    }
    if (code === ProtocolConstants.FAIL_VERSION_MISMATCH) {
      return '设备协议不匹配';
    }
    if (code === ProtocolConstants.FAIL_ADDR_INVALID) {
      return '设备地址无效';
    }
    if (code === ProtocolConstants.FAIL_SMS_TOO_LONG) {
      return '短报文超过长度上限';
    }
    if (code === ProtocolConstants.FAIL_INTERNAL) {
      return '设备处理失败';
    }
    return '设备处理失败';
  }

  static actionHint(code: number): string {
    if (code === ProtocolConstants.FAIL_DEVICE_OFFLINE) {
      return '请等待重新连接';
    }
    if (code === ProtocolConstants.FAIL_UNREGISTERED) {
      return '请等待注册完成';
    }
    if (code === ProtocolConstants.FAIL_LINK_TIMEOUT) {
      return '请检查连接后重试';
    }
    if (code === ProtocolConstants.FAIL_NUMBER_INVALID) {
      return '请修改号码';
    }
    if (code === ProtocolConstants.FAIL_SMS_TOO_LONG) {
      return '请删减内容';
    }
    if (code === ProtocolConstants.FAIL_VERSION_MISMATCH) {
      return '请联系维护';
    }
    return '请按提示处理后重试';
  }
}
