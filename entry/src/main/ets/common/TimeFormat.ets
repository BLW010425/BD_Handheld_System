/** 本地时区展示。存储一律 Unix 毫秒。 */
export class TimeFormat {
  static formatMs(ms: number): string {
    if (ms <= 0) {
      return '—';
    }
    const d = new Date(ms);
    const y = d.getFullYear();
    const m = TimeFormat.pad(d.getMonth() + 1);
    const day = TimeFormat.pad(d.getDate());
    const hh = TimeFormat.pad(d.getHours());
    const mm = TimeFormat.pad(d.getMinutes());
    const ss = TimeFormat.pad(d.getSeconds());
    return `${y}-${m}-${day} ${hh}:${mm}:${ss}`;
  }

  static nowMs(): number {
    return Date.now();
  }

  private static pad(n: number): string {
    return n < 10 ? `0${n}` : `${n}`;
  }
}
