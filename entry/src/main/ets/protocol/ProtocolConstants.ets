/** V1.0 协议常量，取值全部来自 A1-03，不发明命令码或失败码。 */
export class ProtocolConstants {
  static readonly MAGIC0: number = 0xA5;
  static readonly MAGIC1: number = 0x5A;
  static readonly VERSION: number = 0x01;
  static readonly DEV_ADDR: number = 0x01;

  static readonly HEADER_LENGTH: number = 9;
  static readonly CRC_LENGTH: number = 2;
  static readonly MIN_FRAME_LENGTH: number = 11;
  static readonly MAX_PAYLOAD_LENGTH: number = 1536;
  static readonly MAX_FRAME_LENGTH: number = 1547;

  static readonly MSG_REQUEST: number = 0x01;
  static readonly MSG_RESPONSE: number = 0x02;
  static readonly MSG_REPORT: number = 0x03;
  static readonly MSG_HEARTBEAT: number = 0x04;

  static readonly ROLE_HANDHELD: number = 0x01;
  static readonly ROLE_CORE: number = 0x02;

  static readonly CMD_DEV_QUERY_INFO: number = 0x01;
  static readonly CMD_DEV_QUERY_STATUS: number = 0x02;
  static readonly CMD_DEV_SWITCH_SET: number = 0x03;
  static readonly CMD_DEV_PARAM_SET: number = 0x04;
  static readonly CMD_CALL_START: number = 0x10;
  static readonly CMD_CALL_ANSWER: number = 0x11;
  static readonly CMD_CALL_HANGUP: number = 0x12;
  static readonly CMD_CALL_REJECT: number = 0x13;
  static readonly CMD_SMS_SEND: number = 0x20;

  static readonly EVT_INCOMING_CALL: number = 0x81;
  static readonly EVT_CALL_STATE: number = 0x82;
  static readonly EVT_SMS_RECEIVED: number = 0x83;
  static readonly EVT_SMS_REPORT: number = 0x84;
  static readonly EVT_SAT_STATE: number = 0x85;
  static readonly EVT_SIGNAL: number = 0x86;
  static readonly EVT_DEV_STATE: number = 0x87;
  static readonly EVT_HEARTBEAT_RESERVED: number = 0x88;

  static readonly FAIL_OK: number = 0x0000;
  static readonly FAIL_UNREGISTERED: number = 0x0001;
  static readonly FAIL_PEER_BUSY: number = 0x0002;
  static readonly FAIL_BUSY_LINE: number = 0x0003;
  static readonly FAIL_LINK_TIMEOUT: number = 0x0004;
  static readonly FAIL_REJECTED: number = 0x0005;
  static readonly FAIL_CHECKSUM: number = 0x0006;
  static readonly FAIL_PARAM_INVALID: number = 0x0007;
  static readonly FAIL_DEVICE_BUSY: number = 0x0008;
  static readonly FAIL_UNSUPPORTED: number = 0x0009;
  static readonly FAIL_LINK_NOT_READY: number = 0x000A;
  static readonly FAIL_STATE_NOT_ALLOWED: number = 0x000B;
  static readonly FAIL_NUMBER_INVALID: number = 0x000C;
  static readonly FAIL_FAULT_REJECT: number = 0x000D;
  static readonly FAIL_DEVICE_OFFLINE: number = 0x000E;
  static readonly FAIL_INTERNAL: number = 0x000F;
  static readonly FAIL_VERSION_MISMATCH: number = 0x0010;
  static readonly FAIL_ADDR_INVALID: number = 0x0011;
  static readonly FAIL_SMS_TOO_LONG: number = 0x0012;

  static readonly RESULT_OK: number = 0x00;
  static readonly RESULT_FAIL: number = 0x01;

  static readonly DUPLICATE_WINDOW: number = 16;
  static readonly SEQ_MIN: number = 0x0001;
  static readonly SEQ_MAX: number = 0xFFFF;

  static isQueryCmd(cmd: number): boolean {
    return cmd === ProtocolConstants.CMD_DEV_QUERY_INFO || cmd === ProtocolConstants.CMD_DEV_QUERY_STATUS;
  }

  static isKnownCmd(cmd: number): boolean {
    return cmd === ProtocolConstants.CMD_DEV_QUERY_INFO
      || cmd === ProtocolConstants.CMD_DEV_QUERY_STATUS
      || cmd === ProtocolConstants.CMD_DEV_SWITCH_SET
      || cmd === ProtocolConstants.CMD_DEV_PARAM_SET
      || cmd === ProtocolConstants.CMD_CALL_START
      || cmd === ProtocolConstants.CMD_CALL_ANSWER
      || cmd === ProtocolConstants.CMD_CALL_HANGUP
      || cmd === ProtocolConstants.CMD_CALL_REJECT
      || cmd === ProtocolConstants.CMD_SMS_SEND;
  }
}
