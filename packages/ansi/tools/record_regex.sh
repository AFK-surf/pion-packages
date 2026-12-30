set -e
d=ansi-regex; OUT=$(pwd)/out/regex.json
cat > $d/__rec.mjs <<JS
import real from './index.js';
import fs from 'node:fs';
const seen = new Set();
process.on('exit', () => fs.writeFileSync('$OUT', JSON.stringify([...seen])));
class Rec extends RegExp {
  [Symbol.match](s) { seen.add(String(s)); return super[Symbol.match](s); }
  [Symbol.matchAll](s) { seen.add(String(s)); return super[Symbol.matchAll](s); }
  [Symbol.replace](s, r) { seen.add(String(s)); return super[Symbol.replace](s, r); }
  [Symbol.split](s, l) { seen.add(String(s)); return super[Symbol.split](s, l); }
  test(s) { seen.add(String(s)); return super.test(s); }
}
export default function recorded(opts) { const r = real(opts); return new Rec(r.source, r.flags); }
JS
sed "s#from './index.js'#from './__rec.mjs'#" $d/test.js > $d/__test.rec.mjs
(cd $d && node __test.rec.mjs > /dev/null 2>&1 || echo "tests exit $?")
rm $d/__rec.mjs $d/__test.rec.mjs
node -e "const r=require('$OUT'); console.log('regex', r.length, r.filter(s=>s.length>2000).length)"
