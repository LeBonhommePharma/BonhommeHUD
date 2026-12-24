# -*- coding: utf-8 -*-
"""Check ElvUI.C.lua against the file it was built from.

usage: python3 -I verify.py <ElvUI.lua before> <ElvUI.lua after> <changes.json> [VERIFY.txt]

Both files are parsed as data (svlib, strict); neither is run. Passes when:
  1 both parse, with the same top-level tables; everything outside ElvDB.profiles is equal (profile keys, ElvPrivateDB);
  2 the Enthalpic profile key points at Bonhomme-TV-Desk, before and after (the key itself is never printed);
  3 the same profiles exist and every profile but Bonhomme-TV-Desk is equal;
  4 the Desk profile differs from its old self in exactly the values of changes.json, each old -> new as listed;
  5 every changed setting is evidenced in the BEFORE file (exact path in some profile, same path under a sibling
    nameplate unit, or r/g/b of a colour table that appears), re-derived here independently of build.py;
  6 as bytes, every line before and after the Desk block is identical; line endings are CRLF in both, none bare.
Exit 0 when all pass, 1 at the first failure."""
import json
import os
import re
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, __import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '..', '..', 'tools'))
import svlib  # noqa: E402

DESK = 'Bonhomme-TV-Desk'


def fail(msg):
    raise SystemExit('verify: FAILED: ' + msg)


def conv(t):
    if isinstance(t, dict):
        return {(k if isinstance(k, str) else '#%s' % (int(k) if isinstance(k, float) and k.is_integer() else k)): conv(v)
                for k, v in t.items()}
    if isinstance(t, float) and t.is_integer():
        return int(t)
    return t


def load(path):
    try:
        return {n: conv(v) for n, v in svlib.load(path).items()}
    except (OSError, ValueError, UnicodeDecodeError) as e:
        fail('%s does not parse: %s' % (os.path.basename(path), e))


def leaves(t, path=''):
    if isinstance(t, dict):
        out = {}
        for k, v in t.items():
            out.update(leaves(v, path + '/' + k if path else k))
        return out
    return {path: t}


def lua_value(text):
    return conv(svlib.loads('X = ' + text)['X'])


def enthalpic(prof_keys):
    v = [p for k, p in prof_keys.items() if 'Enthalpic' in k]
    return v[0] if len(v) == 1 else None


def evidenced(p, all_leaves):
    if p in all_leaves:
        return 'exact'
    parts = p.split('/')
    if len(parts) > 3 and parts[:2] == ['nameplates', 'units']:
        tail = '/'.join(parts[3:])
        if any(q.startswith('nameplates/units/') and q.split('/', 3)[3:] == [tail] for q in all_leaves):
            return 'sibling'
    if parts[-1] in ('r', 'g', 'b'):
        pre = '/'.join(parts[:-1]) + '/'
        if any(q.startswith(pre) for q in all_leaves):
            return 'colour'
    return None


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
    out.append('1 everything outside ElvDB.profiles is equal: ElvPrivateDB, ElvDB.%s (%d profile keys, not printed)'
               % (', ElvDB.'.join(sorted(k for k in A['ElvDB'] if k != 'profiles')), len(A['ElvDB']['profileKeys'])))
    ea, eb = enthalpic(A['ElvDB']['profileKeys']), enthalpic(B['ElvDB']['profileKeys'])
    if ea != DESK or eb != DESK:
        fail('the Enthalpic profile key is %r -> %r, not Desk' % (ea, eb))
    out.append('2 Enthalpic profile key -> %s before and after' % DESK)
    PA, PB = A['ElvDB']['profiles'], B['ElvDB']['profiles']
    if sorted(PA) != sorted(PB):
        fail('the set of profiles changed')
    others = [p for p in PA if p != DESK]
    for p in others:
        if PA[p] != PB[p]:
            fail('profile %r differs' % p)
    out.append('3 %d other profiles equal: %s' % (len(others), ', '.join(sorted(others))))
    la, lb = leaves(PA[DESK]), leaves(PB[DESK])
    diff = {p: (la.get(p, '(absent)'), lb.get(p, '(absent)')) for p in set(la) | set(lb)
            if la.get(p, '(absent)') != lb.get(p, '(absent)')}
    want = {c['path']: c for c in changes}
    if set(diff) != set(want):
        fail('Desk differs in %s; changes.json lists %d' % (sorted(set(diff) ^ set(want))[:6], len(want)))
    for p, (o, n) in sorted(diff.items()):
        c = want[p]
        wo = '(absent)' if c['old'].startswith('(absent') else lua_value(c['old'])
        if o != wo or n != lua_value(c['new']):
            fail('%s is %r -> %r, changes.json says %s -> %s' % (p, o, n, c['old'], c['new']))
    out.append('4 Desk differs from its old self in exactly the %d values of changes.json, each as listed:' % len(diff))
    all_leaves = set()
    for body in PA.values():
        all_leaves |= set(leaves(body))
    counts = {}
    for p, (o, n) in sorted(diff.items()):
        ev = evidenced(p, all_leaves)
        if ev is None:
            fail('%s is not evidenced in the before file' % p)
        if ev != want[p].get('evidence'):
            fail('%s: evidence %s here, %s in changes.json' % (p, ev, want[p].get('evidence')))
        counts[ev] = counts.get(ev, 0) + 1
        out.append('    %-58s %-9s -> %-9s [%s]' % (p, json.dumps(o), json.dumps(n), ev))
    out.append('5 every changed setting is evidenced in the before file: %s' % counts)
    with open(before, 'rb') as f:
        a = f.read()
    with open(after, 'rb') as f:
        b = f.read()
    for name, raw in (('before', a), ('after', b)):
        if b'\r\n' not in raw or b'\n' in raw.replace(b'\r\n', b''):
            fail('%s: line endings are not pure CRLF' % name)
    la_, lb_ = a.split(b'\r\n'), b.split(b'\r\n')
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
    xa, xb = end(la_, ia[0]), end(lb_, ib[0])
    if la_[:ia[0]] != lb_[:ib[0]]:
        fail('a line before the Desk block differs')
    if la_[xa + 1:] != lb_[xb + 1:]:
        fail('a line after the Desk block differs')
    out.append('6 bytes: %d lines before and %d lines after the Desk block identical; Desk block %d -> %d lines; '
               'pure CRLF in both; ends with CRLF: %s/%s'
               % (ia[0], len(la_) - xa - 1, xa - ia[0] + 1, xb - ib[0] + 1, a.endswith(b'\r\n'), b.endswith(b'\r\n')))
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
