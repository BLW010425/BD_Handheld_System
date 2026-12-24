import { AppConfig } from '../config/AppConfig';
import { Logger } from '../common/Logger';
import { ITransport } from './ITransport';
import { SimTransport } from './SimTransport';
import { UsbCdcTransport } from './UsbCdcTransport';

/**
 * 全工程唯一传输入口。按 channelMode 返回实现。
 * 当前默认 SimTransport。切换通道只改本工厂与配置，业务层不直接 new 传输类。
 */
export class TransportFactory {
  private static instance: ITransport | null = null;

  static getTransport(): ITransport {
    if (TransportFactory.instance === null) {
      TransportFactory.instance = TransportFactory.create();
    }
    return TransportFactory.instance;
  }

  static create(): ITransport {
    if (AppConfig.current.channelMode === 'device') {
      Logger.info('TransportFactory', 'channel=device, UsbCdcTransport');
      return new UsbCdcTransport();
    }
    Logger.info('TransportFactory', 'channel=simulator, SimTransport');
    return new SimTransport();
  }

  /** 通道切换后丢弃旧实例。阶段 3 设置页调用。 */
  static reset(): void {
    TransportFactory.instance = null;
  }
}
