"""BonhommeHUD 1.14.0: the highlight is the class colour, and mint keeps its other jobs.

A highlight takes the class colour wherever it stands for your character; mint stays everywhere else.

What it proves, in the state-record mock (the whole .toc loaded as the client loads it):
  1. the lookup: the game's own colour for each of LP's three classes, through RAID_CLASS_COLORS or C_ClassColor;
  2. the guards: a colour that would not read on the HUD's ink is lifted until it does (the shaman's blue), and while
     the class cannot be read the fallback is magnesium, never mint; the colour is read on use, so it changes once the
     class can be read;
  3. where it is used: the "BonhommeHUD:" prefix of every file, the outline of a panel you drag, the blessing panel's
     header and key lines, the Polestar skin's accent;
  4. where mint stays: the gold plan's "good", the blessing you keep up, Polestar's success colour, the paladin's
     swing bars, and no highlight still written in mint.
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from state_mock import StateWorld, ROOT  # noqa: E402
from bhud_mock import check, finish  # noqa: E402

ADDON = os.path.join(ROOT, 'addons', 'BonhommeHUD')
SRC = {n: open(os.path.join(ADDON, n), encoding='utf-8').read() for n in os.listdir(ADDON) if n.endswith('.lua')}
CODE = {n: '\n'.join(line.split('--')[0] for line in s.split('\n')) for n, s in SRC.items()}   # comments left out

# the game's colours, Classic Era (RAID_CLASS_COLORS)
CLASSES = 'RAID_CLASS_COLORS = { PRIEST = { r = 1, g = 1, b = 1 }, PALADIN = { r = 0.96, g = 0.55, b = 0.73 }, SHAMAN = { r = 0, g = 0.44, b = 0.87 } }'
AS = lambda cls: '\nunits.player.class = "%s"\n' % cls


def lum(r, g, b):
    f = lambda c: c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b)


def contrast(rgb, ink=(0.031, 0.035, 0.102)):
    return (lum(*rgb) + 0.05) / (lum(*ink) + 0.05)


# 1. the lookup --------------------------------------------------------------------------------------------------------
for cls, want in (('PRIEST', 'ffffff'), ('PALADIN', 'f58cba')):
    w = StateWorld(setup=CLASSES + AS(cls))
    check('1 %s: the game\'s own colour, unchanged (it reads on the ink)' % cls.lower(), (w.ev('NS.Highlight.Class()'), w.ev('NS.Highlight.Hex()'), w.ev('(select(4, NS.Highlight.RGB()))')), (cls, want, True))

w = StateWorld(setup=CLASSES + AS('SHAMAN'))
r, g, b = (w.ev('(select(%d, NS.Highlight.RGB()))' % i) for i in (1, 2, 3))
check('1 shaman: the game\'s blue measures under 4.5:1 on the ink (so it would not read as small text)', contrast((0, 0.44, 0.87)) < 4.5, True)
check('1 shaman: lifted toward white until it reads at 4.5:1 or more, and still blue', (contrast((r, g, b)) >= 4.5, contrast((r, g, b)) < 6, b > g > r), (True, True, True))
check('1 shaman: the Lua contrast and this file\'s agree', abs(w.ev('NS.Highlight.Contrast(%r, %r, %r)' % (r, g, b)) - contrast((r, g, b))) < 1e-9, True)

w = StateWorld(setup='C_ClassColor = { GetClassColor = function(c) if c == "PALADIN" then return { r = 0.96, g = 0.55, b = 0.73 } end end }' + AS('PALADIN'))
check('1 without RAID_CLASS_COLORS the client\'s C_ClassColor.GetClassColor gives it', w.ev('NS.Highlight.Hex()'), 'f58cba')

# 2. the guards --------------------------------------------------------------------------------------------------------
w = StateWorld(setup=AS('PRIEST'))
check('2 no colour table at all: the fallback, magnesium dcdce4, never mint', (w.ev('NS.Highlight.Hex()'), w.ev('(select(4, NS.Highlight.RGB()))')), ('dcdce4', False))
w.run(CLASSES)
check('2 read on use: once the table is there, the same call gives the class colour', w.ev('NS.Highlight.Hex()'), 'ffffff')
w = StateWorld(setup=CLASSES + '\nfunction UnitClass() return nil end')
check('2 a class that cannot be read: the fallback', w.ev('NS.Highlight.Hex()'), 'dcdce4')
w = StateWorld(setup='RAID_CLASS_COLORS = { PRIEST = { r = "1", g = 0 / 0, b = 2 } }' + AS('PRIEST'))
check('2 a colour that is not three numbers in 0..1 (text, NaN, out of range): the fallback', w.ev('NS.Highlight.Hex()'), 'dcdce4')
w = StateWorld(setup=CLASSES)
w.run('function UnitClass() error("secret") end')
check('2 UnitClass erroring is caught inside the highlight: the fallback', w.ev('NS.Highlight.Hex()'), 'dcdce4')

# 3. where the class colour is used -------------------------------------------------------------------------------------
w = StateWorld(setup=CLASSES + AS('PALADIN'))
w.run('printed = {}')
w.slash('status')
first = w.ev('printed[1]') or ''
check('3 /bhud status: the "BonhommeHUD:" prefix is in the class colour', first.startswith('|cfff58cbaBonhommeHUD|r:'), True)
check('3 the prefix of every file is the highlight, none mint', sorted(n for n, c in CODE.items() if '45e0a8BonhommeHUD' in c.lower()), [])
check('3 eight files print the prefix (the next check is not empty)', sorted(n for n, c in CODE.items() if 'BonhommeHUD|r: "' in c), ['All.lua', 'Bless.lua', 'BonhommeHUD.lua', 'Check.lua', 'Keys.lua', 'Plan.lua', 'State.lua', 'Swing.lua'])
check('3 every file\'s chat prefix goes through the highlight',
      sorted(n for n, c in CODE.items() if re.search(r'BonhommeHUD\|r: "', c) and not re.search(r'(HL\(\)|Highlight\.Hex\(\)) \.\. "BonhommeHUD\|r: "', c)), [])
w.run('function Panels_probe() local f = { SetBackdrop = function() end, SetBackdropBorderColor = function(self, r, g, b, a) self.edge = { r, g, b, a } end } '
      'NS.Panels.Draw(f, { 0, 0, 0, 1 }, { 0, 0, 0, 1 }, true) return f end')
edge = w.ev('(function() local f = Panels_probe() return string.format("%.3f %.3f %.3f %.1f", f.edge[1], f.edge[2], f.edge[3], f.edge[4]) end)()')
check('3 the outline of a panel you drag is the class colour at 0.6 (it was mint)', edge, '0.960 0.550 0.730 0.6')
check('3 the blessing panel\'s header and the key lines of /bhud bless use the highlight',
      (len(re.findall(r'Col\(HL\(\), "Bless: ', CODE['Bless.lua'])), len(re.findall(r'Col\(HL\(\), SMART \.\. " key, ', CODE['Bless.lua']))), (2, 2))
check('3 the Polestar skin\'s accent is the class colour', (w.ev('NS.Polestar.SchemeSpec().accent'), w.ev('NS.Polestar.SkinSpec().tokens.accent')), ('#f58cba', '#f58cba'))
check('3 no mint highlight left as numbers (0.271 0.878 0.659) in the main file', '0.878' in CODE['BonhommeHUD.lua'], False)

# 4. where mint stays --------------------------------------------------------------------------------------------------
check('4 mint stays Polestar\'s success colour', w.ev('NS.Polestar.SkinSpec().tokens.success'), '#45e0a8')
check('4 mint stays the gold plan\'s "good"', ('mint = "45e0a8"' in CODE['Plan.lua'], len(re.findall(r'C\.mint', CODE['Plan.lua'])) >= 8), (True, True))
check('4 mint stays "your blessing, on" and "nobody lacks a blessing"',
      ('Col(MINT, r.has.label' in CODE['Bless.lua'], 'Col(MINT, "nobody lacks a blessing")' in CODE['Bless.lua']), (True, True))
check('4 1.15.0: the swing bars are the class colour, the kicked flash tangerine', ('PALADIN = "F58CBA"' in CODE['Swing.lua'], 'INTERRUPTED, NO_INTERRUPT, INK = "DCDCE4", "8E8E9E", "FF9300"' in CODE['Swing.lua']), (True, True))

finish()
