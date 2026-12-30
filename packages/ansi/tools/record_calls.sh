#!/bin/sh
# usage: rec.sh <pkgdir> <name>
set -e
d=$1; n=$2; OUT=$(pwd)/out/$n.json
cat > $d/__rec.mjs <<JS
import real from './index.js';
import fs from 'node:fs';
const rec = [];
process.on('exit', () => fs.writeFileSync('$OUT', JSON.stringify(rec)));
export default function recorded(...args) {
  const result = real(...args);
  rec.push({args, result});
  return result;
}
JS
sed "s#from './index.js'#from './__rec.mjs'#" $d/test.js > $d/__test.rec.mjs
(cd $d && node __test.rec.mjs > /dev/null 2>&1 || echo "tests exit $?")
rm $d/__rec.mjs $d/__test.rec.mjs
node -e "const r=require('$OUT'); console.log('$n', r.length)"
