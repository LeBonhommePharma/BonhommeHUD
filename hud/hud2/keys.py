import json, re, sys
E = json.load(open('ElvDB.json'))
want = sys.argv[1:]
def walk(n, path):
    if isinstance(n, dict):
        for k, v in n.items():
            p = path + [str(k)]
            for w in want:
                if re.search(w, str(k), re.I):
                    t = json.dumps(v, ensure_ascii=False, sort_keys=True)
                    print('/'.join(p), '=', t[:300])
                    break
            walk(v, p)
walk(E['profiles'], [])
