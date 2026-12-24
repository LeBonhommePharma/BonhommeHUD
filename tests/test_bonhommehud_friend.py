"""BonhommeHUD on somebody else's computer: the copy that is shared (share/build.py) has no PlanData.lua, and that computer has none of
LP's ElvUI profiles. First login, every class of the game's era, with ElvUI and without, on four screens.

usage: python3 -B tests/test_bonhommehud_friend.py
"""
import sys

from state_mock import TOC, StateWorld

OURS = ('Entropic', 'Enthalpic', 'Energetic', 'Bonhomme-')
SHARED = [f for f in TOC if f != 'PlanData.lua']
NEW = 'BonhommeHUDDB = nil BonhommeHUDState = nil BonhommeHUDPrices = nil '
ELVUI = NEW + ('ElvDB = { global = { general = { UIScale = 0.7, ultrawide = true, eyefinity = true } }, profileKeys = {}, profiles = { Default = {} } } '
               'current = "Default" ElvUI[1].global = ElvDB.global ')
BARE = NEW + 'ElvUI = nil ElvDB = nil '
bad = 0


def check(name, got, want):
    global bad
    ok = got == want
    bad += not ok
    print('%s %s%s' % ('ok  ' if ok else 'FAIL', name, '' if ok else ' (got %r, want %r)' % (got, want)))


def friend(setup, cls, w, h, load=SHARED):
    return StateWorld(setup=setup + 'units.player.class = "%s" function UnitName() return "Friend", "Someone" end '
                      'function GetPhysicalScreenSize() return %d, %d end ' % (cls, w, h), load=load, wait=60)


def said(w): return [str(x) for x in w.ev('printed').values()]


check('0 the shared copy leaves out one file', len(TOC) - len(SHARED), 1)
for label, setup in (('ElvUI', ELVUI), ('no ElvUI', BARE)):
    for cls in ('PRIEST', 'PALADIN', 'SHAMAN', 'WARRIOR', 'MAGE', 'ROGUE', 'HUNTER', 'WARLOCK', 'DRUID'):
        for size in ((1920, 1080), (3840, 2160)) if cls != 'PRIEST' else ((1920, 1080), (1512, 982), (3840, 2160), (5120, 2160)):
            w = friend(setup, cls, *size)
            lines = said(w)
            name = '%s, %s, %dx%d' % (label, cls.lower(), *size)
            check('1 %s: nothing failed, nothing missing, nobody else named' % name,
                  [x for x in lines if any(o in x for o in OURS) or any(b in x for b in ('failed', 'error', 'not found', 'did not load'))], [])
            if setup is ELVUI:
                g = w.ev('ElvDB.global.general')
                check('1 %s: ElvUI keeps its profile and its screen settings' % name, (w.ev('current'), g.ultrawide, g.eyefinity), ('Default', True, True))
w = friend(ELVUI, 'PRIEST', 3840, 2160)
w.clear()
# a priest has the gold plan on from the first login: what it listens to, and the clock its panel is drawn by
for event in ('CHAT_MSG_LOOT', 'PLAYER_LEVEL_UP', 'TRADE_SKILL_SHOW', 'SKILL_LINES_CHANGED', 'BAG_UPDATE_DELAYED', 'PLAYER_MONEY'):
    w.fire(event, *{'CHAT_MSG_LOOT': ('You receive loot: |Hitem:2447|h[Peacebloom]|h.',), 'PLAYER_LEVEL_UP': (19,)}.get(event, ()))
w.run('for _, f in ipairs(frames) do local s = f.scripts and f.scripts.OnUpdate if s and f.shown ~= false then pcall(s, f, 31) end end')
check('2 without its prices the gold plan opens no panel and hits no error', (w.ev('NS.Plan.fault'), w.ev('BonhommeHUDDB.plan'), [x for x in said(w) if 'gold plan' in x]), (None, None, []))
w.clear()
w.slash('plan')
check('2 /bhud plan says it has no data', any("the plan's data did not load" in x for x in said(w)), True)
w.clear()
w.slash('check')
check('2 /bhud check has no fault', [x for x in said(w) if 'hit an error' in x or 'failed' in x], [])
check('2 prices still read as gold and silver', w.ev('NS.Plan.Money(1234567)'), '123g 45s')
w.ev('(function() ElvDB.profiles["Bonhomme-S8"] = {} end)()')
check('3 with one of the HUD\'s own profiles the 4K screen is ours again', w.ev('(function() return NS.Core.S8Owns() end)()'), True)
print('%s' % ('ALL PASS' if not bad else '%d FAILED' % bad))
sys.exit(1 if bad else 0)
