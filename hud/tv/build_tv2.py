# -*- coding: utf-8 -*-
"""From the saved file that holds "Bonhomme-TV": rename it "Bonhomme-TV-Couch" (values unchanged) and add
"Bonhomme-TV-Desk", an exact copy of "Bonhomme-HUD2". Refuses if any character is set to "Bonhomme-TV".
usage: build_tv2.py <ElvUI.lua in> <ElvUI.lua out>
Works on raw bytes: every other line stays byte-identical."""
import sys, re
src, dst = sys.argv[1], sys.argv[2]
raw = open(src, 'rb').read()
nl = b'\r\n' if b'\r\n' in raw else b'\n'
L = raw.split(nl)
def block(name):
    head = ('["%s"] = {' % name).encode()
    hits = [i for i, l in enumerate(L) if l.strip() == head]
    assert len(hits) == 1, '%s: %d blocks' % (name, len(hits))
    a = hits[0]; ind = L[a][:len(L[a]) - len(L[a].lstrip())]
    depth, e = 0, None
    for i in range(a, len(L)):
        t = L[i].strip()
        if t.endswith(b'{'): depth += 1
        elif t in (b'},', b'}'): depth -= 1
        if depth == 0: e = i; break
    assert e is not None and L[e].strip() == b'},'
    return a, e
for n in ('Bonhomme-TV-Couch', 'Bonhomme-TV-Desk'):
    assert not any(l.strip() == ('["%s"] = {' % n).encode() for l in L), n + ' already exists'
uses = [l for l in L if re.search(rb'=\s*"Bonhomme-TV",?\s*$', l)]
assert not uses, 'a character is set to Bonhomme-TV: %d' % len(uses)
assert raw.count(b'"Bonhomme-TV"') == 1, 'Bonhomme-TV named %d times' % raw.count(b'"Bonhomme-TV"')
a, e = block('Bonhomme-TV')
L[a] = L[a].replace(b'["Bonhomme-TV"]', b'["Bonhomme-TV-Couch"]')
h0, h1 = block('Bonhomme-HUD2')
desk = list(L[h0:h1 + 1]); desk[0] = desk[0].replace(b'["Bonhomme-HUD2"]', b'["Bonhomme-TV-Desk"]')
a, e = block('Bonhomme-TV-Couch')
L[e + 1:e + 1] = desk
open(dst, 'wb').write(nl.join(L))
print('lines in/out:', len(raw.split(nl)), len(L), '| desk block lines:', len(desk))
