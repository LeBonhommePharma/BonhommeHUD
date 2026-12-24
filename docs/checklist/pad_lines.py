"""Checks the two chat lines of the pad test before they go to LP.
What this proves: each line fits the 255-character chat box, compiles as Lua 5.1, behaves as intended
against a stand-in for the game API, and its result survives the saved-file round trip through
bsync_export.py. What it cannot prove: that the Forever client has these calls or sees the pad.

usage: pad_lines.py [<bsync folder>]
The folder holds test_bsync.py (for its saved-file writer) and bsync_export.py. It is the first argument, or
$BONHOMME_BSYNC, or the folder "bsync" beside this script's folder, or the repository's sync folder."""
import json, subprocess, sys, tempfile, os, re
from lupa import lua51
from lupa.lua51 import LuaRuntime

P1 = '/run local p,G={v=1},C_GamePad BonhommeSyncDB.pad=p p.on=C_CVar.GetCVar("GamePadEnable") p.ids=G.GetAllDeviceIDs() print("pad devices:",#p.ids) p.dev={} for _,i in ipairs(p.ids) do p.dev[i]=G.GetDeviceRawState(i) end print("pad saved")'
P2 = '/run local p=BonhommeSyncDB.pad or {} BonhommeSyncDB.pad=p p.btn={} local f=CreateFrame("Frame") f:EnableGamePadButton(true) f:SetScript("OnGamePadButtonDown",function(_,b) tinsert(p.btn,b) print("pad:",#p.btn,b) end) p.ok=1'
SHOT = '/run Screenshot()'
ORDER = ['PAD2', 'PAD1', 'PAD3', 'PADBACK', 'PADRTRIGGER', 'PAD4', 'PADLTRIGGER', 'PADRSHOULDER', 'PADLSHOULDER', 'PADLSTICK', 'PADFORWARD', 'PADDUP', 'PADDRIGHT', 'PADDDOWN', 'PADDLEFT']

HERE = os.path.dirname(os.path.abspath(__file__))
BSYNC = next((d for d in (sys.argv[1] if len(sys.argv) > 1 else '', os.environ.get('BONHOMME_BSYNC') or '', os.path.join(HERE, '..', 'bsync'), os.path.join(HERE, '..', '..', 'sync'))
              if d and os.path.isfile(os.path.join(d, 'bsync_export.py')) and os.path.isfile(os.path.join(d, 'test_bsync.py'))), None)
if not BSYNC:
    sys.exit('pad_lines: give the folder that holds test_bsync.py and bsync_export.py')
SER = open(os.path.join(BSYNC, 'test_bsync.py'), encoding='utf-8').read()
SER = SER[SER.index("SER = r'''") + len("SER = r'''"):]
SER = SER[:SER.index("'''")]

res = []
def check(name, got, want=True):
    ok = got == want
    res.append(ok)
    print(('ok   ' if ok else 'FAIL ') + name + ('' if ok else '   got %r, want %r' % (got, want)))

def game(pad_api=True, devices=1, frame_api=True):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute('printed = {} print = function(...) local t = {} for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end printed[#printed + 1] = table.concat(t, " ") end')
    lua.execute('tinsert = table.insert  BonhommeSyncDB = { schema = 1, addon = "1.0.0", characters = {} }  C_CVar = { GetCVar = function(n) return n == "GamePadEnable" and "1" or nil end }')
    lua.execute('handlers = {} CreateFrame = function() local f = {} function f:SetScript(n, fn) handlers[n] = fn end %s return f end' % ('function f:EnableGamePadButton(v) self.pad = v end' if frame_api else ''))
    if pad_api:
        lua.execute('C_GamePad = { GetAllDeviceIDs = function() local t = {} for i = 1, %d do t[i] = i end return t end, GetDeviceRawState = function(i) return { name = "Pro Controller", vendorID = 1406, productID = 8217, rawButtonCount = 18, rawAxisCount = 4, rawButtons = { false, true }, rawAxes = { 0, 0.5 } } end }' % devices)
    lua.execute(SER)
    return lua

def run(lua, line):
    body = line[len('/run '):]
    return lua.eval('function(src) local f, e = loadstring(src) if not f then return false, "compile: " .. tostring(e) end local good, err = pcall(f) return good, err end')(body)

for name, line in (('device line', P1), ('capture line', P2), ('screenshot line', SHOT)):
    check('%s fits the chat box (%d of 255 characters)' % (name, len(line)), len(line) <= 255)
    check(name + ' is plain ASCII with straight quotes', bool(re.fullmatch(r'[\x20-\x7e]+', line)))
    check(name + ' compiles as Lua 5.1', LuaRuntime().eval('function(s) return loadstring(s) ~= nil end')(line[len('/run '):]))

# A: everything present
lua = game()
ok1, e1 = run(lua, P1); ok2, e2 = run(lua, P2)
check('A device line runs', (ok1, e1), (True, None))
check('A capture line runs', (ok2, e2), (True, None))
for b in ORDER: lua.eval('function(b) handlers.OnGamePadButtonDown(nil, b) end')(b)
G = lua.globals()
check('A chat shows the device count, the saved mark and one line per press', list(G.printed.values())[:3] + [list(G.printed.values())[-1]], ['pad devices: 1', 'pad saved', 'pad: 1 PAD2', 'pad: 15 PADDLEFT'])
check('A the capture frame asked for pad buttons', lua.eval('BonhommeSyncDB.pad.ok'), 1)
text = lua.eval('serialize("BonhommeSyncDB", BonhommeSyncDB)')
d = tempfile.mkdtemp()
src, out = os.path.join(d, 'BonhommeSync.lua'), os.path.join(d, 'state.json')
open(src, 'w', encoding='utf-8').write(text)
p = subprocess.run([sys.executable, os.path.join(BSYNC, 'bsync_export.py'), src, out], capture_output=True, text=True)
check('A exporter reads the saved file', p.returncode, 0)
pad = json.load(open(out, encoding='utf-8')).get('pad') or {}
check('A exported: buttons in press order', pad.get('btn'), ORDER)
check('A exported: device ids', pad.get('ids'), [1])
dev = pad.get('dev'); dev = dev[0] if isinstance(dev, list) else (dev or {}).get('1') or (dev or {}).get(1)
check('A exported: device name, button and axis counts', (dev or {}).get('name'), 'Pro Controller')
check('A exported: counts', ((dev or {}).get('rawButtonCount'), (dev or {}).get('rawAxisCount')), (18, 4))
check('A exported: GamePadEnable value and capture mark', (pad.get('on'), pad.get('ok')), ('1', 1))
check('A the sync data itself is untouched', lua.eval('BonhommeSyncDB.schema == 1 and type(BonhommeSyncDB.characters) == "table"'), True)

# B: the client has no C_GamePad
lua = game(pad_api=False)
ok1, e1 = run(lua, P1)
check('B no C_GamePad: the line stops with an error, nothing printed', (ok1, len(list(lua.globals().printed.values()))), (False, 0))
check('B what is saved tells the cases apart: GamePadEnable kept, no ids', lua.eval('BonhommeSyncDB.pad.on == "1" and BonhommeSyncDB.pad.ids == nil'), True)

# C: frames cannot take pad buttons
lua = game(frame_api=False)
run(lua, P1); ok2, e2 = run(lua, P2)
check('C no EnableGamePadButton: the capture line stops with an error', ok2, False)
check('C saved: empty button list and no capture mark', lua.eval('#BonhommeSyncDB.pad.btn == 0 and BonhommeSyncDB.pad.ok == nil and #BonhommeSyncDB.pad.ids == 1'), True)

# D: the client has the API but sees no pad
lua = game(devices=0)
ok1, e1 = run(lua, P1)
check('D no pad seen: prints a zero count and the saved mark', list(lua.globals().printed.values()), ['pad devices: 0', 'pad saved'])

# E: capture line alone (device line skipped)
lua = game()
ok2, e2 = run(lua, P2); lua.eval('function() handlers.OnGamePadButtonDown(nil, "PAD1") end')()
check('E capture line works without the device line', lua.eval('BonhommeSyncDB.pad.btn[1]'), 'PAD1')

print('\n%d of %d checks pass' % (sum(res), len(res)))
print('P1 =', P1); print('P2 =', P2)
sys.exit(0 if all(res) else 1)
