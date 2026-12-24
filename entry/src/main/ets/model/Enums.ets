/** 四组业务状态，对应 A1-02。禁止用页面局部变量代替。 */

export class DevicePhase {
  static readonly DISCONNECTED: string = 'DEV_DISCONNECTED';
  static readonly CONNECTING: string = 'DEV_CONNECTING';
  static readonly ONLINE: string = 'DEV_ONLINE';
}

export class SatState {
  static readonly UNREGISTERED: string = 'SAT_UNREGISTERED';
  static readonly REGISTERING: string = 'SAT_REGISTERING';
  static readonly REGISTERED: string = 'SAT_REGISTERED';
  static readonly LOST: string = 'SAT_LOST';
}

export class CallState {
  static readonly IDLE: string = 'CALL_IDLE';
  static readonly DIALING: string = 'CALL_DIALING';
  static readonly RINGING_OUT: string = 'CALL_RINGING_OUT';
  static readonly INCOMING: string = 'CALL_INCOMING';
  static readonly ACTIVE: string = 'CALL_ACTIVE';
  static readonly ENDING: string = 'CALL_ENDING';
}

export class SmsSendState {
  static readonly IDLE: string = 'SMS_IDLE';
  static readonly SENDING: string = 'SMS_SENDING';
  static readonly SENT: string = 'SMS_SENT';
  static readonly FAILED: string = 'SMS_FAILED';
}

export class SmsRecordStatus {
  static readonly SENDING: string = 'sending';
  static readonly SUBMITTED: string = 'submitted';
  static readonly SENT: string = 'sent';
  static readonly FAILED: string = 'failed';
  static readonly RECEIVED: string = 'received';
}

export class CallDirection {
  static readonly OUT: string = 'out';
  static readonly IN: string = 'in';
}

export class CallResult {
  static readonly COMPLETED: string = 'completed';
  static readonly MISSED: string = 'missed';
  static readonly REJECTED: string = 'rejected';
  static readonly CANCELLED: string = 'cancelled';
  static readonly FAILED: string = 'failed';
  static readonly INTERRUPTED: string = 'interrupted';
}
