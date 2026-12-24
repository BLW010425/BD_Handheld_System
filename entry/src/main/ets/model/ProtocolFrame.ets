/** 一帧手薄-核心板消息，布局见 A1-03 第 2 章。 */
export class ProtocolFrame {
  version: number = 0x01;
  devAddr: number = 0x01;
  msgType: number = 0;
  seq: number = 0;
  payload: Uint8Array = new Uint8Array(0);
}

export class RequestResult {
  ok: boolean = false;
  failCode: number = 0;
  cmd: number = 0;
  seq: number = 0;
  body: Uint8Array = new Uint8Array(0);
}
