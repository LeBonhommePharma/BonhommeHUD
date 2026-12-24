"""BonhommeHUD 1.35.0: the two side action bars level with the middle one on the ViewFinity S8, and the way back.

This changes ElvUI's saved layout, in two places and nowhere else, so most of this file is about what does NOT change.
  1. on one line, to the pixel, for LP's own bars and for others, with ElvUI's own way of setting a bar in its place
  2. a layout 1.34.0 wrote is levelled at the next login: two places of the profile, nothing else in it, told once
  3. /bhud s8 level off gives the two places back letter by letter, for good; on levels them again
  4. a bar you moved stays; another button size; undo, redo and a rebuild; a fight, another screen, another profile
  5. saved data lost or damaged; going back to 1.34.0; what /bhud status reads off the screen
Nothing here has been seen in the running game. Exit 1 when a check fails."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bhud_mock import check, finish  # noqa: E402
from s8_mock import P, dumped, said  # noqa: E402
from s8_mock import world as plain  # noqa: E402

LEFT, RIGHT = P + '.movers.ElvAB_3', P + '.movers.ElvAB_2'
# ElvUI's own numbers: E:Scale cuts a length down to whole pixels, a pixel is E.mult units (General/PixelPerfect.lua)
ELV = r'''
local E = ElvUI[1]
E.Border, E.Spacing = 1, 0
E.perfect = 768 / 2160
E.mult = E.perfect / 0.5333
function E:Scale(x) local m = self.mult if m == 1 or x == 0 then return x end local y = m > 1 and m or -m return x - x % (x < 0 and y or -y) end
moves = 0
E.SetMoversPositions = function() moves = moves + 1 end
'''
# LP's bars as his screenshot of 23 Dec shows them: buttons of 44, 4 between them, the middle one with a panel and a margin of 4
HIS = r'''
for _, n in ipairs({ "Bonhomme-Mac", "Bonhomme-S8" }) do
  local p = ElvDB.profiles[n]
  if p and p.actionbar then for _, k in ipairs({ "bar1", "bar2", "bar3" }) do
    local b = p.actionbar[k] or {} p.actionbar[k] = b
    b.buttonSize, b.buttonHeight, b.keepSizeRatio, b.buttonSpacing, b.buttonsPerRow, b.buttons, b.point = 44, 44, true, 4, 6, 12, "BOTTOMLEFT"
    b.backdrop, b.backdropSpacing = k == "bar1", k == "bar1" and 4 or 2
  end end
end
'''
LIT = r'''function LIT(t) if type(t) == "string" then return string.format("%q", t) elseif type(t) ~= "table" then return tostring(t) end
 local o = {} for k, v in pairs(t) do if type(v) ~= "function" and type(v) ~= "userdata" then o[#o + 1] = "[" .. LIT(k) .. "]=" .. LIT(v) end end return "{" .. table.concat(o, ",") .. "}" end'''


def height(place):
    return float(place.rsplit(',', 1)[1])


def side(place):
    return int(place.split(',')[3])


def pixel(scale=0.5333):
    return 768 / 2160 / scale


def lowest(place, panel, margin, size, rows, gap, up=True, border=1, m=pixel()):
    """The lower edge of a bar's lowest buttons over the bottom of the screen, in pixels: MoverMagic, HandleButton and
    HandleBackdropMover of ElvUI's ActionBars.lua, followed step by step (not the addon's shortcut)."""
    def cut(x):
        return x - x % (-m if x < 0 else m)
    y = height(place)
    inside = rows * cut(size) + (rows - 1) * cut(gap)                         # from the lowest edge to the highest
    panel_h = inside + 2 * cut(margin)
    bar_h = panel_h if panel else panel_h - 2 * margin                        # HandleBackdropMover; the mover has the bar's size
    first = cut(border + margin) if panel else 0
    if up:
        foot = y + (-border if panel else 0) + first
    else:
        foot = y + bar_h + (border if panel else 0) - first - inside
    return foot / m


def world(extra='', saved='', stays=True):
    w = plain(ELV + HIS + extra, saved=saved, stays=stays)
    w.clear()
    return w


def lines(w):
    return [str(x) for x in w.ev('printed').values()]


def saved_as(w):
    """What the game keeps of ElvUI's and of ours at a logout."""
    w.fire('PLAYER_LOGOUT')
    w.run(LIT)
    return ('ElvDB = %s current = %s ElvUI[1].global = ElvDB.global ElvUI[1].db = ElvDB.profiles[current] ' % (w.ev('LIT(ElvDB)'), w.ev('LIT(current)')), 'BonhommeHUDDB = ' + w.ev('LIT(BonhommeHUDDB)'))


def login(state, extra='', db=''):
    w = plain(ELV + state[0] + 'BEFORE = DUP(ElvDB) ' + extra, saved=state[1] + ' ' + db, stays=False)
    w.advance(12)
    return w


def of_1340(extra=''):
    """A login's worth of saved data as 1.34.0 leaves it: the two places at 46 and none of this version's keys."""
    w = world(extra)
    w.run('BonhommeHUDDB.s8LevelOff = true')
    w.slash('s8')
    w.advance(1)
    w.run('BonhommeHUDDB.s8LevelOff, BonhommeHUDDB.s8Level, BonhommeHUDDB.s8LevelTold = nil, nil, nil')
    return saved_as(w)


DIFF = r'''function DIFF(a, b, at, out) out = out or {} at = at or ""
 for k, v in pairs(a) do if type(v) == "table" and type(b[k]) == "table" then DIFF(v, b[k], at .. k .. ".", out) elseif b[k] ~= v then out[#out + 1] = at .. k end end
 for k in pairs(b) do if a[k] == nil then out[#out + 1] = at .. k end end return out end
function CHANGED(a, b) local o = DIFF(a, b) table.sort(o) return table.concat(o, " ") end'''


def changed(w, a='BEFORE', b='ElvDB'):
    w.run(DIFF)
    return w.ev('CHANGED(%s, %s)' % (a, b))


BOTH = 'profiles.Bonhomme-S8.movers.ElvAB_2 profiles.Bonhomme-S8.movers.ElvAB_3'

# ---------------------------------------------------------------------------------------------------------------------
print('== 1. on one line, to the pixel')
old = of_1340()
w = login(old, db='BonhommeHUDDB.s8LevelOff = true')
MID = w.ev(P + '.movers.ElvAB_1')
m = lowest(MID, True, 4, 44, 2, 4)
check('1 before: the lowest pixel rows of LP\'s buttons come out as his screenshot has them, 2085 in the middle and 2090 beside it',
      (2159 - round(m), 2159 - round(lowest(w.ev(LEFT), False, 2, 44, 2, 4)), w.ev(LEFT), w.ev(RIGHT)),
      (2085, 2090, 'BOTTOMRIGHT,ElvUIParent,BOTTOM,-154,46', 'BOTTOMLEFT,ElvUIParent,BOTTOM,154,46'))
w = login(old)
check('1 now: both side bars within a thousandth of a pixel of the middle one', [abs(lowest(w.ev(x), False, 2, 44, 2, 4) - m) < 1e-3 for x in (LEFT, RIGHT)], [True, True])
bad, n = [], 0
for margin in range(0, 11):
    for scale in ('0.5333', '0.6', '0.5'):
        for point in ('BOTTOMLEFT', 'TOPLEFT'):
            for panel in (False, True):
                pre = 'local E = ElvUI[1] E.mult = E.perfect / %s ' % scale
                sizes = ('for _, k in ipairs({ "bar1", "bar2", "bar3" }) do local b = ElvDB.profiles["Bonhomme-Mac"].actionbar[k] b.point = "%s" b.backdropSpacing = k == "bar1" and %d or 3 '
                         'if k ~= "bar1" then b.backdrop = %s end end ' % (point, margin, 'true' if panel else 'false'))
                v = world(pre + sizes)
                v.slash('s8')
                v.advance(1)
                up, one = point == 'BOTTOMLEFT', pixel(float(scale))
                a = lowest(v.ev(P + '.movers.ElvAB_1'), True, margin, 44, 2, 4, up, m=one)
                for x in (LEFT, RIGHT):
                    b = lowest(v.ev(x), panel, 3, 44, 2, 4, up, m=one)
                    lifted = height(v.ev(x)) > 46
                    if (lifted and abs(a - b) > 1e-3) or (not lifted and b < a - 1e-3) or height(v.ev(x)) < 46:
                        bad.append((margin, scale, point, panel, a, b))
                    n += 1
check('1 any margin 0 to 10, three scales, bars that grow up or down, side bars with and without a panel: %d bars, none lower than the middle one' % n, bad, [])

# ---------------------------------------------------------------------------------------------------------------------
print('== 2. a layout that 1.34.0 wrote')
w = login(old)
check('2 the login changes the two places and nothing else in all of ElvUI\'s saved data', changed(w), BOTH)
check('2 only their height: the same corner, the same distance from the middle', (w.ev(LEFT), w.ev(RIGHT)), ('BOTTOMRIGHT,ElvUIParent,BOTTOM,-154,49.667', 'BOTTOMLEFT,ElvUIParent,BOTTOM,154,49.667'))
check('2 through ElvUI: it is told to put its frames at their places, once', w.ev('moves'), 1)
check('2 the stance and pet bars and the frames over them stay where they were', changed(w, 'BEFORE.profiles["Bonhomme-S8"].movers', P + '.movers'), 'ElvAB_2 ElvAB_3')
check('2 where they were is kept as it was written', (w.ev('BonhommeHUDDB.s8Level.was.ElvAB_3'), w.ev('BonhommeHUDDB.s8Level.was.ElvAB_2')),
      ('BOTTOMRIGHT,ElvUIParent,BOTTOM,-154,46', 'BOTTOMLEFT,ElvUIParent,BOTTOM,154,46'))
told = [x for x in lines(w) if 'level with the middle one now' in x]
check('2 one line in the chat says so and how to take it back', (len(told), '/bhud s8 level off' in told[0]), (1, True))
again = login(saved_as(w))
check('2 the next login changes nothing and says nothing of it', (changed(again), again.ev('moves'), said(again, 'level with the middle one now')), ('', 0, False))
fresh = world()
fresh.slash('s8')
fresh.advance(1)
check('2 a layout written new has them level at once, with nothing to tell', (height(fresh.ev(LEFT)), height(fresh.ev(RIGHT)), said(fresh, 'level with the middle one now')), (49.667, 49.667, False))

# ---------------------------------------------------------------------------------------------------------------------
print('== 3. the way back')
w = login(old)
w.run('NOW = DUP(ElvDB)')
w.clear()
w.slash('s8 level off')
check('3 level off: ElvUI\'s saved data is letter for letter what it was before this version', (changed(w), len(lines(w)), 'back where they were' in lines(w)[0]), ('', 1, True))
check('3 and ElvUI is told to put the frames there', w.ev('moves') >= 2, True)
kept = login(saved_as(w))
check('3 it stays so at the next login', (changed(kept), changed(kept, 'BEFORE.profiles', 'ElvDB.profiles'), height(kept.ev(LEFT)), said(kept, 'side action bars')), ('', '', 46.0, False))
kept.clear()
kept.slash('s8 level off')
check('3 a second off: one line, nothing changed', (changed(kept), len(lines(kept)), 'nothing to move' in lines(kept)[0]), ('', 1, True))
kept.slash('s8 level on')
check('3 level on: the two places again and nothing else', (changed(kept), height(kept.ev(LEFT)), height(kept.ev(RIGHT))), (BOTH, 49.667, 49.667))
kept.slash('s8 level off')
check('3 and off once more gives the same letters', changed(kept), '')
kept.clear()
kept.slash('s8 level')
check('3 without a word after it: where things stand', (len(lines(kept)), 'where they were before 1.35.0' in lines(kept)[0]), (1, True))
kept.clear()
kept.slash('s8 level sideways')
check('3 a word it does not know: how to use it, nothing changed', (len(lines(kept)), 'usage' in lines(kept)[0], changed(kept)), (1, True, ''))
kept.slash('S8   LEVEL   ON')
check('3 capitals and spaces do not matter', height(kept.ev(LEFT)), 49.667)

# ---------------------------------------------------------------------------------------------------------------------
print('== 4. what is yours, and the other commands')
MOVED = 'BOTTOMRIGHT,ElvUIParent,BOTTOM,-300,200'
w = login(old, '%s = "%s" BEFORE = DUP(ElvDB) ' % (LEFT, MOVED))
check('4 the left bar moved by you stays there, the right one is levelled, and the line says one', (changed(w), w.ev(LEFT), said(w, 'the right side action bar stands level')), ('profiles.Bonhomme-S8.movers.ElvAB_2', MOVED, True))
w.slash('s8 level off')
check('4 off puts back that one only', (changed(w), w.ev(LEFT)), ('', MOVED))
w = login(old)
w.run('%s = "%s"' % (RIGHT, 'BOTTOMLEFT,ElvUIParent,BOTTOM,400,10'))
w.slash('s8 level off')
check('4 moved after the levelling: off leaves it, and puts back the other', (w.ev(RIGHT), height(w.ev(LEFT))), ('BOTTOMLEFT,ElvUIParent,BOTTOM,400,10', 46.0))
w = login(old)
w.run('for _, k in ipairs({ "bar1", "bar2", "bar3" }) do local b = %s.actionbar[k] b.buttonSize = 40 if k == "bar1" then b.backdropSpacing = 6 end end' % P)
v = login(saved_as(w))
check('4 another button size and margin: they follow, still level', (side(v.ev(LEFT)), [abs(lowest(v.ev(x), False, 2, 40, 2, 4) - lowest(MID, True, 6, 40, 2, 4)) < 1e-3 for x in (LEFT, RIGHT)]), (-144, [True, True]))
v.slash('s8 level off')
check('4 off after that: where this size has them without the levelling', (v.ev(LEFT), v.ev(RIGHT)), ('BOTTOMRIGHT,ElvUIParent,BOTTOM,-144,46', 'BOTTOMLEFT,ElvUIParent,BOTTOM,144,46'))
w = login(old, 'combat = true ')
check('4 a login in a fight: nothing yet', (changed(w), w.ev('moves')), ('', 0))
w.clear()
w.slash('s8 level off')
check('4 the command in a fight: one line, nothing changed', (len(lines(w)), 'nothing changed' in lines(w)[0], changed(w), w.ev('BonhommeHUDDB.s8LevelOff')), (1, True, '', None))
w.run('combat = false')
w.fire('PLAYER_REGEN_ENABLED')
w.advance(3)
check('4 after it the two places, and the line', (changed(w), said(w, 'level with the middle one now')), (BOTH, True))
w = login(old, 'function GetPhysicalScreenSize() return 3024, 1964 end ')
check('4 on another screen the layout is not touched', (w.ev(LEFT), w.ev(RIGHT)), ('BOTTOMRIGHT,ElvUIParent,BOTTOM,-154,46', 'BOTTOMLEFT,ElvUIParent,BOTTOM,154,46'))
w = world()
w.slash('s8 level off')
check('4 on another profile: one line, nothing changed', (len(lines(w)), 'not on Bonhomme-S8' in lines(w)[0], w.ev('BonhommeHUDDB.s8LevelOff')), (1, True, None))
w = login(of_1340('ElvDB.profiles["Bonhomme-S8"] = DUP(ElvDB.profiles["Bonhomme-Mac"]) ElvDB.profiles["Bonhomme-S8"].movers.OfMine = "TOP,ElvUIParent,TOP,9,-9" '))
w.slash('s8 undo')
w.advance(1)
w.run('BEFORE = DUP(ElvDB)')
w.clear()
w.slash('s8 level on')
check('4 the whole layout undone: the command says which one brings it back, and changes nothing', (len(lines(w)), '/bhud s8 redo' in lines(w)[0], changed(w)), (1, True, ''))
w.slash('s8 redo')
w.advance(1)
check('4 redo brings the level bars back', (height(w.ev(LEFT)), height(w.ev(RIGHT))), (49.667, 49.667))
w.slash('s8 level off')
w.slash('reset-s8')
w.advance(3)
check('4 a rebuild keeps your choice', (height(w.ev(LEFT)), height(w.ev(RIGHT))), (46.0, 46.0))

# ---------------------------------------------------------------------------------------------------------------------
print('== 5. damaged data, the version before, and what the screen says')
for what, bad_db in (('a number', '5'), ('a table without its halves', '{}'), ('another frame in it', '{ was = { MinimapMover = "a,b,c,1,2" }, now = {} }'), ('a place that is none', '{ was = { ElvAB_2 = "x" }, now = {} }'),
                     ('a number for a place', '{ was = { ElvAB_2 = 4 }, now = {} }')):
    w = login(old, db='BonhommeHUDDB.s8Level = ' + bad_db)
    a = changed(w)
    w.slash('s8 level off')
    check('5 the record is %s: levelled all the same, and off still puts both back' % what, (a, changed(w)), (BOTH, ''))
w = login(old)
w.run('BonhommeHUDDB.s8Level = nil')
w.slash('s8 level off')
check('5 the record lost: off works the two places out again, the same letters', changed(w), '')
w = login(old, db='BonhommeHUDDB.s8LevelOff = "yes" BonhommeHUDDB.s8LevelTold = 3')
check('5 a choice that is no choice counts as none', (changed(w), w.ev('BonhommeHUDDB.s8LevelOff')), (BOTH, None))
w = login(old, db='BonhommeHUDDB.s8Wrote.movers.ElvAB_2 = nil BonhommeHUDDB.s8Wrote.movers.ElvAB_3 = nil')
check('5 not known what the addon wrote there: it touches neither', changed(w), '')
w = login(old, 'ElvUI[1].Scale = nil ElvUI[1].Border = nil ElvUI[1].Spacing = nil ')
check('5 an ElvUI without those three: close to it, never lower', (changed(w), height(w.ev(LEFT))), (BOTH, 50.0))
w = login(old, 'ElvUI[1].Scale = function() error("gone") end ')
check('5 one whose Scale fails: the same, and no fault', (changed(w), height(w.ev(LEFT)), said(w, 'failed')), (BOTH, 50.0, False))
w = login(old, r'''function PLACE(bar, y) for i = 1, 12 do local b = CreateFrame("Button", "ElvUI_Bar" .. bar .. "Button" .. i) _G["ElvUI_Bar" .. bar .. "Button" .. i] = b
  b.IsShown = function() return true end b.GetBottom = function() return y + (i <= 6 and 0 or 48) end end end PLACE(1, 49.667) PLACE(2, 49.667) PLACE(3, 46) ''')
w.clear()
w.slash('status')
check('5 /bhud status reads the buttons off the screen: the left one is 5 pixels and a half low here', [x[x.index('left'):] for x in lines(w) if 'side action bars' in x and 'left' in x], ['left -5.5, right 0.'])
w.run('ElvUI_Bar1Button1.GetBottom = function() error("restricted") end')
w.clear()
w.slash('status')
check('5 and says nothing of the screen when the game does not let it', [x for x in lines(w) if 'on the screen, in pixels' in x], [])
finish()
