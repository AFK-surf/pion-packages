"""Call Elvish's registered arg-completer inside a real interactive Elvish (pty).

usage: python3 -I elvish_complete.py <elvish> <script> <bin-dir> <word>...
Prints one candidate stem per line.
"""
import os, pty, select, sys, time

elvish, script, bindir, words = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
pid, fd = pty.fork()
if pid == 0:
    env = dict(os.environ, PATH=bindir + os.pathsep + os.environ.get("PATH", ""), TERM="dumb")
    os.execve(elvish, [elvish, "-norc"], env)

def read_for(sec):
    out, end = b"", time.time() + sec
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.1)
        if r:
            try:
                chunk = os.read(fd, 65536)
            except OSError:
                break
            if not chunk:
                break
            out += chunk
    return out

read_for(1.5)
quoted = " ".join("'" + w.replace("'", "''") + "'" for w in words)
cmd = ("eval (slurp < '%s'); $edit:completion:arg-completer[pdemo] %s | each {|c| echo CAND:$c[stem] }; echo DONE\r"
       % (script.replace("'", "''"), quoted))
os.write(fd, cmd.encode())
out = read_for(4).decode("utf-8", "replace")
os.write(fd, b"exit\r")
for line in out.splitlines():
    line = line.strip("\r")
    if line.startswith("CAND:") and not line.startswith("CAND:$c"):
        print(line[5:])
