"""Check a built ElvUI settings file against the one it was built from.

usage: verify_hud2.py <ElvUI.lua before> <ElvUI.lua after> [report.txt]

Both files are parsed as data; neither is run. The check passes when:
  the same top-level tables are in both; everything outside ElvDB.profiles is equal; every profile of the first file is
  equal in the second; the second has exactly one more profile, "Bonhomme-HUD2"; and, as text, removing the inserted
  lines from the second file gives the first one back byte for byte.
The report (what differs between "Bonhomme-HUD" and "Bonhomme-HUD2") goes to the screen and, if a third argument is given,
to that file. Exit code 0 when every check passes, 1 with one line saying which failed.

`svlib` is looked for beside this script, in ./tools, in $BONHOMME_TOOLS, then in the repository checkout.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
for cand in (HERE, os.path.join(HERE, 'tools'), os.environ.get('BONHOMME_TOOLS') or '', __import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '..', 'tools')):
    if cand and os.path.isfile(os.path.join(cand, 'svlib.py')):
        sys.path.insert(0, cand)
        break
import svlib  # noqa: E402


def fail(msg):
    raise SystemExit('verify_hud2: FAILED: ' + msg)


def load(path):
    try:
        g = svlib.load(path)
    except (OSError, ValueError, UnicodeDecodeError) as e:
        fail('%s is not readable saved-variables data: %s' % (os.path.basename(path), e))

    def conv(t):
        if isinstance(t, dict):
            return {(k if isinstance(k, str) else '#%s' % (int(k) if isinstance(k, float) and k.is_integer() else k)): conv(v) for k, v in t.items()}
        if isinstance(t, float) and t.is_integer():
            return int(t)
        return t
    return {n: conv(v) for n, v in g.items()}


def diff(a, b, path=''):
    d = []
    if isinstance(a, dict) and isinstance(b, dict):
        for k in sorted(set(a) | set(b)):
            if k not in a:
                d.append((path + '/' + k, '(default)', b[k]))
            elif k not in b:
                d.append((path + '/' + k, a[k], '(removed)'))
            else:
                d += diff(a[k], b[k], path + '/' + k)
    elif a != b:
        d.append((path, a, b))
    return d


def verify(before, after):
    A, B = load(before), load(after)
    out = ['globals in the file: %s' % sorted(A)]
    if sorted(A) != sorted(B):
        fail('the two files do not hold the same top-level tables')
    if 'ElvDB' not in A or 'profiles' not in A['ElvDB']:
        fail('no ElvDB.profiles in the first file')
    for n in sorted(A):
        if n != 'ElvDB':
            if A[n] != B[n]:
                fail(n + ' differs')
            out.append('%s: identical' % n)
    for k in A['ElvDB']:
        if k != 'profiles' and A['ElvDB'][k] != B['ElvDB'].get(k):
            fail('ElvDB.%s differs' % k)
    out.append('ElvDB outside profiles: identical (profileKeys unchanged: %s)' % sorted(set(A['ElvDB']['profileKeys'].values())))
    PA, PB = A['ElvDB']['profiles'], B['ElvDB']['profiles']
    if set(PB) - set(PA) != {'Bonhomme-HUD2'} or not set(PA) <= set(PB):
        fail('the second file must have every profile of the first plus "Bonhomme-HUD2", and no other')
    for p in PA:
        if PA[p] != PB[p]:
            fail('existing profile %r differs' % p)
    out.append('existing profiles identical: %s' % sorted(PA))
    D = diff(PB['Bonhomme-HUD'], PB['Bonhomme-HUD2'])
    out.append('Bonhomme-HUD2 differs from Bonhomme-HUD in %d leaf values:' % len(D))
    for p, o, n in D:
        out.append('  %-78s %s -> %s' % (p[1:], json.dumps(o), json.dumps(n)))
    # text level: removing the inserted block gives the original back byte for byte
    with open(before, 'rb') as f:
        a = f.read()
    with open(after, 'rb') as f:
        b = f.read()
    la, lb = a.split(b'\r\n'), b.split(b'\r\n')
    i = next((k for k in range(min(len(la), len(lb))) if la[k] != lb[k]), None)
    n = len(lb) - len(la)
    if i is None or n <= 0 or lb[:i] + lb[i + n:] != la:
        fail('outside the inserted block the text differs')
    if lb[i].strip() != b'["Bonhomme-HUD2"] = {':
        fail('the inserted block does not start with the new profile')
    out.append('text check: %d lines inserted at line %d; with them removed the file equals the original byte for byte' % (n, i + 1))
    return out


if __name__ == '__main__':
    if len(sys.argv) not in (3, 4):
        raise SystemExit(__doc__)
    lines = verify(sys.argv[1], sys.argv[2])
    print('\n'.join(lines))
    if len(sys.argv) > 3:
        with open(sys.argv[3], 'w', encoding='utf-8') as f:
            f.write('\n'.join(lines) + '\n')
