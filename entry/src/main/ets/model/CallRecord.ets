/** 通话记录，字段见 A1-04 第 2 章。 */
export class CallRecord {
  id: string = '';
  callId: number = 0;
  number: string = '';
  nameSnapshot: string = '';
  direction: string = 'out';
  startedAt: number = 0;
  connectedAt: number = 0;
  endedAt: number = 0;
  durationS: number = 0;
  result: string = 'failed';
  failCode: number = 0;
}
