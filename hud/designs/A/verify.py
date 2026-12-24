# -*- coding: utf-8 -*-
"""Check ElvUI.A.lua against the file it was built from.

usage: python3 verify A.py <ElvUI.lua before> <ElvUI.lua after> <changes.json> [VERIFY.txt]

Both files are parsed as data (svlib, strict); neither is run. Passes when:
  1 both parse, with the same top-level tables, and everything outside ElvDB.profiles is equal (profile keys included);
  2 the same profiles exist, and every profile but "Bonhomme-TV-Desk" is equal;
  3 the Desk profile differs from its old self in exactly the values of changes.json, each old -> new as listed;
  4 as text, every line before and after the Desk block is byte-identical, and the line endings are unchanged.
The report prints profile names and setting paths only: never the profile keys (they hold character and realm names).
Exit 0 when every check passes, 1 at the first failure."""
import json
import os
import re
import sys

sys.dont_write_bytecode = True
for cand in (os.environ.get('BONHOMME_TOOLS') or '', __import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '..', '..', 'tools')):
    if cand and os.path.isfile(os.path.join(cand, 'svlib.py')):
        sys.path.insert(0, cand)
        break
import svlib  # noqa: E402

DESK = 'Bonhomme-TV-Desk'


def fail(msg):
    raise SystemExit('verify A: FAILED: ' + msg)


def conv(t):
    if isinstance(t, dict):
        return {(k if isinstance(k, str) else '#%s' % (int(k) if isinstance(k, float) and k.is_integer() else k)): conv(v) for k, v in t.items()}
    if isinstance(t, float) and t.is_integer():
        return int(t)
    return t


def load(path):
    try:
        return {n: conv(v) for n, v in svlib.load(path).items()}
    except (OSError, ValueError, UnicodeDecodeError) as e:
        fail('%s does not parse as saved-variables data: %s' % (os.path.basename(path), e))


def leaves(t, path=''):
    if isinstance(t, dict):
        out = {}
        for k, v in t.items():
            out.update(leaves(v, path + '/' + k if path else k))
        return out
    return {path: t}


def lua_value(text):
    v = svlib.loads('X = ' + text)['X']
    return conv(v)


def verify(before, after, changes):
    out = []
    A, B = load(before), load(after)
    if sorted(A) != sorted(B):
        fail('the top-level tables differ')
    out.append('1 both files parse (strict, not run); tables: %s' % ', '.join(sorted(A)))
    for n in A:
        if n != 'ElvDB' and A[n] != B[n]:
            fail(n + ' differs')
    for k in set(A['ElvDB']) | set(B['ElvDB']):
        if k != 'profiles' and A['ElvDB'].get(k) != B['ElvDB'].get(k):
            fail('ElvDB.%s differs' % k)
    out.append('1 everything outside ElvDB.profiles is equal, profile keys included (%d keys, not printed)' % len(A['ElvDB']['profileKeys']))
    PA, PB = A['ElvDB']['profiles'], B['ElvDB']['profiles']
    if sorted(PA) != sorted(PB):
        fail('the set of profiles changed')
    others = [p for p in PA if p != DESK]
    for p in others:
        if PA[p] != PB[p]:
            fail('profile %r differs' % p)
    out.append('2 %d other profiles equal: %s' % (len(others), ', '.join(sorted(others))))
    ent = [k for k in B['ElvDB']['profileKeys'] if k.endswith('Enthalpic')]
    if len(ent) != 1 or B['ElvDB']['profileKeys'][ent[0]] != DESK:
        fail('the Enthalpic profile key is not on ' + DESK)
    out.append('2 the Enthalpic profile key is on %s (unchanged)' % DESK)
    la, lb = leaves(PA[DESK]), leaves(PB[DESK])
    diff = {p: (la.get(p, '(absent)'), lb.get(p, '(absent)')) for p in set(la) | set(lb) if la.get(p, '(absent)') != lb.get(p, '(absent)')}
    want = {c['path']: c for c in changes}
    if set(diff) != set(want):
        fail('Desk differs in %s, changes.json lists %s' % (sorted(set(diff) ^ set(want))[:6], len(want)))
    for p, (o, n) in sorted(diff.items()):
        c = want[p]
        wo = '(absent)' if c['old'].startswith('(absent') else lua_value(c['old'])
        if o != wo or n != lua_value(c['new']):
            fail('%s is %r -> %r, changes.json says %s -> %s' % (p, o, n, c['old'], c['new']))
    out.append('3 Desk differs from its old self in exactly the %d values of changes.json, each as listed:' % len(diff))
    for p, (o, n) in sorted(diff.items()):
        out.append('    %-62s %s -> %s' % (p, json.dumps(o), json.dumps(n)))
    with open(before, 'rb') as f:
        a = f.read()
    with open(after, 'rb') as f:
        b = f.read()
    if (b'\r\n' in a) != (b'\r\n' in b):
        fail('line endings changed')
    nl = b'\r\n' if b'\r\n' in a else b'\n'
    la_, lb_ = a.split(nl), b.split(nl)
    head = ('["%s"] = {' % DESK).encode()
    ia = [i for i, l in enumerate(la_) if l.strip() == head]
    ib = [i for i, l in enumerate(lb_) if l.strip() == head]
    if len(ia) != 1 or len(ib) != 1 or ia[0] != ib[0]:
        fail('the Desk block is not found once at the same line')

    def end(L, s):
        d = 0
        for j in range(s, len(L)):
            t = re.sub(rb'"(?:\\.|[^"\\])*"', b'""', L[j])
            d += t.count(b'{') - t.count(b'}')
            if d == 0:
                return j
        fail('unbalanced Desk block')
    ea, eb = end(la_, ia[0]), end(lb_, ib[0])
    if la_[:ia[0]] != lb_[:ib[0]]:
        fail('a line before the Desk block differs')
    if la_[ea + 1:] != lb_[eb + 1:]:
        fail('a line after the Desk block differs')
    out.append('4 text: %d lines before and %d lines after the Desk block are byte-identical; Desk block %d -> %d lines; line endings %s'
               % (ia[0], len(la_) - ea - 1, ea - ia[0] + 1, eb - ib[0] + 1, 'CRLF' if nl == b'\r\n' else 'LF'))
    # 5 the values are the ones the design intends (build.CHANGES), not only the ones changes.json lists
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import build
    intended = {'/'.join([build.norm(k) for k in c[0]] + [c[1]]): c[2] for c in build.CHANGES}
    if set(intended) != set(want):
        fail('changes.json and build.CHANGES list different paths')
    for p, v in intended.items():
        if lb.get(p) != lua_value(v):
            fail('%s is %r, the design says %s' % (p, lb.get(p), v))
    out.append('5 every Desk value is the one the design intends (%d values, read back from the parsed output)' % len(intended))
    out.append('PASS')
    return out


if __name__ == '__main__':
    if len(sys.argv) not in (4, 5):
        raise SystemExit(__doc__)
    with open(sys.argv[3], encoding='utf-8') as f:
        ch = json.load(f)
    lines = verify(sys.argv[1], sys.argv[2], ch)
    text = '\n'.join(lines) + '\n'
    print(text, end='')
    if len(sys.argv) == 5:
        tmp = sys.argv[4] + '.tmp'
        with open(tmp, 'w', encoding='utf-8') as f:
            f.write(text)
        os.replace(tmp, sys.argv[4])
