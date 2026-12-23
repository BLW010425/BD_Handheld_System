import { AppConfig } from '../config/AppConfig';

/** 号码校验。规则来自配置，默认 A1-01 §6.1。 */
export class NumberRules {
  static isValid(number: string): boolean {
    if (number.length === 0) {
      return false;
    }
    const cfg = AppConfig.current;
    const pattern = new RegExp(cfg.numberPattern);
    if (!pattern.test(number)) {
      return false;
    }
    const digits: string = number.charAt(0) === '+' ? number.substring(1) : number;
    if (digits.length > cfg.numberMaxLen) {
      return false;
    }
    if (cfg.numberPrefixAllowlist.length === 0) {
      return true;
    }
    for (let i = 0; i < cfg.numberPrefixAllowlist.length; i++) {
      if (digits.indexOf(cfg.numberPrefixAllowlist[i]) === 0) {
        return true;
      }
    }
    return false;
  }
}
