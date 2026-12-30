import path from "node:path";

function fnv1a32(h, s) {
  let acc = h;
  const n = s.length;
  for (let i = 0; i < n; i++) {
    acc = Math.imul(acc ^ (s.charCodeAt(i) & 0xff), 16777619) >>> 0;
  }
  return (acc ^ 0xff) >>> 0;
}

const rounds = 80000;
let h = 2166136261;
for (let r = 0; r < rounds; r++) {
  h = fnv1a32(h, path.posix.join("/usr/local", "share/../lib", "./pion", "pkg.toml"));
  h = fnv1a32(h, path.posix.normalize("/a/b/../../c///d/./e/.."));
  h = fnv1a32(h, path.posix.resolve("/var/tmp", "a/b", "../c/d/"));
  h = fnv1a32(h, path.posix.relative("/a/b/c/d", "/a/b/x/y/z"));
  h = fnv1a32(h, path.posix.dirname("/home/user/project/src/main.pion"));
  h = fnv1a32(h, path.posix.basename("/home/user/project/src/main.pion"));
  h = fnv1a32(h, path.posix.extname("/home/user/project/src/main.pion"));
  const pp = path.posix.parse("/home/user/project/src/main.pion");
  h = fnv1a32(h, path.posix.format(pp));
  h = fnv1a32(h, path.win32.join("C:\\Users\\dev", "..\\admin", "docs\\spec.md"));
  h = fnv1a32(h, path.win32.normalize("\\\\srv\\share\\a\\..\\..\\b\\c"));
  h = fnv1a32(h, path.win32.resolve("C:\\a\\b", "D:\\x\\y", "..\\z"));
  h = fnv1a32(h, path.win32.relative("C:\\a\\b\\c", "C:\\a\\x\\y"));
}
process.stdout.write(`ops=${rounds * 12} fnv1a32=${h}\n`);
