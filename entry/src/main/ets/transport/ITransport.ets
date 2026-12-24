/**
 * 传输抽象。方法名以任务约定为准：
 * connect / disconnect / send / onFrame / onStateChange / isConnected
 *
 * onFrame 交付的是字节流分片，不是已经拆好的协议帧。
 * TCP 与 USB CDC 都没有消息边界，拆帧由 protocol 层完成。
 */
export type FrameListener = (chunk: Uint8Array) => void;
export type StateListener = (connected: boolean) => void;

export interface ITransport {
  connect(): Promise<void>;
  disconnect(): Promise<void>;
  send(data: Uint8Array): Promise<void>;
  onFrame(cb: FrameListener): void;
  onStateChange(cb: StateListener): void;
  isConnected(): boolean;
}
