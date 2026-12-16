#!/usr/bin/env python3
"""Generate a comprehensive ES5+ES6 differential test corpus for packages/js vs QuickJS-ng."""
import sys


def build_cases():
    cases = []
    add = cases.append

    # 1. Arithmetic, bitwise, comparisons, typeof, coercion (QuickJS test_language.js core)
    for expr in [
        "1 + 2 * 3",
        "(1 + 2) * 3",
        "10 - 3 - 2",
        "2 ** 10",
        "2 ** 3 ** 2",
        "17 % 5",
        "-17 % 5",
        "17 % -5",
        "5 / 2",
        "1 / 0",
        "-1 / 0",
        "0 / 0",
        "~0",
        "~-1",
        "~5",
        "0xFF & 0x0F",
        "0xF0 | 0x0F",
        "0xFF ^ 0x0F",
        "1 << 31",
        "-1 >> 1",
        "-1 >>> 0",
        "-1 >>> 1",
        "5 << 2",
        "100 >> 2",
        "typeof undefined",
        "typeof null",
        "typeof true",
        "typeof 42",
        "typeof 'hi'",
        "typeof {}",
        "typeof []",
        "typeof (function(){})",
        "typeof undeclaredVar123",
        "null == undefined",
        "null === undefined",
        "0 == false",
        "0 === false",
        "'' == false",
        "'0' == false",
        "'42' == 42",
        "NaN == NaN",
        "NaN !== NaN",
        "NaN < 1",
        "NaN <= 1",
        "NaN > 1",
        "NaN >= 1",
        "'abc' < 'abd'",
        "'abc' > 'abb'",
        "1 + '2'",
        "'2' + 1",
        "'5' - 2",
        "'6' * '7'",
        "true + true",
        "false + 1",
        "null + 5",
        "void 0",
        "!0",
        "!1",
        "!''",
        "!'a'",
        "!!{}",
        "!![]",
        "true ? 10 : 20",
        "false ? 10 : 20",
        "(1, 2, 3)",
        "0 || 'fallback'",
        "1 || 'fallback'",
        "0 && 'nope'",
        "1 && 'yes'",
        "null ?? 'def'",
        "undefined ?? 'def'",
        "0 ?? 'def'",
        "'' ?? 'def'",
        "false ?? 'def'",
        "let x = 5; x += 3; x *= 2; x -= 4; x /= 3; x",
        "let x = 1; let a = x++; let b = ++x; a * 10 + b",
        "let x = 5; let a = x--; let b = --x; a * 10 + b",
        "let o = { a: 1 }; o.a++; ++o.a; o.a",
        "let a = [10, 20]; a[0] += 5; a[1]--; a[0] + a[1]",
        "let x = null; x ??= 42; x",
        "let x = 0; x ||= 7; x",
        "let x = 1; x &&= 9; x",
    ]:
        add(expr)

    # 2. Control flow, loops, labels, switch, try/catch/finally (QuickJS test_loop.js core)
    for stmt in [
        "var s = 0; for (var i = 1; i <= 10; i++) { if (i % 2 === 0) continue; s += i; } s",
        "var s = 0, i = 0; while (i < 10) { i++; if (i === 6) break; s += i; } s",
        "var s = 0, i = 0; do { i++; s += i; } while (i < 5); s",
        "var r = 0; outer: for (var i = 0; i < 4; i++) { for (var j = 0; j < 4; j++) { if (i === 2 && j === 1) break outer; r++; } } r",
        "var r = 0; outer: for (var i = 0; i < 3; i++) { for (var j = 0; j < 3; j++) { if (j === 1) continue outer; r++; } } r",
        "function sw(x) { var r = ''; switch (x) { case 1: r += 'a'; case 2: r += 'b'; break; case 3: r += 'c'; break; default: r += 'd'; } return r; } sw(1) + '|' + sw(2) + '|' + sw(3) + '|' + sw(9)",
        "var log = ''; try { log += 't'; throw new Error('boom'); log += 'x'; } catch (e) { log += 'c:' + e.message; } finally { log += ':f'; } log",
        "function f() { try { return 1; } finally { return 2; } } f()",
        "var x = 0; function f() { try { return 10; } finally { x = 99; } } f() + x",
        "var out = ''; try { try { throw 'inner'; } finally { out += 'f1,'; } } catch (e) { out += e; } out",
        "var out = ''; try { throw new TypeError('bad'); } catch (e) { out = e.name + ':' + e.message; } out",
        "var s = ''; for (var k in { a: 1, b: 2, c: 3 }) s += k; s",
        "var s = 0; for (let v of [10, 20, 30]) s += v; s",
        "var s = ''; for (let ch of 'abc') s += ch + '-'; s",
        "var s = 0; for (let [a, b] of [[1, 2], [3, 4]]) s += a * b; s",
    ]:
        add(stmt)

    # 3. Closures, var hoisting, let/const block scope, arrows, default/rest/spread
    for stmt in [
        "function make(x) { return function(y) { return x + y; }; } make(10)(32)",
        "let fns = []; for (let i = 0; i < 5; i++) fns.push(() => i); fns.map(f => f()).join(',')",
        "var fns = []; for (var i = 0; i < 5; i++) fns.push(() => i); fns.map(f => f()).join(',')",
        "function counter() { let n = 0; return { inc: () => ++n, get: () => n }; } let c = counter(); c.inc(); c.inc(); c.inc(); c.get()",
        "function hoisted() { return f(); function f() { return 77; } } hoisted()",
        "function varHoist() { var r = typeof x; var x = 10; return r + ':' + x; } varHoist()",
        "let x = 'outer'; { let x = 'inner'; } x",
        "const f = (a, b = 10, ...rest) => a + b + rest.reduce((s, v) => s + v, 0); f(1) + '|' + f(1, 2, 3, 4)",
        "let a = [1, 2]; let b = [0, ...a, 3, ...[4, 5]]; b.join(',')",
        "let o1 = { a: 1, b: 2 }; let o2 = { ...o1, b: 20, c: 3 }; o2.a + ',' + o2.b + ',' + o2.c",
        "function sum(a, b, c) { return a + b + c; } sum(...[10, 20, 30])",
        "function argsSum() { let s = 0; for (let i = 0; i < arguments.length; i++) s += arguments[i]; return s; } argsSum(1, 2, 3, 4, 5)",
        "function fib(n) { return n <= 1 ? n : fib(n - 1) + fib(n - 2); } fib(12)",
        "function fact(n) { return n <= 1 ? 1 : n * fact(n - 1); } fact(10)",
    ]:
        add(stmt)

    # 4. Objects, prototypes, new, classes, destructuring, templates, optional chaining
    for stmt in [
        "function Point(x, y) { this.x = x; this.y = y; } Point.prototype.sum = function() { return this.x + this.y; }; new Point(3, 4).sum()",
        "class Animal { constructor(name) { this.name = name; } speak() { return this.name + '!'; } } class Dog extends Animal { constructor(name) { super(name); } speak() { return super.speak() + 'woof'; } } new Dog('Rex').speak()",
        "class Counter { constructor(v) { this.v = v; } static zero() { return new Counter(0); } inc() { this.v++; return this; } } Counter.zero().inc().inc().v",
        "let p = { x: 10 }; let c = Object.create(p); c.y = 20; c.x + c.y + ('x' in c ? 1 : 0) + (c.hasOwnProperty('x') ? 10 : 0) + (c.hasOwnProperty('y') ? 100 : 0)",
        "let o = { a: 1, b: 2 }; delete o.a; ('a' in o) + ',' + ('b' in o)",
        "let { a, b: renamed, c = 99 } = { a: 1, b: 2 }; a + ',' + renamed + ',' + c",
        "let [x, , y, ...z] = [1, 2, 3, 4, 5]; x + ',' + y + ',' + z.join('-')",
        "let { a: { b: [c, d = 5] } } = { a: { b: [10] } }; c + d",
        "let name = 'world'; `hello ${name} ${2 + 3}!`",
        "let o = { a: { b: 42 } }; (o?.a?.b) + ',' + (o?.x?.y ?? 'none') + ',' + (null?.foo ?? 'nil')",
        "let o = { f(x) { return x * 2; } }; (o.f?.(21)) + ',' + (o.g?.(21) ?? 'no')",
        "let k = 'dyn'; let o = { [k]: 123, [k + '2']: 456 }; o.dyn + o.dyn2",
        "let o = { _v: 1, get v() { return this._v * 10; }, set v(x) { this._v = x + 1; } }; o.v = 4; o.v",
        "function A() {} let a = new A(); (a instanceof A) + ',' + (a instanceof Object) + ',' + ([] instanceof Array)",
    ]:
        add(stmt)

    # 5. Array builtins (unboxed, merge sort, HOFs, mutators)
    for stmt in [
        "[3, 1, 4, 1, 5, 9, 2, 6].sort((a, b) => a - b).join(',')",
        "[10, 2, 1, 20].sort().join(',')",
        "let arr = [{k:2,v:'a'},{k:1,v:'b'},{k:2,v:'c'},{k:1,v:'d'}]; arr.sort((a,b) => a.k - b.k).map(x => x.v).join(',')",
        "[1, 2, 3, 4].map(x => x * x).join(',')",
        "[1, 2, 3, 4, 5, 6].filter(x => x % 2 === 0).join(',')",
        "[1, 2, 3, 4].reduce((a, b) => a + b, 0)",
        "[1, 2, 3, 4].reduce((a, b) => a + b)",
        "['a', 'b', 'c'].reduceRight((a, b) => a + b, '')",
        "[2, 4, 6].every(x => x % 2 === 0)",
        "[2, 3, 6].every(x => x % 2 === 0)",
        "[1, 3, 5].some(x => x % 2 === 0)",
        "[1, 4, 5].some(x => x % 2 === 0)",
        "[10, 20, 30].find(x => x > 15)",
        "[10, 20, 30].findIndex(x => x > 15)",
        "[10, 20, 30].indexOf(20) + ',' + [10, 20, 30].indexOf(99)",
        "[10, 20, 10].lastIndexOf(10)",
        "[1, 2, 3].includes(2) + ',' + [1, 2, 3].includes(5)",
        "[1, [2, [3, 4]]].flat(1).join(',')",
        "[1, [2, [3, 4]]].flat(2).join(',')",
        "[1, 2, 3].flatMap(x => [x, x * 10]).join(',')",
        "let a = [1, 2, 3, 4]; let r = a.splice(1, 2, 9, 8); a.join(',') + '|' + r.join(',')",
        "[1, 2, 3, 4, 5].slice(1, 4).join(',') + '|' + [1, 2, 3, 4, 5].slice(-2).join(',')",
        "[1, 2].concat([3, 4], 5).join(',')",
        "[1, 2, 3].reverse().join(',')",
        "let a = [1, 2, 3]; let p = a.pop(); let s = a.shift(); a.unshift(0); a.push(9); p + ',' + s + '|' + a.join(',')",
        "Array.isArray([]) + ',' + Array.isArray({})",
        "Array.of(1, 2, 3).join(',')",
        "Array.from('abc').join('-')",
        "new Array(3).fill(7).join(',')",
    ]:
        add(stmt)

    # 6. String, Number, Math, Object, Function, JSON, URI, globals
    for stmt in [
        "'hello world'.length",
        "'😀'.length",
        "'hello'.charAt(1) + ',' + 'hello'.charCodeAt(1)",
        "'😀'.codePointAt(0)",
        "'hello world'.indexOf('world') + ',' + 'hello world'.indexOf('xyz')",
        "'ababa'.lastIndexOf('ba')",
        "'hello world'.includes('wor') + ',' + 'hello world'.startsWith('hel') + ',' + 'hello world'.endsWith('rld')",
        "'hello world'.slice(6) + '|' + 'hello world'.slice(-5) + '|' + 'hello world'.slice(0, 5)",
        "'hello world'.substring(6, 11) + '|' + 'hello world'.substring(5, 0)",
        "'  hi  '.trim() + '|' + '  hi  '.trimStart() + '|' + '  hi  '.trimEnd()",
        "'AbCd'.toLowerCase() + '|' + 'AbCd'.toUpperCase()",
        "'ab'.repeat(3)",
        "'5'.padStart(3, '0') + '|' + '5'.padEnd(3, '0')",
        "'a,b,c'.split(',').join('-')",
        "'a,b,c'.split(',', 2).join('-')",
        "'foo bar foo'.replace('foo', 'baz')",
        "'foo bar foo'.replaceAll('foo', 'baz')",
        "String.fromCharCode(65, 66, 67)",
        "String.fromCodePoint(0x1F600).length",
        "(255).toString(16) + '|' + (10).toString(2) + '|' + (100).toString(36)",
        "(3.14159).toFixed(2) + '|' + (0.5).toFixed(0)",
        "Number.isInteger(4) + ',' + Number.isInteger(4.5) + ',' + Number.isNaN(NaN) + ',' + Number.isNaN('NaN') + ',' + Number.isFinite(10) + ',' + Number.isFinite(Infinity)",
        "Math.abs(-5) + ',' + Math.floor(3.7) + ',' + Math.ceil(3.2) + ',' + Math.round(3.5) + ',' + Math.trunc(-3.9)",
        "Math.min(3, 1, 4, 1, 5) + ',' + Math.max(3, 1, 4, 1, 5)",
        "Math.pow(2, 8) + ',' + Math.sqrt(81) + ',' + Math.sign(-42) + ',' + Math.sign(0) + ',' + Math.sign(42)",
        "Math.clz32(1) + ',' + Math.clz32(0) + ',' + Math.imul(0xffffffff, 5)",
        "Object.keys({ a: 1, b: 2 }).join(',')",
        "Object.values({ a: 1, b: 2 }).join(',')",
        "Object.entries({ a: 1, b: 2 }).map(e => e[0] + '=' + e[1]).join(',')",
        "let t = { a: 1 }; Object.assign(t, { b: 2 }, { a: 3 }); t.a + ',' + t.b",
        "Object.is(NaN, NaN) + ',' + Object.is(0, -0) + ',' + Object.is(1, 1)",
        "Object.fromEntries([['a', 1], ['b', 2]]).b",
        "function add(a, b) { return this.base + a + b; } add.call({ base: 100 }, 20, 3) + ',' + add.apply({ base: 100 }, [20, 3]) + ',' + add.bind({ base: 100 }, 20)(3)",
        "JSON.stringify({ a: 1, b: [true, null, 'hi'], c: undefined })",
        "JSON.stringify([1, undefined, 'x'])",
        "let o = JSON.parse('{\"x\":42,\"y\":[1,2,3]}'); o.x + o.y[2]",
        "JSON.parse('{\"a\":1,\"b\":2}', (k, v) => typeof v === 'number' ? v * 10 : v).b",
        "let c = {}; c.self = c; JSON.stringify(c)",
        "encodeURIComponent('a b&c=1/2?3')",
        "decodeURIComponent('a%20b%26c%3D1%2F2%3F3')",
        "encodeURI('https://example.com/a b?x=1&y=2#h')",
        "decodeURI('https://example.com/a%20b?x=1&y=2#h')",
        "parseInt('42') + ',' + parseInt('0xff') + ',' + parseInt('1010', 2) + ',' + parseInt('  -17px', 10)",
        "parseFloat('3.14abc') + ',' + parseFloat('  -0.5e2')",
        "isNaN(NaN) + ',' + isNaN('abc') + ',' + isNaN('42') + ',' + isFinite('42') + ',' + isFinite(Infinity)",
    ]:
        add(stmt)

    # 7. Error cases (SyntaxError, TypeError, ReferenceError, RangeError, URIError)
    for stmt in [
        "1 + * 2",
        "var = 1;",
        "undeclaredVariableXYZ + 1",
        "let x = 1; x()",
        "null.foo",
        "undefined.bar",
        "JSON.parse('{bad')",
        "decodeURIComponent('%E0%A4%A')",
        "(1).toString(99)",
        "new Array(-1)",
    ]:
        add(stmt)

    # 8. Slice 3: RegExp, TypedArray/ArrayBuffer, Map/Set, Date, dynamic eval/Function
    for stmt in [
        "/^hello/i.test('Hello World')",
        "let r = new RegExp('(\\\\w+)=(\\\\d+)', 'g'); let m1 = r.exec('a=1 b=22'); let m2 = r.exec('a=1 b=22'); m1[1]+':'+m1[2]+'|'+m2[1]+':'+m2[2]+'|'+r.lastIndex",
        "let m = /(?<y>\\d{4})-(?<m>\\d{2})/.exec('2026-12'); m.groups.y + '/' + m.groups.m + '@' + m.index",
        "'a1b22c333'.match(/\\d+/g).join(',')",
        "'hello world'.search(/wor/)",
        "'a1b2c'.split(/(\\d)/).join('|')",
        "'a=1, b=22'.replace(/(\\w+)=(\\d+)/g, '$2:$1')",
        "'item1 item20 item3'.replace(/item(\\d+)/g, (m, num, off) => '[' + (Number(num) * 2) + '@' + off + ']')",
        "'foo bar foo'.replaceAll(/foo/g, s => s.toUpperCase())",
        "/abc/gi.toString()",
        "let buf = new ArrayBuffer(8); let u8 = new Uint8Array(buf); u8[0] = 0x12; u8[1] = 0x34; let u16 = new Uint16Array(buf); u16[0].toString(16) + '|' + u8.byteLength + '|' + ArrayBuffer.isView(u8) + '|' + ArrayBuffer.isView(buf)",
        "let c = new Uint8ClampedArray([-5, 100, 300]); c[0] + ',' + c[1] + ',' + c[2]",
        "let i8 = new Int8Array([127, 128, -1]); i8[0] + ',' + i8[1] + ',' + i8[2]",
        "let f64 = new Float64Array([1.5, 2.25, 3.75]); f64.reduce((a, b) => a + b, 0)",
        "let a = new Uint8Array([10, 20, 30, 40]); let sub = a.subarray(1, 3); sub[0] = 99; let cp = a.slice(1, 3); cp[0] = 77; a.join(',') + '|' + cp.join(',')",
        "let dst = new Int32Array(4); dst.set([5, 6], 1); dst.join(',')",
        "new Uint8Array([3, 1, 4, 2]).sort().join(',')",
        "let m = new Map([['a', 1], ['b', 2]]); m.set('c', 3).set('a', 10); m.set(NaN, 99); let ks = []; for (let [k, v] of m) ks.push(k + '=' + v); m.size + '|' + m.get(NaN) + '|' + m.has('b') + '|' + m.delete('b') + '|' + m.size + '|' + ks.join(',')",
        "let s = new Set([1, 2, 2, 3, NaN, NaN]); s.add(4); s.delete(2); let out = []; for (let v of s) out.push(v); s.size + '|' + s.has(NaN) + '|' + out.join(',')",
        "Date.UTC(2026, 0, 15, 12, 30, 45, 500)",
        "new Date('2026-12-16T08:09:10.123Z').toISOString()",
        "let d = new Date('2026-12-16T08:09:10.123Z'); d.getUTCFullYear() + '-' + (d.getUTCMonth() + 1) + '-' + d.getUTCDate() + ' ' + d.getUTCHours() + ':' + d.getUTCMinutes() + ':' + d.getUTCSeconds() + '.' + d.getUTCMilliseconds()",
        "Date.parse('2023-11-14T22:13:20.000Z')",
        "eval('1 + 2 * 3')",
        "eval(42)",
        "var x = 10; eval('x + 32')",
        "let add = new Function('a', 'b', 'return a + b'); add(19, 23)",
    ]:
        add(stmt)

    return cases


def main():
    if len(sys.argv) < 2:
        print("usage: gen_diff_cases.py <out.tsv>", file=sys.stderr)
        sys.exit(1)
    cases = build_cases()
    with open(sys.argv[1], "w", encoding="utf-8") as f:
        for c in cases:
            f.write(c.encode("utf-8").hex() + "\n")
    print(f"Generated {len(cases)} JS differential test cases -> {sys.argv[1]}")


if __name__ == "__main__":
    main()
