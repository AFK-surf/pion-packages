"""Compare D3DReflect cbuffer leaves (report.txt from hlslc.exe) with the std140 layout
written by the glsl `hlsl_dump_for_fxc` test (`<name>.layout`)."""
import re, sys, os
rep = open(sys.argv[1], encoding='utf-8', errors='replace').read().replace('\r', '')
d = sys.argv[2]
cur = None; leaves = {}; sizes = {}; status = {}
for line in rep.split('\n'):
    m = re.match(r'^Z:/w/hlsl/(.+)\.hlsl$', line)
    if m:
        cur = m.group(1); leaves[cur] = {}; sizes[cur] = []; continue
    m = re.match(r'^\s+LEAF (\S+) (\d+)$', line)
    if m and cur:
        leaves[cur][m.group(1)] = int(m.group(2)); continue
    for s in re.findall(r'cb:_pion_Uniforms@b\d+ size=(\d+)', line):
        sizes[cur].append(int(s))
    m = re.match(r'^RESULT (OK|FAIL) Z:/w/hlsl/(.+)\.hlsl$', line)
    if m: status[m.group(2)] = m.group(1)
bad = 0; total_leaves = 0; skipped = 0
for name in sorted(leaves):
    lay = os.path.join(d, name + '.layout')
    if not os.path.exists(lay):
        continue
    exp = {}; block = 0
    for l in open(lay).read().split('\n'):
        if not l: continue
        k, v = l.rsplit(' ', 1)
        if k == 'block_size': block = int(v)
        else: exp[k] = int(v)
    got = leaves[name]
    errs = [f'{k}: d3d {v} != std140 {exp.get(k)}' for k, v in got.items() if exp.get(k) != v]
    missing = [k for k in exp if k not in got]
    if sizes[name] and max(sizes[name]) > block:
        errs.append(f'reflected cbuffer size {max(sizes[name])} > uniform_block_size {block}')
    total_leaves += len(got); skipped += len(missing)
    if errs:
        bad += 1; print('LAYOUT FAIL', name, errs[:5])
    print(f'{name}: {status.get(name)} leaves={len(got)} unchecked={len(missing)} cb={sizes[name][:1]} block={block}')
print(f'LAYOUT bad={bad} programs={len(leaves)} leaves_checked={total_leaves} unchecked={skipped}')
sys.exit(1 if bad else 0)
