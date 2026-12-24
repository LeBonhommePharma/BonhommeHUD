#!/usr/bin/env python3
"""Tries bsync_read.py on saved files produced by the pad harness and the guide harness."""
import io, contextlib, json, os, subprocess, sys, tempfile
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def harness(path, cut):
    ns = {'__file__': path, '__name__': 'harness'}
    with contextlib.redirect_stdout(io.StringIO()):
        exec(open(path, encoding='utf-8').read().split(cut)[0], ns)
    return ns
pad = harness(os.path.join(REPO, 'docs', 'checklist', 'pad_lines.py'), '\nfor name, line in')
READ = os.path.join(REPO, 'sync', 'bsync_read.py')
res = []
def check(name, ok): res.append(ok); print('ok  ' if ok else 'FAIL', name)
def sync_file(d, **kw):
    lua = pad['game'](**{k: v for k, v in kw.items() if k in ('pad_api', 'devices', 'frame_api')})
    if kw.get('p1', True): pad['run'](lua, pad['P1'])
    if kw.get('p2', True): pad['run'](lua, pad['P2'])
    for b in kw.get('presses', []):
        if lua.eval('handlers.OnGamePadButtonDown ~= nil'): lua.eval('function(b) handlers.OnGamePadButtonDown(nil, b) end')(b)
    open(d + '/BonhommeSync.lua', 'w', encoding='utf-8').write(lua.eval('serialize("BonhommeSyncDB", BonhommeSyncDB)'))
    p = subprocess.run([sys.executable, os.path.join(REPO, 'sync', 'bsync_export.py'), d + '/BonhommeSync.lua', d + '/state.json'], capture_output=True, text=True)
    assert p.returncode == 0, p.stderr
def read(d, guide=False):
    p = subprocess.run([sys.executable, READ, d + '/state.json'] + ([d + '/BonhommeGuide.lua'] if guide else []), capture_output=True, text=True)
    return p.returncode, p.stdout, p.stderr

d = tempfile.mkdtemp(); sync_file(d, presses=pad['ORDER'])
rc, out, err = read(d); print(out)
check('all 15 presses: exit 0, device named, 15 of 15, A mapped to the first name', rc == 0 and 'Pro Controller' in out and '15 presses of 15' in out and 'A        -> ' + pad['ORDER'][0] in out and 'twice' not in out)
d = tempfile.mkdtemp(); sync_file(d, presses=pad['ORDER'][:14] + [pad['ORDER'][0]])
rc, out, err = read(d); check('a repeated name is called out', 'came twice: ' + pad['ORDER'][0] in out)
d = tempfile.mkdtemp(); sync_file(d, pad_api=False)
rc, out, err = read(d); print(out); check('no pad API: says the API is missing, no crash', rc == 0 and 'missing on this client' in out)
d = tempfile.mkdtemp(); sync_file(d, devices=0)
rc, out, err = read(d); check('API present, no pad seen', rc == 0 and 'sees no pad' in out)
d = tempfile.mkdtemp(); sync_file(d, frame_api=False)
rc, out, err = read(d); print(out); check('frames cannot take pad buttons', rc == 0 and ('EnableGamePadButton missing' in out or 'capture line was not run' in out))
d = tempfile.mkdtemp(); sync_file(d, p1=False, p2=False)
rc, out, err = read(d); check('no test run at all', rc == 0 and 'no test in this file' in out)

print('%d of %d' % (sum(res), len(res))); sys.exit(0 if all(res) else 1)
