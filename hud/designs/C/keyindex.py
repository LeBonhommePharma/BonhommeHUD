"""Key evidence index: every setting path present in any ElvDB profile of LP's saved file (and ElvPrivateDB/global).
Profile names are printed; profile keys (character+realm) never are."""
import sys, re
sys.path.insert(0, __import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '..', '..', 'tools'))
import svlib

def flat(x, p=()):
    if isinstance(x, dict):
        for k, v in x.items():
            kk = str(int(k)) if isinstance(k, float) and k.is_integer() else str(k)
            yield from flat(v, p + (kk,))
    else:
        yield p, x

def index(path):
    d = svlib.load(path)
    idx = {}   # path tuple -> {profile: value}
    for prof, body in d['ElvDB']['profiles'].items():
        for p, v in flat(body):
            idx.setdefault(p, {})[prof] = v
    return d, idx

if __name__ == '__main__':
    d, idx = index(sys.argv[1])
    pat = re.compile(sys.argv[2], re.I)
    for p in sorted(idx):
        s = '/'.join(p)
        if pat.search(s):
            vals = idx[p]
            print(s, '|', {k: vals[k] for k in list(vals)[:4]})
