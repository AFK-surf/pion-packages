// Benchmark adapter for @noble/post-quantum@0.7.1.
import { createHash } from 'node:crypto';
import { ml_dsa87 } from '@noble/post-quantum/ml-dsa.js';

const message = new TextEncoder();
const seed = (tag) => Uint8Array.from({ length: 32 }, (_, i) => (i * 13 + tag) & 255);
const options = { extraEntropy: false };
const sign = (msg, sk) => ml_dsa87.sign(msg, sk, options);
const digest = createHash('sha256');
switch (process.argv[2]) {
  case 'keygen':
    for (let i = 0; i < 256; i++) {
      const { publicKey, secretKey } = ml_dsa87.keygen(seed(i));
      digest.update(publicKey);
      digest.update(secretKey);
    }
    break;
  case 'sign': {
    const { secretKey } = ml_dsa87.keygen(seed(0));
    for (let i = 0; i < 256; i++) {
      digest.update(sign(message.encode(`mldsa87 benchmark message ${i}`), secretKey));
    }
    break;
  }
  case 'verify': {
    const { publicKey, secretKey } = ml_dsa87.keygen(seed(0));
    const msg = message.encode('mldsa87 benchmark message');
    const sig = sign(msg, secretKey);
    const accepted = Uint8Array.of(1);
    for (let i = 0; i < 256; i++) {
      if (!ml_dsa87.verify(sig, msg, publicKey)) throw new Error('verification failed');
      digest.update(accepted);
    }
    break;
  }
  default:
    throw new Error('expected keygen, sign or verify');
}

process.stdout.write(`${digest.digest('hex')}\n`);
