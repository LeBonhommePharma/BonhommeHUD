import sys, json
from lupa.lua51 import LuaRuntime, lua_type
def load(path):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(open(path, encoding='utf-8').read())
    def conv(t):
        if lua_type(t) == 'table': return {(k if isinstance(k, str) else ('#%s' % k)): conv(v) for k, v in t.items()}
        return t
    g = lua.globals()
    names = [k for k in ('ElvDB', 'ElvPrivateDB', 'ElvCharacterDB', 'ElvFontDB') if g[k] is not None]
    extra = [str(k) for k in g.keys() if lua_type(g[k]) == 'table' and str(k).startswith('Elv')]
    return {n: conv(g[n]) for n in sorted(set(names + extra))}
A, B = load(sys.argv[1]), load(sys.argv[2])
out = []
out.append('globals in the file: %s' % sorted(A))
assert sorted(A) == sorted(B), 'global set differs'
for n in A:
    if n != 'ElvDB': assert A[n] == B[n], n + ' differs'; out.append('%s: identical' % n)
for k in A['ElvDB']:
    if k != 'profiles': assert A['ElvDB'][k] == B['ElvDB'][k], k; 
out.append('ElvDB outside profiles: identical (profileKeys unchanged: %s)' % sorted(set(A['ElvDB']['profileKeys'].values())))
PA, PB = A['ElvDB']['profiles'], B['ElvDB']['profiles']
assert set(PB) - set(PA) == {'Bonhomme-TV'} and set(PA) <= set(PB)
for p in PA: assert PA[p] == PB[p], p; 
out.append('existing profiles identical: %s' % sorted(PA))
def diff(a, b, path=''):
    d = []
    if isinstance(a, dict) and isinstance(b, dict):
        for k in sorted(set(a) | set(b)):
            if k not in a: d.append((path + '/' + k, '(default)', b[k]))
            elif k not in b: d.append((path + '/' + k, a[k], '(removed)'))
            else: d += diff(a[k], b[k], path + '/' + k)
    elif a != b: d.append((path, a, b))
    return d
D = diff(PB['Bonhomme-HUD2'], PB['Bonhomme-TV'])
out.append('Bonhomme-TV differs from Bonhomme-HUD2 in %d leaf values:' % len(D))
for p, o, n in D: out.append('  %-78s %s -> %s' % (p[1:], json.dumps(o), json.dumps(n)))
# text level: removing the inserted block gives the original back byte for byte
a = open(sys.argv[1], 'rb').read(); b = open(sys.argv[2], 'rb').read()
la, lb = a.split(b'\r\n'), b.split(b'\r\n')
i = next(k for k in range(len(la)) if la[k] != lb[k])
n = len(lb) - len(la)
assert lb[:i] + lb[i + n:] == la, 'outside the inserted block the text differs'
assert lb[i].strip() == b'["Bonhomme-TV"] = {'
out.append('text check: %d lines inserted at line %d; with them removed the file equals the original byte for byte' % (n, i + 1))
print('\n'.join(out)); open('VERIFY.txt', 'w').write('\n'.join(out) + '\n')
