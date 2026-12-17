#!/usr/bin/env python3
"""Python reference implementation of packages/cjk_typeset for the head-to-head
benchmark: same algorithm, same integer arithmetic, same stdout digest.

Scope: the M0 metric model over corpora whose code points are each one grapheme
(CJK ideographs, CJK punctuation, curly quotes, ASCII; see ../gen_corpus.py). The
Unicode property lookups are restricted to those code points.

Usage: cjk_typeset_ref.py <corpus> <iters>
"""
import sys

M64 = (1 << 64) - 1

PC_NONE, PC_OP, PC_CL, PC_CM, PC_ST, PC_MD, PC_CN, PC_SL, PC_DS, PC_EL = range(10)
EDGE_O, EDGE_W, EDGE_N = 0, 1, 2
ROLE_NONE, ROLE_CJK, ROLE_WESTERN = 0, 1, 2
K_NEVER = 99
K_IDEO, K_BOX, K_WEST, K_SPACE, K_ZERO, K_HARD, K_DASH, K_ELL = range(8)
SP_NONE, SP_WORD, SP_AUTO, SP_FIXED = range(4)
SK_IDEO, SK_PUNCT, SK_DASH, SK_ELL, SK_WEST, SK_SPACE, SK_ZERO, SK_HARD = range(8)


def tdiv(a, b):
    q = abs(a) // abs(b)
    return q if (a >= 0) == (b >= 0) else -q


def is_shared_quote(cp):
    return cp in (0x2018, 0x2019, 0x201C, 0x201D)


def cjk_punct_class(cp):
    if cp < 0x2000:
        return PC_MD if cp == 0xB7 else PC_NONE
    if cp in (0x201C, 0x2018):
        return PC_OP
    if cp in (0x201D, 0x2019):
        return PC_CL
    if cp in (0x2014, 0x2015, 0x2E3A, 0x2E3B):
        return PC_DS
    if cp in (0x2026, 0x22EF):
        return PC_EL
    if cp in (0x2027, 0x2022, 0x30FB, 0xFF65):
        return PC_MD
    if 0x3001 <= cp <= 0x301F:
        if cp == 0x3001:
            return PC_CM
        if cp == 0x3002:
            return PC_ST
        if 0x3008 <= cp <= 0x301B:
            return PC_OP if cp & 1 == 0 else PC_CL
        if cp == 0x301C:
            return PC_CN
        return PC_NONE
    if 0xFF01 <= cp <= 0xFF65:
        if cp in (0xFF08, 0xFF3B, 0xFF5B, 0xFF5F):
            return PC_OP
        if cp in (0xFF09, 0xFF3D, 0xFF5D, 0xFF60):
            return PC_CL
        if cp in (0xFF0C, 0xFF1A, 0xFF1B):
            return PC_CM
        if cp in (0xFF01, 0xFF1F, 0xFF0E):
            return PC_ST
        if cp == 0xFF5E:
            return PC_CN
        if cp == 0xFF0F:
            return PC_SL
    return PC_NONE


def is_ascii_letter(cp):
    return 0x41 <= cp <= 0x5A or 0x61 <= cp <= 0x7A


def is_ascii_digit(cp):
    return 0x30 <= cp <= 0x39


def is_ascii_punct(cp):
    return 0x21 <= cp <= 0x2F or 0x3A <= cp <= 0x40 or 0x5B <= cp <= 0x60 or 0x7B <= cp <= 0x7E


def is_han(cp):
    return 0x3400 <= cp <= 0x4DBF or 0x4E00 <= cp <= 0x9FFF or 0xF900 <= cp <= 0xFAFF or 0x20000 <= cp <= 0x3FFFD


def script_role(cp):
    if cp < 0x80:
        return ROLE_WESTERN if is_ascii_letter(cp) else ROLE_NONE
    if is_han(cp) or 0x3041 <= cp <= 0x3096 or 0x30A1 <= cp <= 0x30FA:
        return ROLE_CJK
    return ROLE_NONE


def is_letter_or_number(cp):
    return is_ascii_letter(cp) or is_ascii_digit(cp) or is_han(cp)


def is_ideograph_cp(cp):
    if cp < 0x1100:
        return False
    if cp in (0x3000, 0x3005, 0x3006, 0x3007, 0x30FC):
        return True
    if 0xFF10 <= cp <= 0xFF19 or 0xFF21 <= cp <= 0xFF3A or 0xFF41 <= cp <= 0xFF5A:
        return True
    if cjk_punct_class(cp) != PC_NONE:
        return False
    return script_role(cp) == ROLE_CJK and is_letter_or_number(cp)


def is_wide_cp(cp):
    return (0x1100 <= cp <= 0x115F or 0x2E80 <= cp <= 0xA4CF or 0xAC00 <= cp <= 0xD7A3 or 0xF900 <= cp <= 0xFAFF
            or 0xFE30 <= cp <= 0xFE4F or 0xFF00 <= cp <= 0xFF60 or 0xFFE0 <= cp <= 0xFFE6
            or 0x1F300 <= cp <= 0x1F64F or 0x1F900 <= cp <= 0x1F9FF or 0x20000 <= cp <= 0x3FFFD)


def western_edge(cp):
    if cp < 0x80:
        return EDGE_N if is_ascii_letter(cp) or is_ascii_digit(cp) else EDGE_O
    if is_wide_cp(cp):
        return EDGE_O
    return EDGE_N if is_letter_or_number(cp) and script_role(cp) != ROLE_CJK else EDGE_O


def is_space_cp(cp):
    return cp in (0x20, 0x09)


def is_hard_break_cp(cp):
    return cp in (0x0A, 0x0D, 0x2028, 0x2029, 0x0B, 0x0C, 0x85)


def classify_text(s):
    if not s:
        return SK_ZERO
    cp = ord(s[0])
    if is_hard_break_cp(cp):
        return SK_HARD
    if is_space_cp(cp):
        return SK_SPACE
    if cp == 0x200B:
        return SK_ZERO
    pc = cjk_punct_class(cp)
    if pc == PC_DS:
        return SK_DASH
    if pc == PC_EL:
        return SK_ELL
    if pc != PC_NONE:
        return SK_PUNCT
    if is_ideograph_cp(cp):
        return SK_IDEO
    return SK_WEST


# UAX #14 classes of the ASCII marks the corpus can contain.
_LB = {}
for ch in "([{":
    _LB[ord(ch)] = "OP"
for ch in ")]":
    _LB[ord(ch)] = "CP"
_LB[ord("}")] = "CL"
for ch in "!?":
    _LB[ord(ch)] = "EX"
for ch in ",.:;":
    _LB[ord(ch)] = "IS"
_LB[ord("/")] = "SY"
_LB[ord("-")] = "HY"


def western_kinsoku(cp):
    if cp in (0x2018, 0x201C, 0xAB):
        return (False, True)
    if cp in (0x2019, 0x201D, 0xBB):
        return (True, False)
    c = _LB.get(cp, "AL")
    if c in ("CL", "CP", "EX", "IS", "SY", "NS", "HY", "CM"):
        return (True, False)
    if c in ("ZWJ", "GL", "WJ"):
        return (True, True)
    if c == "OP":
        return (False, True)
    return (False, False)


def group_key(cp):
    if cp in (0x2014, 0x2015):
        return 1
    if cp == 0x2026:
        return 2
    if cp == 0x22EF:
        return 3
    return 0


class Seg:
    __slots__ = ("text", "raw_start", "raw_end")

    def __init__(self, text, a, b):
        self.text, self.raw_start, self.raw_end = text, a, b


def segment(text):
    chars = list(text)
    offs = []
    pos = 0
    for ch in chars:
        offs.append(pos)
        pos += len(ch.encode("utf-8"))
    offs.append(pos)
    # Graphemes: every code point, except CR LF.
    g = []
    i = 0
    while i < len(chars):
        if chars[i] == "\r" and i + 1 < len(chars) and chars[i + 1] == "\n":
            g.append((i, i + 2))
            i += 2
        else:
            g.append((i, i + 1))
            i += 1
    out = []
    n = len(g)
    i = 0
    while i < n:
        a, b = g[i]
        cp = ord(chars[a])
        gk = group_key(cp)
        end = i + 1
        if gk != 0 and b - a == 1:
            if end < n and g[end][1] - g[end][0] == 1 and group_key(ord(chars[g[end][0]])) == gk:
                end += 1
        elif is_space_cp(cp) and b - a == 1:
            while end < n and g[end][1] - g[end][0] == 1 and is_space_cp(ord(chars[g[end][0]])):
                end += 1
        sa = offs[a]
        sb = offs[g[end - 1][1]]
        out.append(Seg("".join(chars[a:g[end - 1][1]]), sa, sb))
        i = end
    return out


def m0_advance(text, em):
    cp = ord(text[0])
    k = classify_text(text)
    if k in (SK_IDEO, SK_PUNCT):
        return em
    if k == SK_DASH:
        if cp == 0x2E3A:
            return em * 2
        if cp == 0x2E3B:
            return em * 3
        return em * len(text)
    if k == SK_ELL:
        return em * len(text)
    if k == SK_SPACE:
        return tdiv(em, 4) * len(text.encode("utf-8"))
    if k in (SK_ZERO, SK_HARD):
        return 0
    return em if is_wide_cp(cp) else tdiv(em, 2)


class Opts:
    def __init__(self, em):
        self.em = em
        self.lang_cjk = True
        self.indent = -1
        self.kaiming = False
        self.centred = False
        self.kinsoku = "auto"
        self.hanging = "auto"
        self.autospace = "replace"
        self.g = tdiv(em, 8)
        self.gmax = tdiv(em * 2 + 3, 6)
        self.compress_inline_stops = True
        self.center_block = True
        self.lookahead = True


class C:
    pass


def first_cp(s):
    return ord(s[0]) if s else -1


def last_cp(s):
    return ord(s[-1]) if s else -1


def strong_role(text, kind):
    if kind == SK_IDEO:
        return ROLE_CJK
    if kind == SK_WEST:
        return script_role(first_cp(text))
    return ROLE_NONE


def quote_roles(texts, kinds, lang_cjk):
    n = len(texts)
    roles = [ROLE_NONE] * n
    strong = [strong_role(texts[k], kinds[k]) for k in range(n)]
    cps = [-1] * n
    for k in range(n):
        cp = first_cp(texts[k])
        if kinds[k] == SK_PUNCT and is_shared_quote(cp) and len(texts[k].encode("utf-8")) == 3:
            cps[k] = cp
    lang_role = ROLE_CJK if lang_cjk else ROLE_WESTERN
    mate = [-1] * n
    parent = [-1] * n
    stack = []
    for k in range(n):
        if kinds[k] == SK_HARD:
            stack = []
            continue
        cp = cps[k]
        if cp < 0:
            continue
        if cp == 0x2019 and k > 0 and k + 1 < n and strong[k - 1] == ROLE_WESTERN and strong[k + 1] == ROLE_WESTERN:
            roles[k] = ROLE_WESTERN
            cps[k] = -1
            continue
        if cp in (0x2018, 0x201C):
            if stack:
                parent[k] = stack[-1]
            stack.append(k)
        else:
            want = 0x201C if cp == 0x201D else 0x2018
            s = len(stack) - 1
            while s >= 0 and cps[stack[s]] != want:
                s -= 1
            if s >= 0:
                o = stack[s]
                mate[o] = k
                mate[k] = o
                del stack[s:]
    for k in range(n):
        cp = cps[k]
        if cp < 0 or roles[k] != ROLE_NONE:
            continue
        o = mate[k] if 0 <= mate[k] < k else k
        c = mate[k] if mate[k] > k else k
        left = ROLE_NONE
        x = o - 1
        while x >= 0 and kinds[x] != SK_HARD:
            if strong[x] != ROLE_NONE:
                left = strong[x]
                break
            x -= 1
        right = ROLE_NONE
        y = c + 1
        while y < n and kinds[y] != SK_HARD:
            if strong[y] != ROLE_NONE:
                right = strong[y]
                break
            y += 1
        if left != ROLE_NONE and (left == right or right == ROLE_NONE):
            r = left
        elif left == ROLE_NONE and right != ROLE_NONE:
            r = right
        else:
            r = ROLE_NONE
        if r == ROLE_NONE and parent[o] >= 0 and roles[parent[o]] != ROLE_NONE:
            r = roles[parent[o]]
        if r == ROLE_NONE and mate[k] >= 0:
            for z in range(o + 1, c):
                if strong[z] != ROLE_NONE:
                    r = strong[z]
                    break
        if r == ROLE_NONE:
            r = lang_role
        roles[k] = r
        if mate[k] >= 0:
            roles[mate[k]] = r
    return roles


def kmin_start(pc, quote):
    if pc == PC_CL:
        return 1
    if pc in (PC_CM, PC_ST, PC_CN, PC_MD, PC_SL):
        return 1
    if pc in (PC_DS, PC_EL):
        return 3
    return K_NEVER


def kmin_end(pc, quote):
    if pc == PC_OP:
        return 1
    if pc == PC_SL:
        return 2
    return K_NEVER


def is_letterish(text):
    cp = first_cp(text)
    return is_ascii_letter(cp) or (cp >= 0x80 and western_edge(cp) == EDGE_N and not is_ascii_digit(cp))


def tech_break_level(a, b):
    if a == 0x2D and is_ascii_digit(b):
        return 0
    if is_ascii_digit(a) and is_ascii_digit(b):
        return 0
    if (a == 0x2F and b != 0x2F) or a in (0x3F, 0x26, 0x23, 0x2D):
        return 1
    if is_ascii_punct(a):
        return 2
    return 3


def stage_of(pc):
    return {PC_MD: 3, PC_OP: 4, PC_CL: 4, PC_CM: 5, PC_ST: 7}.get(pc, 0)


def prepare(metrics, opts):
    """metrics: list of (text, raw_start, raw_end, adv)."""
    n = len(metrics)
    e = opts.em
    half = tdiv(e, 2)
    texts = [m[0] for m in metrics]
    kinds = [classify_text(t) for t in texts]
    roles = quote_roles(texts, kinds, opts.lang_cjk)
    kind = [K_WEST] * n
    pc = [PC_NONE] * n
    chinese = [False] * n
    adv = [0] * n
    face = [0] * n
    sl = [0] * n
    sr = [0] * n
    cl = [0] * n
    cr = [0] * n
    centered = [False] * n
    pad = [0] * n
    edge_l = [EDGE_O] * n
    edge_r = [EDGE_O] * n
    nostart = [K_NEVER] * n
    noend = [K_NEVER] * n
    for k in range(n):
        text = texts[k]
        a = max(0, metrics[k][3])
        adv[k] = a
        face[k] = a
        cp = first_cp(text)
        sk = kinds[k]
        if sk == SK_IDEO:
            kind[k] = K_IDEO
            edge_l[k] = EDGE_O if cp == 0x3000 else EDGE_W
            edge_r[k] = edge_l[k]
        elif sk == SK_SPACE:
            kind[k] = K_SPACE
        elif sk == SK_ZERO:
            kind[k] = K_ZERO
        elif sk == SK_HARD:
            kind[k] = K_HARD
        elif sk == SK_DASH:
            kind[k], pc[k], chinese[k] = K_DASH, PC_DS, True
        elif sk == SK_ELL:
            kind[k], pc[k], chinese[k] = K_ELL, PC_EL, True
        elif sk == SK_WEST:
            kind[k] = K_WEST
            edge_l[k] = western_edge(cp)
            edge_r[k] = western_edge(last_cp(text))
        else:
            if is_shared_quote(cp) and roles[k] != ROLE_CJK:
                kind[k] = K_WEST
            else:
                kind[k], pc[k], chinese[k] = K_BOX, cjk_punct_class(cp), True
        if kind[k] == K_WEST:
            lvl = 1 if is_shared_quote(cp) else 0
            ns, ne = western_kinsoku(cp)
            if ns:
                nostart[k] = lvl
            _, ne2 = western_kinsoku(last_cp(text))
            if ne or ne2:
                noend[k] = lvl
        if kind[k] in (K_BOX, K_DASH, K_ELL):
            q = is_shared_quote(cp)
            nostart[k] = kmin_start(pc[k], q)
            noend[k] = kmin_end(pc[k], q)
        if kind[k] != K_BOX:
            continue
        p = pc[k]
        if p in (PC_CN, PC_SL):
            continue
        if is_shared_quote(cp) and a * 4 < 3 * e:
            miss = e - a
            face[k] = a
            if opts.centred:
                sl[k] = tdiv(miss, 2)
                sr[k] = miss - tdiv(miss, 2)
                centered[k] = True
            elif p == PC_OP:
                sl[k] = miss
            else:
                sr[k] = miss
            pad[k] = sl[k]
            adv[k] = e
        else:
            space = a - half if a > half else 0
            if p == PC_MD or opts.centred:
                sl[k] = tdiv(space, 2)
                sr[k] = space - tdiv(space, 2)
                centered[k] = space > 0
            elif p == PC_OP:
                sl[k] = space
            else:
                sr[k] = space
            face[k] = a - sl[k] - sr[k]
        if opts.kaiming and p in (PC_OP, PC_CL, PC_CM):
            cl[k] = sl[k]
            cr[k] = sr[k]
    for k in range(1, n):
        a = k - 1
        ab = kind[a] in (K_BOX, K_DASH, K_ELL)
        bb = kind[k] in (K_BOX, K_DASH, K_ELL)
        if ab and bb:
            ra = sr[a] - cr[a]
            lb = sl[k] - cl[k]
            d = min(ra + lb, half)
            if d > 0:
                if lb > ra:
                    tb = min(d, lb)
                    cl[k] += tb
                    cr[a] += d - tb
                else:
                    ta = min(d, ra)
                    cr[a] += ta
                    cl[k] += d - ta
        elif kind[a] == K_BOX and pc[a] == PC_CL and kind[k] == K_WEST:
            if first_cp(texts[k]) in (0x2C, 0x2E):
                cr[a] = sr[a]
    tech = [False] * n
    run_start = 0
    for k in range(n + 1):
        if k == n or kind[k] != K_WEST:
            if k - run_start >= 24:
                for t in range(run_start, k):
                    tech[t] = True
            run_start = k + 1
    g = opts.g
    auto_on = opts.autospace != "off"
    replace = opts.autospace == "replace"
    space_role = [SP_NONE] * n
    for k in range(n):
        if kind[k] != K_SPACE:
            continue
        single = texts[k] == " "
        has_nb = k > 0 and k + 1 < n
        le = edge_r[k - 1] if has_nb else EDGE_O
        re_ = edge_l[k + 1] if has_nb else EDGE_O
        boundary = (le == EDGE_W and re_ == EDGE_N) or (le == EDGE_N and re_ == EDGE_W)
        if single and replace and boundary:
            space_role[k] = SP_AUTO
        elif single and has_nb and kind[k - 1] == K_WEST and kind[k + 1] == K_WEST:
            space_role[k] = SP_WORD
        else:
            space_role[k] = SP_FIXED
    gaps = []
    for k in range(n):
        if k == 0:
            gaps.append((0, 0, False))
            continue
        a = k - 1
        brk = 1
        if kind[k] in (K_SPACE, K_HARD, K_ZERO):
            brk = 0
        elif kind[a] == K_WEST and kind[k] == K_WEST:
            if tech[a] and tech[k]:
                brk = tech_break_level(last_cp(texts[a]), first_cp(texts[k]))
            else:
                acp = last_cp(texts[a])
                hy = acp in (0x2D, 0x2010) and a > 0 and kind[a - 1] == K_WEST and is_letterish(texts[a - 1]) and is_letterish(texts[k])
                brk = 1 if hy else 0
        sp = 0
        if auto_on and kind[a] != K_SPACE and kind[k] != K_SPACE:
            ea, eb = edge_r[a], edge_l[k]
            if (ea == EDGE_W and eb == EDGE_N) or (ea == EDGE_N and eb == EDGE_W):
                sp = g
        long_a = kind[a] in (K_DASH, K_ELL) or pc[a] in (PC_CN, PC_SL)
        long_b = kind[k] in (K_DASH, K_ELL) or pc[k] in (PC_CN, PC_SL)
        s3 = True
        if kind[k] in (K_SPACE, K_HARD, K_ZERO) or kind[a] in (K_ZERO, K_HARD):
            s3 = False
        elif long_a or long_b:
            s3 = False
        elif kind[a] == K_WEST and kind[k] == K_WEST:
            s3 = False
        gaps.append((brk, sp, s3))
    info = []
    for k in range(n):
        ci = C()
        ci.kind, ci.pc, ci.chinese, ci.adv, ci.face = kind[k], pc[k], chinese[k], adv[k], face[k]
        ci.sl, ci.sr, ci.cl0, ci.cr0, ci.centered, ci.pad = sl[k], sr[k], cl[k], cr[k], centered[k], pad[k]
        ci.stage = stage_of(pc[k]) if kind[k] == K_BOX else 0
        ci.han = kind[k] == K_IDEO
        ci.vis = kind[k] not in (K_SPACE, K_ZERO, K_HARD)
        ci.space = space_role[k]
        if kind[k] == K_BOX:
            ci.width0 = face[k] + (sl[k] - cl[k]) + (sr[k] - cr[k])
        elif space_role[k] == SP_AUTO:
            ci.width0 = g
        else:
            ci.width0 = adv[k]
        ci.nostart, ci.noend = nostart[k], noend[k]
        ci.hang = kind[k] == K_BOX and first_cp(texts[k]) in (0x3001, 0x3002, 0xFF0C, 0xFF0E)
        ci.tech = tech[k]
        info.append(ci)
    pr = C()
    pr.opts, pr.metrics, pr.info, pr.gaps = opts, metrics, info, gaps
    return pr


VIOL, HANG, SINGLE, RUN_STEP, LAST_SINGLE, EXTRA_LINE = 10000000, 20000, 200000, 15000, 30000, 10000


def cap_q_of(ci, o):
    e = o.em
    if ci.kind == K_BOX and ci.stage > 0 and (ci.stage != 7 or o.compress_inline_stops):
        return (ci.sl - ci.cl0) + (ci.sr - ci.cr0)
    if ci.space == SP_WORD:
        return max(0, ci.adv - tdiv(e, 4))
    if ci.space == SP_AUTO:
        return max(0, o.g - tdiv(e, 8))
    return 0


def side_l(ci, o):
    if ci.kind == K_BOX and ci.stage > 0 and (ci.stage != 7 or o.compress_inline_stops):
        return ci.sl - ci.cl0
    return 0


def side_r(ci, o):
    if ci.kind == K_BOX and ci.stage > 0 and (ci.stage != 7 or o.compress_inline_stops):
        return ci.sr - ci.cr0
    return 0


class Ctx:
    def __init__(self, p, kin, hang_on, avail0, avail, lookahead):
        n = len(p.info)
        o = p.opts
        e = o.em
        gmax = max(o.gmax, o.g)
        self.p, self.n, self.e, self.kin, self.hang_on = p, n, e, kin, hang_on
        self.avail0, self.avail, self.lookahead = avail0, avail, lookahead
        z = lambda: [0] * (n + 1)
        self.pb, self.ps, self.pq, self.pqg, self.pc1, self.pc2, self.pc2g = z(), z(), z(), z(), z(), z(), z()
        self.ph, self.pv, self.pg, self.po = z(), z(), z(), z()
        self.lastvis = [-1] * (n + 1)
        lv = -1
        G = p.gaps
        for k in range(n):
            ci = p.info[k]
            nsp = G[k + 1][1] if k + 1 < n else 0
            self.pb[k + 1] = self.pb[k] + ci.width0
            self.ps[k + 1] = self.ps[k] + nsp
            self.pq[k + 1] = self.pq[k] + cap_q_of(ci, o)
            self.pqg[k + 1] = self.pqg[k] + (max(0, nsp - tdiv(e, 8)) if k + 1 < n else 0)
            self.pc1[k + 1] = self.pc1[k] + (max(0, tdiv(e, 2) - ci.adv) if ci.space == SP_WORD else 0)
            self.pc2[k + 1] = self.pc2[k] + (max(0, gmax - o.g) if ci.space == SP_AUTO else 0)
            self.pc2g[k + 1] = self.pc2g[k] + (max(0, gmax - nsp) if k + 1 < n and nsp > 0 else 0)
            self.ph[k + 1] = self.ph[k] + (1 if ci.han else 0)
            self.pv[k + 1] = self.pv[k] + (1 if ci.vis else 0)
            self.po[k + 1] = self.po[k] + (1 if ci.vis and not ci.han and ci.kind != K_BOX else 0)
            self.pg[k + 1] = self.pg[k] + (1 if k + 1 < n and G[k + 1][2] else 0)
            if ci.vis:
                lv = k
            self.lastvis[k] = lv

    def avail_at(self, i):
        return self.avail0 if i == 0 else self.avail


def end_trims(c, i, t):
    o = c.p.opts
    a = c.p.info[i]
    b = c.p.info[t]
    if i == t:
        if a.kind == K_BOX:
            return ((a.sl - a.cl0) + (a.sr - a.cr0), side_l(a, o) + side_r(a, o))
        return (0, 0)
    w = q = 0
    if a.kind == K_BOX:
        w += a.sl - a.cl0
        q += side_l(a, o)
        if a.centered:
            w += a.sr - a.cr0
            q += side_r(a, o)
    if b.kind == K_BOX:
        w += b.sr - b.cr0
        q += side_r(b, o)
        if b.centered:
            w += b.sl - b.cl0
            q += side_l(b, o)
    return (w, q)


class LM:
    __slots__ = ("w", "capq", "t", "body", "g", "cap1", "cap2", "nvis", "nhan", "nother", "hangw")


def measure(c, i, j, hang):
    jj = j - 1 if hang else j
    t0 = c.lastvis[jj - 1] if jj - 1 >= i else -1
    lm = LM()
    lm.hangw = 0
    if hang:
        h = c.p.info[j - 1]
        lm.hangw = h.face + (h.sl - h.cl0)
    if t0 < i:
        lm.w = lm.capq = lm.cap1 = lm.cap2 = 0
        lm.t, lm.body, lm.g, lm.nvis, lm.nhan, lm.nother = -1, False, 0, 0, 0, 0
        return lm
    t = t0
    tw, tq = end_trims(c, i, t)
    lm.w = c.pb[t + 1] - c.pb[i] + (c.ps[t] - c.ps[i]) - tw
    lm.capq = c.pq[t + 1] - c.pq[i] + (c.pqg[t] - c.pqg[i]) - tq
    lm.cap1 = c.pc1[t] - c.pc1[i + 1] if t > i else 0
    lm.cap2 = c.pc2[t + 1] - c.pc2[i] + (c.pc2g[t] - c.pc2g[i])
    nh = c.ph[t + 1] - c.ph[i]
    lm.t, lm.body, lm.g = t, nh > 0, c.pg[t] - c.pg[i]
    lm.nvis = c.pv[t + 1] - c.pv[i] + (1 if hang else 0)
    lm.nhan, lm.nother = nh, c.po[t + 1] - c.po[i]
    return lm


def density_cost(x, g, e):
    if x <= 0 or g <= 0:
        return 0
    den = g * e
    xr = (8 << 24) if x >= 8 * den else tdiv(x << 24, den)
    sq = (xr * xr) >> 24
    return (1600000 * sq + (1 << 23)) >> 24


def ratio_cost(x, cap, weight):
    if x <= 0 or cap <= 0:
        return 0
    r = (1 << 24) if x >= cap else tdiv(x << 24, cap)
    sq = (r * r) >> 24
    return (weight * sq + (1 << 23)) >> 24


def residual_cost(r, e):
    return 0 if r <= 0 else tdiv(40000 * r, e)


def line_cost(c, i, cd, is_last):
    j, hang, viol = cd
    lm = measure(c, i, j, hang)
    avail = c.avail_at(i)
    cost = 0
    visible = False
    if viol:
        cost += VIOL
    if hang:
        cost += HANG
    if not is_last and lm.nvis <= 1:
        cost += SINGLE
    if lm.w > avail:
        q = lm.w - avail
        if q > lm.capq and not viol:
            cost += VIOL
        cost += density_cost(q, lm.g, c.e) if lm.g > 0 else residual_cost(q, c.e)
    elif not is_last:
        s = avail - lm.w
        s1 = min(s, lm.cap1)
        s2 = min(s - s1, lm.cap2)
        s3 = s - s1 - s2
        cost += ratio_cost(s2, lm.cap2, 25000)
        if s3 > 0:
            if lm.body and lm.g > 0:
                cost += density_cost(s3, lm.g, c.e)
                visible = s3 * 40 > lm.g * c.e
            else:
                cost += residual_cost(s3, c.e)
    return cost, visible


def run_penalty(run):
    return RUN_STEP * (min(run, 3) - 1) if run >= 2 else 0


def last_single(c, i, cd):
    lm = measure(c, i, cd[0], cd[1])
    return lm.nhan == 1 and lm.nother == 0


def legal(c, i, j, seg_end, tier):
    if j >= seg_end:
        return True
    if j <= i:
        return False
    brk = c.p.gaps[j][0]
    if brk < 1 or brk > tier:
        return False
    if c.p.info[j].nostart <= c.kin:
        return False
    a = c.lastvis[j - 1]
    if a >= i and c.p.info[a].noend <= c.kin:
        return False
    return True


def fit_end(c, i, seg_end):
    avail = c.avail_at(i)
    best = i
    j = i + 1
    while j <= seg_end:
        w = measure(c, i, j, False).w
        if w <= avail:
            best = j
        elif w > avail + c.e:
            break
        j += 1
    return best


def prev_legal(c, i, frm, seg_end, tier):
    j = frm
    while j > i:
        if legal(c, i, j, seg_end, tier):
            return j
        j -= 1
    return -1


def squeeze_ends(c, i, frm, seg_end, tier):
    avail = c.avail_at(i)
    near = far = -1
    j = frm + 1
    while j <= seg_end:
        lm = measure(c, i, j, False)
        floor = lm.w - lm.capq
        if floor <= avail:
            if lm.w > avail and legal(c, i, j, seg_end, tier):
                if near < 0:
                    near = j
                far = j
        elif floor > avail + c.e:
            break
        j += 1
    return near, far


def push_squeeze(out, near, far, above):
    if near > above:
        out.append((near, False, False))
    if far > above and far != near:
        out.append((far, False, False))


def is_mark(ci):
    return ci.kind in (K_BOX, K_DASH, K_ELL)


def push_prevs(c, out, i, below, seg_end, tier):
    got = 0
    j = below - 1
    while j > i and got < 2:
        if legal(c, i, j, seg_end, tier):
            out.append((j, False, False))
            got += 1
        j -= 1


def candidates(c, i, seg_end):
    out = []
    avail = c.avail_at(i)
    jfit = fit_end(c, i, seg_end)
    if jfit >= seg_end:
        out.append((seg_end, False, False))
        push_prevs(c, out, i, seg_end, seg_end, 1)
        return out
    tier = 1
    e0 = prev_legal(c, i, jfit, seg_end, 1)
    info = c.p.info
    if jfit > i and info[jfit].tech and info[jfit - 1].tech:
        if e0 < 0 or measure(c, i, e0, False).w * 2 < avail:
            t2 = prev_legal(c, i, jfit, seg_end, 2)
            if t2 > e0:
                tier, e0 = 2, t2
            if e0 < 0 or measure(c, i, e0, False).w * 2 < avail:
                t3 = prev_legal(c, i, jfit, seg_end, 3)
                if t3 > e0:
                    tier, e0 = 3, t3
    if jfit > i and legal(c, i, jfit, seg_end, tier):
        out.append((jfit, False, False))
        push_prevs(c, out, i, jfit, seg_end, tier)
        near, far = squeeze_ends(c, i, jfit, seg_end, tier)
        push_squeeze(out, near, far, jfit)
        return out
    if jfit > i:
        near, far = squeeze_ends(c, i, jfit, seg_end, tier)
        if near > jfit:
            push_squeeze(out, near, far, jfit)
            return out
        if c.hang_on:
            h = jfit
            next_ok = h + 1 >= seg_end or not is_mark(info[h + 1])
            prev_ok = h == i or not is_mark(info[h - 1])
            if info[h].hang and next_ok and prev_ok and legal(c, i, h + 1, seg_end, tier):
                out.append((h + 1, True, False))
                return out
    if e0 > i:
        out.append((e0, False, False))
        push_prevs(c, out, i, e0, seg_end, tier)
        return out
    e3 = prev_legal(c, i, jfit, seg_end, 3)
    if e3 > i:
        out.append((e3, False, False))
        return out
    out.append((jfit if jfit > i else i + 1, False, True))
    return out


def chain_cost(c, s0, s1, lines):
    total = 0
    run = 0
    i = s0
    for k, cd in enumerate(lines):
        is_last = cd[0] >= s1
        lc, vis = line_cost(c, i, cd, is_last)
        run = run + 1 if vis else 0
        total += lc + run_penalty(run)
        if is_last and k >= 1 and last_single(c, i, cd):
            total += LAST_SINGLE
        i = cd[0]
    return total


def greedy_chain(c, s0, s1):
    out = []
    i = s0
    while i < s1:
        cd = candidates(c, i, s1)[0]
        out.append(cd)
        i = cd[0]
    return out


def simulate(c, i, s1, h, run, lines_before):
    total = 0
    k = 0
    while k < h and i < s1:
        cd = candidates(c, i, s1)[0]
        is_last = cd[0] >= s1
        lc, vis = line_cost(c, i, cd, is_last)
        run = run + 1 if vis else 0
        total += lc + run_penalty(run)
        if is_last and lines_before + k >= 1 and last_single(c, i, cd):
            total += LAST_SINGLE
        i = cd[0]
        k += 1
    return total


def lookahead_chain(c, s0, s1):
    out = []
    i = s0
    run = 0
    while i < s1:
        cands = candidates(c, i, s1)
        best = cands[0]
        if c.lookahead and len(cands) > 1:
            best_cost = 0
            for q, cd in enumerate(cands):
                is_last = cd[0] >= s1
                lc, vis = line_cost(c, i, cd, is_last)
                r2 = run + 1 if vis else 0
                tot = lc + run_penalty(r2)
                if is_last and len(out) >= 1 and last_single(c, i, cd):
                    tot += LAST_SINGLE
                tot += simulate(c, cd[0], s1, 2, r2, len(out) + 1)
                if q == 0 or tot < best_cost or (tot == best_cost and cd[0] > best[0]):
                    best, best_cost = cd, tot
        _, vis = line_cost(c, i, best, best[0] >= s1)
        run = run + 1 if vis else 0
        out.append(best)
        i = best[0]
    return out


def relax(c, s0, s1, lines):
    cur = lines
    cur_cost = chain_cost(c, s0, s1, cur)
    li = 0
    while li + 1 < len(cur):
        i = s0 if li == 0 else cur[li - 1][0]
        ln, nx = cur[li], cur[li + 1]
        if ln[1] or ln[2] or nx[1] or nx[2]:
            li += 1
            continue
        avail = c.avail_at(i)
        lm = measure(c, i, ln[0], False)
        if lm.w >= avail or lm.g == 0:
            li += 1
            continue
        s = avail - lm.w
        jn = -1
        j = ln[0] + 1
        while j <= nx[0]:
            if legal(c, i, j, s1, 1):
                jn = j
                break
            j += 1
        if jn < 0:
            li += 1
            continue
        lm2 = measure(c, i, jn, False)
        if lm2.w <= avail:
            ok = True
        else:
            q = lm2.w - avail
            ok = q <= lm2.capq and lm2.g > 0 and q * lm.g <= s * lm2.g
        if ok:
            trial = []
            for k, cd in enumerate(cur):
                if k == li:
                    trial.append((jn, False, False))
                elif k == li + 1:
                    if jn < nx[0]:
                        trial.append(nx)
                else:
                    trial.append(cd)
            tc = chain_cost(c, s0, s1, trial)
            if tc < cur_cost:
                cur, cur_cost = trial, tc
        li += 1
    return cur


def alloc_prop(caps, need):
    total = sum(caps)
    take = min(need, total)
    out = [tdiv(take * cp, total) if total > 0 else 0 for cp in caps]
    rem = take - sum(out)
    q = 0
    while rem > 0 and q < len(caps):
        if out[q] < caps[q]:
            out[q] += 1
            rem -= 1
        q += 1
    return out


def alloc_equal(caps, amount):
    n = len(caps)
    out = [0] * n
    remaining = amount
    rounds = 0
    while remaining > 0 and rounds <= n + 1:
        opn = sum(1 for q in range(n) if out[q] < caps[q])
        if opn == 0:
            break
        share = tdiv(remaining, opn)
        if share == 0:
            q = 0
            while remaining > 0 and q < n:
                if out[q] < caps[q]:
                    out[q] += 1
                    remaining -= 1
                q += 1
            break
        for q in range(n):
            if out[q] < caps[q]:
                d = min(share, caps[q] - out[q])
                out[q] += d
                remaining -= d
        rounds += 1
    return out


def compress_line(c, w, i, t, need):
    o = c.p.opts
    e = c.e
    info = c.p.info
    stage = 2
    while stage <= 7 and need > 0:
        items = []
        for k in range(i, t + 1):
            ci = info[k]
            if stage == 2 and ci.space == SP_WORD and i < k < t:
                cap = max(0, w["spw"][k] - tdiv(e, 4))
                if cap > 0:
                    items.append((cap, k, "space"))
            if stage == 6:
                if k > i and c.p.gaps[k][1] > 0:
                    cap = max(0, w["sp"][k - 1] - tdiv(e, 8))
                    if cap > 0:
                        items.append((cap, k, "gap"))
                if ci.space == SP_AUTO and i < k < t:
                    cap = max(0, w["spw"][k] - tdiv(e, 8))
                    if cap > 0:
                        items.append((cap, k, "space"))
            if ci.kind == K_BOX and ci.stage == stage and (stage != 7 or o.compress_inline_stops):
                rl = ci.sl - w["cl"][k]
                rr = ci.sr - w["cr"][k]
                if ci.centered:
                    if rl + rr > 0:
                        items.append((rl + rr, k, "both"))
                else:
                    if rl > 0:
                        items.append((rl, k, "left"))
                    if rr > 0:
                        items.append((rr, k, "right"))
        if items:
            got = alloc_prop([it[0] for it in items], need)
            for (cap, k, ch), a in zip(items, got):
                ci = info[k]
                if ch == "gap":
                    w["sp"][k - 1] -= a
                elif ch == "left":
                    w["cl"][k] += a
                elif ch == "right":
                    w["cr"][k] += a
                elif ch == "both":
                    rl = ci.sl - w["cl"][k]
                    rr = ci.sr - w["cr"][k]
                    l = min(tdiv(a, 2), rl)
                    r = a - l
                    if r > rr:
                        r = rr
                        l = a - r
                    w["cl"][k] += l
                    w["cr"][k] += r
                else:
                    w["spw"][k] -= a
                need -= a
        stage += 1


def stretch_line(c, w, i, t, s, body):
    o = c.p.opts
    e = c.e
    info = c.p.info
    gaps = c.p.gaps
    gmax = max(o.gmax, o.g)
    rest = s
    ks1 = [k for k in range(i + 1, t) if info[k].space == SP_WORD]
    if ks1 and rest > 0:
        got = alloc_equal([max(0, tdiv(e, 2) - w["spw"][k]) for k in ks1], rest)
        for k, a in zip(ks1, got):
            w["spw"][k] += a
            rest -= a
    items = []
    for k in range(i + 1, t + 1):
        if gaps[k][1] > 0:
            items.append((max(0, gmax - w["sp"][k - 1]), k, True))
        if k < t and info[k].space == SP_AUTO:
            items.append((max(0, gmax - w["spw"][k]), k, False))
    if items and rest > 0:
        got = alloc_equal([it[0] for it in items], rest)
        for (cap, k, isgap), a in zip(items, got):
            if isgap:
                w["sp"][k - 1] += a
            else:
                w["spw"][k] += a
            rest -= a
    if rest > 0 and body:
        g = sum(1 for k in range(i + 1, t + 1) if gaps[k][2])
        if g > 0:
            inc = tdiv(rest, g)
            extra = rest - inc * g
            k = t
            while k > i:
                if gaps[k][2]:
                    add = inc
                    if extra > 0:
                        extra -= 1
                        add = inc + 1
                    w["inc"][k - 1] += add
                k -= 1
            rest = 0
    return rest


def place_line(c, w, i, cd, is_last, li, origin0, cost):
    p = c.p
    o = p.opts
    j, hang, viol = cd
    lm = measure(c, i, j, hang)
    t = lm.t
    avail = c.avail_at(i)
    h = j - 1 if hang else -1
    info = p.info
    for k in range(i, j):
        ci = info[k]
        w["cl"][k] = ci.cl0
        w["cr"][k] = ci.cr0
        w["spw"][k] = o.g if ci.space == SP_AUTO else ci.adv
        w["sp"][k] = 0
        w["inc"][k] = 0
    if t >= i:
        a = info[i]
        if a.kind == K_BOX:
            w["cl"][i] = a.sl
            if a.centered or i == t:
                w["cr"][i] = a.sr
        b = info[t]
        if b.kind == K_BOX:
            w["cr"][t] = b.sr
            if b.centered:
                w["cl"][t] = b.sl
        for k in range(i + 1, t + 1):
            w["sp"][k - 1] = p.gaps[k][1]
    if h >= 0:
        w["cr"][h] = info[h].sr
    if t >= i:
        if lm.w > avail:
            compress_line(c, w, i, t, min(lm.w - avail, lm.capq))
        elif not is_last and lm.w < avail:
            stretch_line(c, w, i, t, avail - lm.w, lm.body)
    x = origin0
    inner_end = origin0
    hang_w = 0
    for k in range(i, j):
        ci = info[k]
        if ci.kind == K_BOX:
            bw = ci.face + (ci.sl - w["cl"][k]) + (ci.sr - w["cr"][k])
        elif ci.kind == K_SPACE:
            bw = 0 if (k > t or k < i) else w["spw"][k]
        elif ci.kind in (K_ZERO, K_HARD):
            bw = 0
        else:
            bw = ci.adv
        if ci.kind == K_SPACE and k > t:
            bw = 0
        w["x"][k] = x
        w["box"][k] = bw
        x += bw
        if k == h:
            hang_w = bw
        if k < t:
            x += w["sp"][k] + w["inc"][k]
        else:
            w["sp"][k] = 0
            w["inc"][k] = 0
        if k == t:
            inner_end = x
    line = C()
    line.raw_end = p.metrics[j - 1][2]
    line.width = inner_end - origin0
    line.hang = hang_w
    line.cost = cost
    return line


def kinsoku_level(n):
    return 1 if n <= 24 else 2 if n <= 32 else 3


def layout(prep, width):
    o = prep.opts
    e = o.em
    n = len(prep.info)
    gn = 1 if (e <= 0 or width < e) else min(tdiv(width, e), 1000000)
    m = gn * e
    rem = max(0, width - m)
    block = tdiv(rem, 2) if o.center_block else 0
    kin = kinsoku_level(gn)
    hang_on = gn < 14
    if o.indent >= 0:
        indent = o.indent
    elif gn < 2:
        indent = 0
    elif gn < 14:
        indent = e
    else:
        indent = 2 * e
    if indent > m - e:
        indent = max(0, m - e)
    c = Ctx(prep, kin, hang_on, m - indent, m, o.lookahead and gn >= 6)
    w = {key: [0] * n for key in ("cl", "cr", "spw", "sp", "inc", "x", "box")}
    lines = []
    total = gtotal = 0
    s0 = 0
    while s0 < n:
        s1 = s0
        while s1 < n and prep.info[s1].kind != K_HARD:
            s1 += 1
        if s1 < n:
            s1 += 1
        g = greedy_chain(c, s0, s1)
        gcost = chain_cost(c, s0, s1, g)
        chosen, ccost = g, gcost
        if c.lookahead:
            la = relax(c, s0, s1, lookahead_chain(c, s0, s1))
            extra = (len(la) - len(g)) * EXTRA_LINE if len(la) > len(g) else 0
            lcost = chain_cost(c, s0, s1, la) + extra
            if lcost <= gcost:
                chosen, ccost = la, lcost
        total += ccost
        gtotal += gcost
        i = s0
        for cd in chosen:
            is_last = cd[0] >= s1
            lc, _ = line_cost(c, i, cd, is_last)
            origin = block + (indent if i == 0 else 0)
            lines.append(place_line(c, w, i, cd, is_last, len(lines), origin, lc))
            i = cd[0]
        s0 = s1
    res = C()
    res.lines, res.cost, res.gcost, res.w, res.n = lines, total, gtotal, w, n
    return res


def fnv(h, v):
    return ((h ^ (v & M64)) * 1099511628211) & M64


def digest(r):
    h = 14695981039346656037
    for ln in r.lines:
        h = fnv(h, ln.raw_end)
        h = fnv(h, ln.width)
        h = fnv(h, ln.hang)
        h = fnv(h, ln.cost)
    w = r.w
    for k in range(r.n):
        h = fnv(h, w["x"][k])
        h = fnv(h, w["box"][k])
        h = fnv(h, w["sp"][k])
        h = fnv(h, w["inc"][k])
    return h


def m0_metrics(text, em):
    return [(s.text, s.raw_start, s.raw_end, m0_advance(s.text, em)) for s in segment(text)]


def main():
    path = sys.argv[1]
    iters = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    with open(path, encoding="utf-8") as f:
        rows = [l for l in f.read().split("\n") if l != ""]
    grids = [8, 12, 16, 20, 28, 36]
    em = 20 * 64
    opts = Opts(em)
    out = []
    for it in range(iters):
        for i, row in enumerate(rows):
            prep = prepare(m0_metrics(row, em), opts)
            for n in grids:
                r = layout(prep, n * em + 300)
                if it == 0:
                    out.append("%d %d %d %d %d %d\n" % (i, n, len(r.lines), r.cost, r.gcost, digest(r)))
    sys.stdout.write("".join(out))


if __name__ == "__main__":
    main()
