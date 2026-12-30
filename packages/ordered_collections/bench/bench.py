n = 100000
keys = [f"key_{i}" for i in range(n)]
m = {}
for i in range(n):
    m[keys[i]] = i * 3 + 1

lookup_sum = 0
for i in range(n):
    v = m.get(keys[i])
    if v is not None:
        lookup_sum = (lookup_sum + v) & 0xFFFFFFFF

for i in range(25000):
    m[keys[i * 2]] = i * 7
for i in range(25000):
    m.pop(keys[i * 4 + 1], None)
for i in range(10000):
    m[f"extra_{i}"] = i * 11 + 5

iter_hash = 0
idx = 0
first_k = ""
last_k = ""
for k, v in m.items():
    if idx == 0:
        first_k = k
    last_k = k
    iter_hash = (iter_hash + (idx + 1) * v) & 0xFFFFFFFF
    idx += 1

print(f"len={len(m)} lookup={lookup_sum} iter={iter_hash} first={first_k} last={last_k}")
