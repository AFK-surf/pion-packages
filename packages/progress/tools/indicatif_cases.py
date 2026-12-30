import json, random
r = random.Random(42)
templates = [
  "{wide_bar} {pos}/{len}",
  "{spinner} {msg}",
  "[{bar:40}] {pos}/{len} {percent}%",
  "{prefix:>12} [{bar:25.cyan/blue}] {bytes}/{total_bytes} {msg}",
  "{spinner:.green} [{wide_bar:.cyan/blue}] {decimal_bytes}/{decimal_total_bytes} ({percent_precise}%)",
  "{msg:<10!} {binary_bytes:>12} of {binary_total_bytes:<12}|",
  "{human_pos}/{human_len} [{bar:10}] {wide_msg}",
  "{prefix}{wide_msg:>} {pos:>7}/{len:7}",
  "{{literal}} {pos} {wide_bar} }",
  "{percent:.2}% {percent:>4}% {pos:^9}|",
  "line one {pos}\n[{wide_bar}] {len}",
  "{msg:^20} {bar:5}",
]
chars = [None, "#>-", "=> ", "█▉▊▋▌▍▎▏  ", "█▓▒░  ", "##"]
msgs = ["", "downloading", "数据同步中", "a very long message that will need truncation in narrow layouts", "🎉 done"]
cases = []
for i in range(400):
    t = r.choice(templates)
    c = {"template": t, "width": r.choice([10, 20, 40, 60, 80, 100, 120])}
    ch = r.choice(chars)
    if ch: c["chars"] = ch
    lens = [0, 1, 7, 10, 100, 1023, 1024, 999999, 1048575, 1234567890, 9223372036854775807]
    if "spinner" in t and r.random() < 0.5:
        c["len"] = None
    else:
        c["len"] = r.choice(lens)
    L = c["len"] if c["len"] is not None else 1000
    c["pos"] = r.choice([0, 1, L // 3, L // 2, L, L + 5 if L < 2**62 else L - 1, r.randint(0, max(0, min(L, 2**62)))])
    c["msg"] = r.choice(msgs)
    c["prefix"] = r.choice(["", "fetch", "📦 build"])
    c["ticks"] = r.randint(0, 40)
    c["finish"] = r.random() < 0.1
    cases.append(c)
print(json.dumps(cases, ensure_ascii=False))
