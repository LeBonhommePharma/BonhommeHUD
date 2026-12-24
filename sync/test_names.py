"""BonhommeSync with Forever's two-part names: three characters who share a first name keep three records.
Runs the same mock game as test_bsync.py (its harness is reused by reading the file up to its first test).
Usage: test_names.py [BonhommeSync.lua]   (default: this folder's copy). Exit 0 when all checks pass."""
import json, os, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
SRC_PATH = sys.argv[1] if len(sys.argv) > 1 else next(p for p in (os.path.join(HERE, 'BonhommeSync', 'BonhommeSync.lua'), os.path.join(HERE, '..', 'addons', 'BonhommeSync', 'BonhommeSync.lua')) if os.path.isfile(p))
harness = open(os.path.join(HERE, 'test_bsync.py'), encoding='utf-8').read().split('# ---- 1. priest')[0]
ns = {'__name__': 'harness', '__file__': os.path.join(HERE, 'test_bsync.py')}
exec(harness, ns)
lua, ev, load, fire = ns['lua'], ns['ev'], ns['load'], ns['fire']
SRC = open(SRC_PATH, encoding='utf-8').read()
res = []
def check(name, got, want):
    ok = got == want
    res.append(ok)
    print(('ok   ' if ok else 'FAIL ') + name + ('' if ok else '\n       got  %r\n       want %r' % (got, want)))

THREE = (('Entropic', 'Priest', 'PRIEST', 'Undead', 12), ('Enthalpic', 'Paladin', 'PALADIN', 'Undead', 20), ('Energetic', 'Shaman', 'SHAMAN', 'Tauren', 10))
def session(sur, cls, cf, race, lvl, unitname):
    lua.execute('who = { name = "x", class = "%s", classFile = "%s", race = "%s", level = %d, xp = 10, xpMax = 1000, rested = 0, money = 5, zone = "Durotar", sub = "" }' % (cls, cf, race, lvl))
    lua.execute(ns['MAINLINE'])
    lua.execute('function UnitName() %s end' % unitname.replace('SUR', sur))
    lua.execute('function UnitGUID(u) if u == "player" then return "Player-4701-0%s" end end' % {'Entropic': 'A1B2C3D', 'Enthalpic': 'B2C3D4E', 'Energetic': 'C3D4E5F'}[sur])
    load(SRC)
    return [fire(e)[0] for e in ('ADDON_LOADED', 'PLAYER_LOGIN', 'PLAYER_ENTERING_WORLD', 'PLAYER_LOGOUT')] if fire('ADDON_LOADED', 'BonhommeSync')[0] else [False]

def records():
    return lua.eval('(function() local t = {} for k, c in pairs(BonhommeSyncDB.characters) do t[#t + 1] = k .. "=" .. tostring(c.classFile) .. "/" .. tostring(c.level) end table.sort(t) return table.concat(t, ";") end)()')

for label, unitname, keyfmt in (('two values: first name, surname', 'return "Bonhomme", "SUR"', 'Bonhomme %s'),
                                 ('one value holding both names', 'return "Bonhomme SUR"', 'Bonhomme %s'),
                                 ('surname given as an empty second value', 'return "SUR", ""', '%s'),
                                 ('one value only (other clients)', 'return "SUR"', '%s')):
    lua.execute('BonhommeSyncDB = nil')
    oks = []
    for sur, cls, cf, race, lvl in THREE:
        oks += session(sur, cls, cf, race, lvl, unitname)
    want = ';'.join(sorted('%s=%s/%d' % (keyfmt % sur, cf, lvl) for sur, cls, cf, race, lvl in THREE))
    check('%s: no handler error' % label, all(oks), True)
    import re as _re
    got = sorted(records().split(';')) if records() else []
    def norm(entry):
        k, rest = entry.split('=', 1)
        return _re.sub(r' #[0-9A-Fa-f]{1,8}$', '', k) + '=' + rest, bool(_re.search(r' #[0-9A-Fa-f]{1,8}$', k))
    plain = ';'.join(sorted(norm(e)[0] for e in got))
    tagged = [norm(e)[1] for e in got]
    check('%s: three records with the right class and level' % label, plain, want)
    check('%s: keys are distinct' % label, len(set(got)) == 3, True)
    if label != 'two values: first name, surname':
        print('     keys:', ', '.join(e.split('=')[0] for e in got))

# the first case once more, for the fields and the exporter
lua.execute('BonhommeSyncDB = nil')
for sur, cls, cf, race, lvl in THREE:
    session(sur, cls, cf, race, lvl, 'return "Bonhomme", "SUR"')
C = '(BonhommeSyncDB.characters["Bonhomme Entropic"] or {})'
check('name fields: full name, first name, surname', [ev(C + '.name'), ev(C + '.firstName'), ev(C + '.surname')], ['Bonhomme Entropic', 'Bonhomme', 'Entropic'])
d = tempfile.mkdtemp()
open(os.path.join(d, 'BonhommeSync.lua'), 'w', encoding='utf-8').write(lua.eval('serialize("BonhommeSyncDB", BonhommeSyncDB)'))
p = subprocess.run([sys.executable, os.path.join(HERE, 'bsync_export.py'), os.path.join(d, 'BonhommeSync.lua'), os.path.join(d, 'state.json')], capture_output=True, text=True)
state = json.load(open(os.path.join(d, 'state.json'), encoding='utf-8')) if p.returncode == 0 else {}
check('exporter: exit 0 and three characters in the JSON', (p.returncode, sorted((state.get('characters') or {}).keys())), (0, ['Bonhomme Energetic', 'Bonhomme Enthalpic', 'Bonhomme Entropic']))
print('%d of %d checks pass' % (sum(res), len(res)))
sys.exit(0 if all(res) else 1)
