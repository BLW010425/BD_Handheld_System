import localUnitTest from './LocalUnit.test';
import protocolCodecTest from './ProtocolCodec.test';

export default function testsuite() {
  localUnitTest();
  protocolCodecTest();
}