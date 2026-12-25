"""BonhommeHUD 1.32.0: your cast bar and your swing and wand bars right under your own health and mana bar (Near.lua, /bhud near).

What you cast and when you swing stands where your eyes are, not down at the unit frames.
  1. where they are, at every zoom, indoors and out: the cast bar touches the own bar, the swing bars come under it
  2. the swing bars make room while you cast and close the gap after
  3. ElvUI writes its cast bar again: still there; nothing of ElvUI's profile or of its mover is touched
  4. /bhud near off, on, status; another profile; a place saved in Edit Mode; a fight; a client without the pieces
Nothing here has been seen in the running game. Exit 1 when a check fails."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bhud_mock import check, finish  # noqa: E402
from s8_mock import P, dumped, s8, said, world  # noqa: E402

# ElvUI's player frame with its cast bar, by the rules of its own Configure_Castbar: a holder that a mover carries, the bar in it
# beside its icon, a size from the profile, written again at every update
ELV = r'''
local screen = PersonalResourceDisplayFrame
screen.GetWidth = function() return 200 end
local E = ElvUI[1]
E.mult = 1
ElvUF_PlayerCastbarMover = CreateFrame("Frame", "ElvUF_PlayerCastbarMover")
ElvUF_PlayerCastbarMover:SetSize(240, 20)
local holder = CreateFrame("Frame") holder:SetSize(240, 20) holder:SetPoint("BOTTOMRIGHT", ElvUF_PlayerCastbarMover, "BOTTOMRIGHT", 0, 0)
Cast = CreateFrame("StatusBar", "ElvUF_Player_CastBar")
Cast.Holder = holder
Cast.IsProtected = function() return castGuarded or false end
Cast:Hide()
function Cast:GetNumPoints() return #self.points end
function Cast:GetPoint(i) local p = self.points[i or 1] if p then return p[1], p[2], p[3], p[4], p[5] end end
function Cast:SetPoint(a, rel, to, x, y) for _, p in ipairs(self.points) do if p[1] == a then p[2], p[3], p[4], p[5] = rel, to, x or 0, y or 0 return end end
  self.points[#self.points + 1] = { a, rel, to, x or 0, y or 0 } castWrites = (castWrites or 0) + 1 end
ElvUF_Player = CreateFrame("Button", "ElvUF_Player") ElvUF_Player.Castbar, ElvUF_Player.ORIENTATION = Cast, "LEFT"
ElvUF_Target = CreateFrame("Button", "ElvUF_Target") ElvUF_Target.Castbar = CreateFrame("StatusBar")
-- a text with a font; UF.db.fontSize for the cast bar's, the game's own 10 for those on your own bar, which its size shrinks with it
local function Text(font, size, flags)
  local t = { font = { font, size, flags }, sets = 0 }
  function t:GetFont() return self.font[1], self.font[2], self.font[3] end
  function t:SetFont(a, b, c) if breakText then error("no") end self.font, self.sets = { a, b, c }, self.sets + 1 return true end
  return t
end
local make = NewObject
function NewObject(kind, ...) local o = make(kind, ...) if kind == "FontString" then o.font = { "", 0, "" } o.SetFont = function(s, a, b, c) s.font = { a, b, c } return true end end return o end
Cast.Text, Cast.Time, castFont = Text("Elv.ttf", 12, "OUTLINE"), Text("Elv.ttf", 12, "OUTLINE"), 12
if not noText then
  screen.HealthBarsContainer = screen.HealthBarsContainer or {}
  screen.HealthBarsContainer.healthBar = screen.HealthBarsContainer.healthBar or CreateFrame("StatusBar")
  screen.HealthBarsContainer.healthBar.LeftText = Text("Game.ttf", 10, "OUTLINE")
end
screen.GetEffectiveScale = function(self) return self.scale * UIParent:GetEffectiveScale() end
Cast.GetEffectiveScale = function() return UIParent:GetEffectiveScale() * (castScale or 1) end
-- how high the letters are on the screen: your own bar's, the cast bar's name and time, the swing bar's name and time
function Letters() local own = screen.HealthBarsContainer.healthBar.LeftText.font[2] * screen.scale local b = NS.Swing.bars.mh
  return ("%.2f %.2f %.2f %.2f %.2f"):format(own, Cast.Text.font[2] * (castScale or 1), Cast.Time.font[2] * (castScale or 1), b.label.font[2], b.time.font[2]) end
castW, castH, castIcon, configures = 240, 20, 21, 0
function E.UnitFrames:Configure_Castbar(frame)
  configures = configures + 1
  local c = frame.Castbar
  c:ClearAllPoints()
  if frame ~= ElvUF_Player then c:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0) return end
  c.Holder:SetSize(castW, castH)
  if overlay then c:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0) c:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0) c:SetSize(castW - 2, castH - 2) return end
  if frame.ORIENTATION == "RIGHT" then c:SetPoint("BOTTOMRIGHT", c.Holder, "BOTTOMRIGHT", -castIcon, 1) else c:SetPoint("BOTTOMLEFT", c.Holder, "BOTTOMLEFT", castIcon, 1) end
  c:SetSize(castW - castIcon - 1, castH - 2)
  c.Text:SetFont("Elv.ttf", castFont, "OUTLINE") c.Time:SetFont("Elv.ttf", castFont, "OUTLINE")
end
E.UnitFrames:Configure_Castbar(ElvUF_Player)
function E.UnitFrames:Update_AllFrames() updateFrames = updateFrames + 1 self:Configure_Castbar(ElvUF_Player) self:Configure_Castbar(ElvUF_Target) end
-- left, top, right, bottom of a frame, from the middle of the screen, down is plus; only what these tests anchor
function Box(f)
  if f == UIParent then return -1280, -720, 1280, 720 end
  if f == PersonalResourceDisplayFrame then
    local p, s = f.points[1], f.scale
    local w, h, x, y = 200 * s, 34 * s, p[4] * s, -p[5] * s
    if p[1] == "TOP" and p[3] == "CENTER" then return x - w / 2, y, x + w / 2, y + h end
    if p[1] == "BOTTOM" and p[3] == "BOTTOM" then return x - w / 2, 720 + y - h, x + w / 2, 720 + y end
    error("own bar: " .. p[1] .. " " .. p[3])
  end
  if f == ElvUF_PlayerCastbarMover then return 860, 518, 1100, 538 end
  local l, t, r, b
  for _, p in ipairs(f.points) do
    local a, rel, to, x, y = p[1], p[2], p[3], p[4] or 0, p[5] or 0
    if type(rel) == "string" then rel = _G[rel] end
    local L, T, R, B = Box(rel)
    local X = (to:find("LEFT") and L or to:find("RIGHT") and R or (L + R) / 2) + x
    local Y = (to:find("TOP") and T or to:find("BOTTOM") and B or (T + B) / 2) - y
    if a:find("LEFT") then l = X elseif a:find("RIGHT") then r = X else l = X - f.w / 2 r = X + f.w / 2 end
    if a:find("TOP") then t = Y elseif a:find("BOTTOM") then b = Y end
  end
  l = l or r - f.w r = r or l + f.w t = t or b - f.h b = b or t + f.h
  return l, t, r, b
end
function Where(f) local l, t, r, b = Box(f) return ("%.2f %.2f %.2f %.2f"):format(l, t, r, b) end
function Frame(dt) for _, f in ipairs(frames) do if f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f, dt) end end end
'''
OWN, CAST, MH = 'PersonalResourceDisplayFrame', 'Cast', 'NS.Swing.bars.mh'


def on(extra=''):
    w = s8(ELV + extra)
    run(w, 1)
    return w


def box(w, f):
    return [float(x) for x in str(w.ev('Where(%s)' % f)).split()]


def run(w, seconds, fps=40):
    for _ in range(int(round(seconds * fps))):
        w.advance(1 / fps)
        w.run('Frame(%r)' % (1 / fps))


def swing(w, *hands):
    """the game says a swing of each hand started, while you attack"""
    w.fire('PLAYER_ENTER_COMBAT')
    for h in hands or (0,):
        w.fire('PLAYER_SWING', 3.0, h)
    run(w, 1)


print('== 1. where they are')
w = world(ELV)
home = box(w, CAST)
check('1 before: in the corner with the unit frame', home[0] > 800, True)
w = on()
o, c = box(w, OWN), box(w, CAST)
check('1 the cast bar is under your own bar, 2 to 6 under it', 2 <= c[1] - o[3] <= 6, True)
check('1 its icon starts at the left edge of your bar and the bar ends at the right one, border for border', (abs(c[0] - 21 - (o[0] - 1)) < 0.01, abs(c[2] + 1 - (o[2] + 1)) < 0.01), (True, True))
check('1 as high as your profile has it', abs(c[3] - c[1] - 18) < 0.01, True)
rows = []
for zoom, inside in ((39, False), (20, False), (12, False), (8.5, False), (6, False), (2, False), (39, True), (5, True)):
    for hands, class_ in (((0,), 'PALADIN'), ((0, 1), 'SHAMAN'), ((2,), 'PRIEST')):
        w = on('zoom, indoors = %r, %s units.player.class = "%s"' % (zoom, 'true' if inside else 'false', class_))
        swing(w, *hands)
        if class_ == 'PRIEST':
            w.fire('START_AUTOREPEAT_SPELL'); w.fire('PLAYER_SWING', 1.8, 2); run(w, 0.5)
        w.run('Cast:Show()'); run(w, 1)
        o, c = box(w, OWN), box(w, CAST)
        s = [box(w, 'NS.Swing.bars.' + k) for k in ('mh', 'oh', 'ranged') if w.ev('NS.Swing.bars.%s:IsShown()' % k)]
        rows.append((zoom, inside, class_, o, c, s))
check('1 a bar or two for each', [len(r[5]) for r in rows[:3]], [1, 2, 1])
check('1 at every zoom, for each of the three: own bar, cast bar, swing bars, none over another', [r for r in rows if not all(b[1] >= a[3] + 1 for a, b in zip([r[3], r[4]] + r[5], [r[4]] + r[5]))], [])
check('1 and all of it ends above the cooldown icons (398)', [(r[:3], r[5][-1][3]) for r in rows if r[5][-1][3] > 398], [])
check('1 the swing bars are as wide as your own bar', [r for r in rows if any(abs(b[0] - r[3][0]) > 1.5 or abs(b[2] - r[3][2]) > 1.5 for b in r[5])], [])
check('1 far out the whole stack is under 80 high', rows[0][5][-1][3] - rows[0][3][1] < 80, True)
under = on('zoom, indoors = 39, true')
check('1 indoors your own bar has not moved for it: 300 to 310 under the middle, whole size', (300 <= box(under, OWN)[1] <= 310, under.ev(OWN + '.scale')), (True, 1))

print('== 2. the swing bar makes room for a cast')
w = on()
swing(w)
o, idle = box(w, OWN), box(w, MH)
check('2 not casting: right under your own bar, no hole', 2 <= idle[1] - o[3] <= 6, True)
w.run('Cast:Show()')
path = []
for _ in range(20):
    run(w, 0.025); path.append(box(w, MH)[1])
c = box(w, CAST)
check('2 casting: it slides under the cast bar', 1 <= path[-1] - c[3] <= 5, True)
check('2 in small steps, and clear of it within a fifth of a second', (max(b - a for a, b in zip([idle[1]] + path, path)) < 12, path[7] >= c[3] - 1.5), (True, True))
w.run('Cast:Hide()'); w.fire('PLAYER_SWING', 3.0, 0); run(w, 1)
check('2 the cast ends: back up', abs(box(w, MH)[1] - idle[1]) < 0.1, True)
w.run('NS.Swing.Update()')
check('2 the look you asked for stays: name on the left, seconds on the right', (w.ev(MH + '.label.shown'), w.ev(MH + '.time.shown'), w.ev(MH + '.labelText')), (True, True, 'Main Hand'))
check('2 a little lower than in the middle of the screen: 16', w.ev(MH + '.h'), 16)
w.slash('swing height 24'); run(w, 0.2)
check('2 a height you typed is the one you get', w.ev(MH + '.h'), 24)
w.slash('swing')
check('2 /bhud swing says what they hang under', said(w, 'Under: your own bar'), True)

print("== 3. ElvUI's own frames")
w = on()
before = dumped(w, P)
at = box(w, CAST)
w.run('ElvUI[1].UnitFrames:Update_AllFrames()')
check('3 ElvUI writes its cast bar again: it is still under your own bar', box(w, CAST), at)
w.run('castW, castH, castIcon = 260, 26, 27 ElvUI[1].UnitFrames:Update_AllFrames()')
c, o = box(w, CAST), box(w, OWN)
check('3 a height you change in ElvUI is taken, the width stays your own bar\'s', (round(c[3] - c[1]), abs(c[2] - o[2]) < 1.5), (24, True))
check('3 the other frames keep theirs', w.ev('ElvUF_Target.Castbar.points[1][2] == UIParent and #ElvUF_Target.Castbar.points'), 1)
check('3 the mover and its holder were never moved', (w.ev('Where(ElvUF_PlayerCastbarMover)'), box(w, 'Cast.Holder')[2]), ('860.00 518.00 1100.00 538.00', 1100))
w.run('castW, castH, castIcon = 240, 20, 21')
w.slash('near off'); w.slash('near on')
check("3 not a word in ElvUI's profile", dumped(w, P) == before, True)
w = on('ElvUF_Player.ORIENTATION = "RIGHT" ElvUI[1].UnitFrames:Configure_Castbar(ElvUF_Player)')
c, o = box(w, CAST), box(w, OWN)
check('3 with the icon on the right', (abs(c[0] - 1 - (o[0] - 1)) < 0.01, abs(c[2] + 21 - (o[2] + 1)) < 0.01), (True, True))
w = on('overlay = true ElvUI[1].UnitFrames:Configure_Castbar(ElvUF_Player)')
check('3 a cast bar laid over your unit frame, a choice in ElvUI, is left there', w.ev('Cast.points[1][2] == ElvUF_Player'), True)
w.slash('near')
check('3 ... and /bhud near says so', said(w, 'over your unit frame'), True)

print('== 4. off, on, and what is in the way')
w = on()
w.slash('near off')
check('4 off: the cast bar is where the profile has it, to the unit', (box(w, CAST), w.ev('Cast.w'), w.ev('Cast.h')), (home, 218, 18))
swing(w)
check('4 off: the swing bars are where they were, over the lower action bars', (w.ev(MH + '.h'), round(box(w, MH)[1])), (20, 720 - 267))
check('4 told in one line', said(w, '/bhud near on'), True)
w.run('ElvUI[1].UnitFrames:Update_AllFrames()')
check('4 and it stays off when ElvUI writes it again', box(w, CAST), home)
w.login(); run(w, 8)
check('4 and at the next login', (box(w, CAST), w.ev('BonhommeHUDDB.nearOff')), (home, True))
w.slash('near on'); run(w, 0.5)
check('4 on again', 2 <= box(w, CAST)[1] - box(w, OWN)[3] <= 6, True)
w.slash('near')
check('4 /bhud near says where they are and how to stop it', (said(w, 'under your own bar'), said(w, '/bhud near off')), (True, True))
w.slash('near sideways')
check('4 a word it does not know: the usage line', said(w, 'usage: /bhud near'), True)
w.slash('mac'); run(w, 2)
check('4 on the Mac profile the cast bar is the profile\'s, and the swing bars are where that layout has them', (box(w, CAST), w.ev('NS.Swing.bars.mh.h'), w.ev('NS.Near.Spot()')), (home, 20, None))
w.slash('s8'); run(w, 2)
check('4 and here again under your own bar', 2 <= box(w, CAST)[1] - box(w, OWN)[3] <= 6, True)
w.slash('revert'); w.slash('revert'); run(w, 1)
check('4 /bhud revert takes it back too', box(w, CAST), home)
w = on(); w.run('ElvDB.profiles["Bonhomme-Merged"] = nil'); w.slash('revert'); w.slash('revert'); w.login(); run(w, 3)
check('4 ... and leaves it there at the next login, with no older profile to go back to', (box(w, CAST), w.ev('NS.Near.Own()')), (home, None))
w = on()
w.run('BonhommeHUDDB.s8Free = { ["Personal Resource Display"] = true } PersonalResourceDisplayFrame.points = { { "BOTTOM", "UIParent", "BOTTOM", -410, 380 } } PersonalResourceDisplayFrame.scale = 1')
check('4 a place you give your own bar in Edit Mode: both follow it', 2 <= box(w, CAST)[1] - box(w, OWN)[3] <= 6 and box(w, CAST)[0] < -400, True)
w = on()
w.slash('near off')
w.run('combat = true castGuarded = true'); w.slash('near on')
check('4 in a fight, should the game guard the bar: nothing is moved', box(w, CAST), home)
w.run('combat = false'); w.fire('PLAYER_REGEN_ENABLED'); run(w, 1)
check('4 ... and it is when the fight ends', box(w, CAST)[0] < 0, True)
for name, code in (('no player frame', 'ElvUF_Player = nil'), ('no cast bar', 'ElvUF_Player.Castbar = nil ElvUF_Player_CastBar = nil'), ('a cast bar without its holder', 'Cast.Holder = nil'), ('no own bar', 'PersonalResourceDisplayFrame = nil'),
                   ('a cast bar whose place the game hides', 'Cast.GetPoint = function() return SECRET, SECRET, SECRET, SECRET, SECRET end')):
    w = world(ELV + code); w.slash('s8'); run(w, 1); w.slash('near'); swing(w)
    check('4 %s: no fault, a word on it, and the swing bars still show' % name, (w.ev('NS.Near.lastError'), said(w, 'cast bar'), w.ev('NS.Swing.errs == nil or #NS.Swing.errs == 0'), w.ev(MH + ':IsShown()')), (None, True, True, True))

print('== 5. the one message about this version')
def news(w): return [str(x) for x in w.ev('printed').values() if '/bhud text off' in str(x) and '/bhud missing off' in str(x)]
NEVER = 'printed = {} BonhommeHUDDB.news = nil'          # the made-up client has logged in once already
w = on(); w.run(NEVER); w.login(); run(w, 15)
got = news(w)
check('5 the first login: one message, with all four and how to stop each', (len(got), [x in got[0] for x in ('/bhud near off', '/bhud effects off', '/bhud text off', '/bhud missing off')] if got else None), (1, [True] * 4))
w.run('printed = {}'); w.login(); run(w, 15)
check('5 the next login: not again', news(w), [])
w = world(ELV); w.slash('mac'); w.run(NEVER); w.login(); run(w, 15)
check('5 on a layout without your own bar under your feet: only the two that show there', (len(news(w)), any('/bhud near off' in x for x in news(w))), (1, False))
w = world(ELV); w.slash('mac'); w.slash('revert'); w.slash('revert'); w.run(NEVER); w.login(); run(w, 15)
check('5 with everything undone: not a word', news(w), [])

print('== 6. what it costs')
w = on()
w.run('castWrites = 0'); n = w.ev('configures'); run(w, 10)
check('6 ten quiet seconds: nothing written', (w.ev('castWrites'), w.ev('configures') - n), (0, 0))
check('6 and no script of its own on every frame', w.ev('NS.Near.frame.scripts.OnUpdate'), None)
print('== 7. the letters on them, as high as those on your own bar')
letters = lambda w: [float(x) for x in str(w.ev('Letters()')).split()]                    # noqa: E731
alike = lambda x: max(abs(v - x[0]) for v in x) <= 0.26                                    # noqa: E731  a quarter of a unit is a third of a pixel here
w = on(); near_, far_ = None, None
rows = []
for zoom in (2, 5, 9, 14, 20, 28, 39):
    w.ev('function(z) GetCameraZoom = function() return z end end')(zoom); run(w, 3)
    rows.append(letters(w))
check('7 at every zoom the cast bar and the swing bars have letters as high as your own bar', [x for x in rows if not alike(x)], [])
check('7 ... which are whole at a middle distance and smaller far out', (max(x[0] for x in rows), rows[-1][0] < 8.1), (10, True))
was = w.ev('Cast.Text.sets')
run(w, 10)
check('7 nothing is written while nothing changes', w.ev('Cast.Text.sets') - was, 0)
check('7 the font and its outline stay the ones of your cast bar', [str(w.ev('Cast.Text.font[%d]' % i)) for i in (1, 3)], ['Elv.ttf', 'OUTLINE'])
w.run('Cast.Text:SetFont("New.ttf", 14, "THICKOUTLINE")')
check('7 ElvUI writes its size again, whichever way: matched again at once, with its new font', (alike(letters(w)), [str(w.ev('Cast.Text.font[%d]' % i)) for i in (1, 3)]), (True, ['New.ttf', 'THICKOUTLINE']))
w.run('PersonalResourceDisplayFrame.HealthBarsContainer.healthBar.LeftText.font[2] = 13 ElvUI[1].UnitFrames:Update_AllFrames()'); run(w, 1)
check('7 the size is read from your own bar: give that another and they follow', alike(letters(w)), True)
w.slash('near off')
check('7 /bhud near off: the sizes from before, the last ones ElvUI wrote', (w.ev('Cast.Text.font[2]'), w.ev('Cast.Time.font[2]'), w.ev(MH + '.label.font[2]')), (12, 12, 12))
w = on('castScale = 1.25 '); w.run('GetCameraZoom = function() return 28 end'); run(w, 3)
check('7 a cast bar with a scale of its own: as high on the screen all the same', alike(letters(w)), True)
w = s8('noText = true ' + ELV); run(w, 1)
check('7 no text on your own bar to go by: ElvUI\'s size stays, no fault', (w.ev('Cast.Text.font[2]'), w.ev('NS.Near.lastError')), (12, None))
w = on('breakText = false '); w.run('breakText = true GetCameraZoom = function() return 39 end'); run(w, 3)
check('7 a client that will not write it: the bars are where they belong', 2 <= box(w, CAST)[1] - box(w, OWN)[3] <= 6, True)

print('== 6. a row of cooldown icons beside your own bar, on the 4K layout (his screenshots of 1.36.0: three units too high)')
ROW = r"""
local function rect(f, w, h) f.GetWidth, f.GetHeight = function() return w end, function() return h end f.GetEffectiveScale = function(s) return s.scale end
  f.GetRect = function(s) local l, t, r, b = Spot(s) return l / s.scale, -b / s.scale, (r - l) / s.scale, (b - t) / s.scale end end
function Spot(f) if f == PersonalResourceDisplayFrame then return Box(f) end
  local _, T, R = Box(PersonalResourceDisplayFrame) local p, s = f.points[1], f.scale local x, y = R + p[4] * s, T - p[5] * s return x, y, x + 114 * s, y + 30 * s end          -- hung by its top left on the top right
Native("UtilityCooldownViewer", true, { { "TOPLEFT", "PersonalResourceDisplayFrame", "TOPRIGHT", 4, 1 } })
rect(UtilityCooldownViewer, 114, 30) rect(PersonalResourceDisplayFrame, 200, 34)
EditModeManagerFrame.IsEditModeActive = function() return opened end
EditModeManagerFrame.EnterEditMode = function() opened = true end
EditModeManagerFrame.ExitEditMode = function() opened = false end
function Off() local _, t, _, b = Spot(UtilityCooldownViewer) local _, T, _, B = Box(PersonalResourceDisplayFrame) return ("%.2f"):format((t + b - T - B) / 2) end
"""
w = on(ROW)
check('6 level with your bar', (w.ev('Off()'), w.ev('NS.Near.lastError and NS.Near.lastError.text')), ('0.00', None))
w.run('EditModeManagerFrame:EnterEditMode()'); run(w, 1)
check('6 Edit Mode opens: where the game has it, so that a drag saves your place and not ours', w.ev('At("UtilityCooldownViewer")'), 'TOPLEFT PersonalResourceDisplayFrame TOPRIGHT 4 1')
w.run('EditModeManagerFrame:ExitEditMode()'); run(w, 1)
check('6 ... and level again when it closes', w.ev('Off()'), '0.00')
w.slash('mac'); run(w, 1)
check('6 /bhud mac: as the game has it', w.ev('At("UtilityCooldownViewer")'), 'TOPLEFT PersonalResourceDisplayFrame TOPRIGHT 4 1')

finish()
