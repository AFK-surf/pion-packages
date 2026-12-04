// Benchmark adapter for @noble/post-quantum@0.7.1.
import { ml_dsa87 } from '@noble/post-quantum/ml-dsa.js';

const message = new TextEncoder();
const seed = (tag) => Uint8Array.from({ length: 32 }, (_, i) => (i * 13 + tag) & 255);
const options = { extraEntropy: false };
const sign = (msg, sk) => ml_dsa87.sign(msg, sk, options);
const mix = (sum, bytes) => {
  const first = bytes[0];
  const last = bytes[bytes.length - 1];
  return Math.imul(Math.imul(sum ^ first, 16777619) ^ last, 16777619);
};

let sum = 2166136261;
switch (process.argv[2]) {
  case 'keygen':
    for (let i = 0; i < 256; i++) {
      const { publicKey, secretKey } = ml_dsa87.keygen(seed(i));
      sum = mix(mix(sum, publicKey), secretKey);
    }
    break;
  case 'sign': {
    const { secretKey } = ml_dsa87.keygen(seed(0));
    for (let i = 0; i < 256; i++) {
      sum = mix(sum, sign(message.encode(`mldsa87 benchmark message ${i}`), secretKey));
    }
    break;
  }
  case 'verify': {
    const { publicKey, secretKey } = ml_dsa87.keygen(seed(0));
    const msg = message.encode('mldsa87 benchmark message');
    const sig = sign(msg, secretKey);
    for (let i = 0; i < 256; i++) {
      if (!ml_dsa87.verify(sig, msg, publicKey)) throw new Error('verification failed');
      sum = Math.imul(sum ^ 1, 16777619);
    }
    break;
  }
  default:
    throw new Error('expected keygen, sign or verify');
}

process.stdout.write(`${sum >>> 0}\n`);
