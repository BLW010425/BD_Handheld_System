/** 短报文记录，字段见 A1-04 第 3 章。 */
export class SmsRecord {
  id: string = '';
  smsId: number = 0;
  sessionNumber: string = '';
  direction: string = 'out';
  text: string = '';
  createdAt: number = 0;
  status: string = 'sending';
  failCode: number = 0;
  unread: boolean = false;
}
