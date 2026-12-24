# -*- coding: utf-8 -*-
"""Check ElvUI.Bplus.lua against the file it was built from.

usage: python3 -I verify.py <ElvUI.lua before> <ElvUI.lua after> <changes.json> [VERIFY.txt]

Both files are parsed as data (svlib, strict); neither is run. Passes when:
  1 both parse, with the same top-level tables, and everything outside ElvDB.profiles is equal (profile keys included);
  2 the Enthalpic profile key points at Bonhomme-TV-Desk in both files;
  3 the same profiles exist, and every profile but Bonhomme-TV-Desk is equal;
  4 the Desk profile differs from its old self in exactly the values of changes.json, each old -> new as listed;
  5 evidence: every E1 path exists in some profile of the input; every E2 path has its colour table or a sibling
    nameplate unit's same key in the input;
  6 as text: every line before and after the Desk block is byte-identical, CRLF throughout, no bare LF.
The report prints profile names and setting paths only, never a profile key (they hold character and realm names)."""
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
        return {(k if isinstance(k, str) else '#%s' % (int(k) if isinstance(k, float) and k.is_integer() else k)): conv(v) for k, v in t.items()}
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


def tables(t, path=''):
    out = set()
    if isinstance(t, dict):
        if path:
            out.add(path)
        for k, v in t.items():
            out |= tables(v, path + '/' + k if path else k)
    return out


def lua_value(text):
    return conv(svlib.loads('X = ' + text)['X'])


def verify(before, after, changes):
    out = []
    A, B = load(before), load(after)
    if sorted(A) != sorted(B):
        fail('top-level tables differ')
    for n in A:
        if n != 'ElvDB' and A[n] != B[n]:
            fail(n + ' differs')
    for k in set(A['ElvDB']) | set(B['ElvDB']):
        if k != 'profiles' and A['ElvDB'].get(k) != B['ElvDB'].get(k):
            fail('ElvDB.%s differs' % k)
    out.append('1 PASS both parse (strict, not run); tables %s; everything outside ElvDB.profiles equal (%d profile keys, not printed)'
               % (', '.join(sorted(A)), len(A['ElvDB']['profileKeys'])))
    for X, nm in ((A, 'before'), (B, 'after')):
        v = {val for key, val in X['ElvDB']['profileKeys'].items() if 'Enthalpic' in key}
        if v != {DESK}:
            fail('Enthalpic profile key %s is not %s' % (nm, DESK))
    out.append('2 PASS Enthalpic profile key -> %s, before and after' % DESK)
    PA, PB = A['ElvDB']['profiles'], B['ElvDB']['profiles']
    if sorted(PA) != sorted(PB):
        fail('the set of profiles changed')
    others = [p for p in PA if p != DESK]
    for p in others:
        if PA[p] != PB[p]:
            fail('profile %r differs' % p)
    out.append('3 PASS %d other profiles equal: %s' % (len(others), ', '.join(sorted(others))))
    la, lb = leaves(PA[DESK]), leaves(PB[DESK])
    diff = {p: (la.get(p, '(absent)'), lb.get(p, '(absent)')) for p in set(la) | set(lb) if la.get(p, '(absent)') != lb.get(p, '(absent)')}
    want = {c['path']: c for c in changes}
    if len(want) != len(changes):
        fail('changes.json lists a path twice')
    if set(diff) != set(want):
        fail('Desk differs in %s; changes.json differs there' % sorted(set(diff) ^ set(want))[:6])
    for p, (o, n) in sorted(diff.items()):
        c = want[p]
        wo = '(absent)' if c['old'].startswith('(absent') else lua_value(c['old'].replace('true', 'true'))
        if isinstance(wo, float) and not isinstance(o, float):
            o = float(o)
        if o != wo and not (isinstance(o, (int, float)) and isinstance(wo, (int, float)) and abs(o - wo) < 1e-12):
            fail('%s old is %r, changes.json says %s' % (p, o, c['old']))
        if n != lua_value(c['new']):
            fail('%s new is %r, changes.json says %s' % (p, n, c['new']))
    out.append('4 PASS Desk differs from its old self in exactly the %d values of changes.json, each old -> new as listed' % len(diff))
    # 5 evidence in the input file
    allleaf, alltab = set(), set()
    for prof in PA.values():
        allleaf |= set(leaves(prof))
        alltab |= tables(prof)
    e1 = e2 = 0
    for c in changes:
        p = c['path']
        if c['evidence'].startswith('E1'):
            if p not in allleaf:
                fail('E1 path %s is not in any profile of the input' % p)
            e1 += 1
        else:
            parent = p.rsplit('/', 1)[0]
            sib = [re.sub(r'^nameplates/units/[A-Z_]+/', 'nameplates/units/%s/' % u, p) for u in ('ENEMY_PLAYER', 'FRIENDLY_PLAYER', 'FRIENDLY_NPC', 'PLAYER')] + [re.sub(r'^unitframe/units/[a-z]+/', 'unitframe/units/player/', p)]
            if parent not in alltab and not any(s in allleaf for s in sib if s != p):
                fail('E2 path %s has neither its table nor a sibling unit key in the input' % p)
            e2 += 1
    out.append('5 PASS evidence: %d E1 paths found verbatim in a profile of the input; %d E2 paths have their colour table or a sibling unit key' % (e1, e2))
    with open(before, 'rb') as f:
        a = f.read()
    with open(after, 'rb') as f:
        b = f.read()
    if b.count(b'\n') != b.count(b'\r\n') or a.count(b'\n') != a.count(b'\r\n'):
        fail('a bare LF line ending')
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
    ea, eb = end(la_, ia[0]), end(lb_, ib[0])
    if la_[:ia[0]] != lb_[:ib[0]] or la_[ea + 1:] != lb_[eb + 1:]:
        fail('a line outside the Desk block differs')
    out.append('6 PASS text: %d lines before and %d after the Desk block byte-identical; Desk block %d -> %d lines; CRLF throughout (%d line ends), no bare LF'
               % (ia[0], len(la_) - ea - 1, ea - ia[0] + 1, eb - ib[0] + 1, b.count(b'\r\n')))
    out.append('values (path: old -> new):')
    for p, (o, n) in sorted(diff.items()):
        out.append('    %-58s %s -> %s' % (p, json.dumps(o), json.dumps(n)))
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
