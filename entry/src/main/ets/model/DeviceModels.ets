/** 设备信息与状态快照，见 A1-04 第 4 章。 */

export class ParamDescriptor {
  paramId: number = 0;
  valueType: number = 0;
  writable: boolean = false;
}

export class DeviceInfo {
  model: string = '';
  fwVer: string = '';
  protoVer: number = 0;
  switchIds: number[] = [];
  params: ParamDescriptor[] = [];
}

export class DeviceSnapshot {
  online: boolean = false;
  satState: number = 0;
  signalRaw: number = 0xFF;
  callState: number = 0;
  callDir: number = 0;
  callId: number = 0;
  peerNumber: string = '';
  faultCode: number = 0;
  syncedAt: number = 0;
}
