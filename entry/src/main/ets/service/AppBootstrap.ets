import { Logger } from '../common/Logger';
import { ContactRepository } from '../repository/ContactRepository';
import { LogRepository } from '../repository/LogRepository';
import { StateCenter } from './StateCenter';
import { LinkSession } from './LinkSession';

/** 启动时初始化状态中心与仓库骨架，并尝试建立传输连接。 */
export class AppBootstrap {
  private static started: boolean = false;

  static start(): void {
    if (AppBootstrap.started) {
      return;
    }
    AppBootstrap.started = true;
    StateCenter.resetToBoot();
    ContactRepository.ensureReady();
    LogRepository.append('info', 'state', '应用启动，进入主界面');
    Logger.info('AppBootstrap', 'phase-2 skeleton start');
    LinkSession.shared().start().catch((err: Error) => {
      Logger.warn('AppBootstrap', `link start: ${err.message}`);
    });
  }
}
