import { describe, it, expect } from '@ohos/hypium';
import { ByteUtils } from '../main/ets/common/ByteUtils';
import { Crc16 } from '../main/ets/common/Crc16';
import { FrameCodec } from '../main/ets/protocol/FrameCodec';
import { FrameParser } from '../main/ets/protocol/FrameParser';
import { ProtocolConstants } from '../main/ets/protocol/ProtocolConstants';

export default function protocolCodecTest() {
  describe('protocolCodecTest', () => {
    it('crc16_ccitt_false_vector', 0, () => {
      const data = new Uint8Array([0x31, 0x32, 0x33, 0x34, 0x35, 0x36, 0x37, 0x38, 0x39]);
      expect(Crc16.compute(data)).assertEqual(0x29B1);
    });

    it('half_and_sticky_frames', 0, () => {
      const first = FrameCodec.encode(FrameCodec.request(1, ProtocolConstants.CMD_DEV_QUERY_INFO));
      const second = FrameCodec.encode(FrameCodec.request(2, ProtocolConstants.CMD_DEV_QUERY_STATUS));
      const parser = new FrameParser();
      const half = ByteUtils.slice(first, 0, 5);
      expect(parser.push(half).length).assertEqual(0);
      const tail = ByteUtils.slice(first, 5, first.length);
      const rest = ByteUtils.concat(tail, second);
      const frames = parser.push(rest);
      expect(frames.length).assertEqual(2);
      expect(frames[0].seq).assertEqual(1);
      expect(frames[1].seq).assertEqual(2);
    });
  });
}
