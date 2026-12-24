# -*- coding: utf-8 -*-
"""Agent B, lens "colour-coded information hierarchy": one colour language across unit frames, nameplates,
the guide card and the bars, written into the ElvUI profile "Bonhomme-TV-Desk" only.

usage: python3 -I build.py <ElvUI.lua in> <ElvUI.lua out> [changes.json]

Rules kept here:
  * only the Desk profile block changes; every other line stays byte-identical (checked before writing);
  * the Enthalpic profile key must point at Bonhomme-TV-Desk before and after (it is not edited);
  * every key written has its path in LP's saved file, in some profile (evidence column E1), or, where marked E2,
    the r/g/b components of a colour table whose path is in the file, or the same element key on a sibling
    nameplate unit. Anything else is an in-game step (see REPORT), never a guess written to disk;
  * each value is checked against the value it must hold now (ABSENT = not saved); any other value stops the build.
The file is parsed as data (svlib) and never run. Nothing is printed from the profile keys (character names)."""
import json
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, __import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '..', '..', 'tools'))
from svedit import SV  # noqa: E402
import svlib  # noqa: E402

PROFILE = '["Bonhomme-TV-Desk"]'
ABSENT = object()

# ---- the colour language (hex -> 0..1, 3 decimals)
def rgb(h):
    return tuple(round(int(h[i:i + 2], 16) / 255.0, 3) for i in (1, 3, 5))

TEAL, VIOLET, GOLD, GREEN = rgb('#22d3ee'), rgb('#a78bfa'), rgb('#fbbf24'), rgb('#34d399')
INK, MUTED, PANEL = rgb('#d4dced'), rgb('#8a93a8'), rgb('#0b0e14')
ALARM = rgb('#ef4444')   # the one hue added to LP's palette: danger to you (it has no red)

CHANGES = []   # (path tuple, key, new lua text, expected old python value or ABSENT, why, evidence)


def colour(path, new, old, why, ev='E1'):
    """r, g, b of one colour table. old: (r, g, b) with ABSENT for a component that is not saved."""
    for k, n, o in zip('rgb', new, old):
        CHANGES.append((path, k, '%g' % n, o, why, ev))


def one(path, key, new, old, why, ev='E1'):
    CHANGES.append((path, key, new, old, why, ev))


A = ABSENT
NP, UF = ('nameplates', 'colors'), ('unitframe', 'colors')
# -------------------------------------------------------------------------------- nameplates: what to hit, what is a threat
colour(NP + ('threat', 'goodColor'), GREEN, (0.29, 0.678, 0.3), 'threat safe (DPS: not on you; tank: held) = green "safe"')
colour(NP + ('threat', 'badColor'), ALARM, (0.78, 0.25, 0.25), 'threat bad (DPS: on you; tank: lost) = alarm red')
colour(NP + ('threat', 'goodTransition'), GOLD, (A, A, A), 'threat changing hands = gold "act now" (path in Default profile)')
colour(NP + ('glowColor',), GOLD, (A, 0.82, 0.1), 'your target\'s plate glow = gold, the thing you act on')
colour(NP + ('castNoInterruptColor',), MUTED, (A, A, A), 'cast you cannot kick = muted grey "nothing to do"', 'E2: table in Default profile (alpha only); r/g/b as every colour table')
SEL = NP + ('selection',)
colour(SEL + ('[0]',), ALARM, (0.78, 0.25, 0.25), 'hostile = alarm red')
# [2] (neutral) is the second positional entry of the table: handled by POSITIONAL below
colour(SEL + ('[3]',), GREEN, (A, A, A), 'friendly NPC = green (path in Default profile)')
for idx, why in (('[5]', 'player (extended colours)'), ('[6]', 'party'), ('[7]', 'party, war mode'), ('[13]', 'battleground friendly')):
    colour(SEL + (idx,), GREEN, (0.2, 0.71, 0.0), why + ' = green')
colour(SEL + ('[8]',), GREEN, (A, 0.71, 0.0), 'friend-list player = green', 'E2: table saved with g/b only in every profile; r as every colour table')
POSITIONAL = [(SEL, 2, GOLD, (0.85, 0.768, 0.36), 'neutral = gold: you choose to engage (WoW yellow, palette gold)')]
one(('nameplates', 'units', 'ENEMY_NPC', 'eliteIcon'), 'size', '24', 16.0, 'classification icon (elite/rare) readable at 1.1 m')
one(('nameplates', 'units', 'ENEMY_NPC', 'level'), 'fontSize', '18', 12.0, 'level carries con colour + classification: glance size')
one(('nameplates', 'units', 'ENEMY_NPC', 'level'), 'format', '"[difficultycolor][level][shortclassification]"', A,
    'con colour (grey..red) + "+" elite / "r" rare on every enemy plate', 'E2: path on ENEMY_PLAYER and FRIENDLY_PLAYER (Bonhomme-Merged)')
# -------------------------------------------------------------------------------- unit frames: same meaning as the plates
colour(UF + ('castColor',), GOLD, (0.02, 1.0, 0.0), 'interruptible cast on the target frame = gold "kick it" (was green = "safe")')
one(UF, 'castReactionColor', 'false', True, 'NPC casts coloured by interruptibility, not by reaction (your own cast keeps class colour)')
colour(UF + ('health_backdrop',), PANEL, (0.0, 0.0, 0.0), 'missing health on the panel colour')
colour(UF + ('power_backdrop',), PANEL, (0.0, 0.0, 0.0), 'panel colour')
colour(UF + ('castbar_backdrop',), PANEL, (0.0, 0.0, 0.0), 'panel colour')
colour(('unitframe', 'units', 'target', 'castbar', 'textColor'), INK, (1.0, 1.0, 1.0), 'cast text in ink, not pure white')
colour(('unitframe', 'units', 'player', 'RestIcon', 'color'), VIOLET, (0.0, 0.44, 0.87), 'rested = progression = violet (XP, guide level band)')
# -------------------------------------------------------------------------------- accents: pink (class colour) carried no meaning
colour(('general', 'valuecolor'), TEAL, (0.95686274766922, 0.5490196347236633, 0.729411780834198), 'value text (coords, clock) = teal "you / where"')
colour(('general', 'customGlow', 'color'), GOLD, (0.95686274766922, 0.5490196347236633, 0.729411780834198), 'proc glow on buttons = gold "act now"')
colour(('general', 'backdropcolor'), PANEL, (0.09803921729326248,) * 3, 'frame backdrops = panel #0b0e14')
colour(('general', 'backdropfadecolor'), PANEL, (0.0, 0.0, 0.0), 'faded backdrops = panel, alpha kept')
colour(('actionbar', 'targetReticleColor'), GOLD, (0.95, 0.54, 0.72), 'targeting reticle = gold "act"')
colour(('chat', 'tabSelectorColor'), TEAL, (0.95686274766922, 0.5490196347236633, 0.729411780834198), 'selected chat tab = teal "you are here"')
# -------------------------------------------------------------------------------- fade what is not needed out of combat
one(('actionbar',), 'globalFadeAlpha', '0.8', 0.63, 'bars 80 % transparent out of combat (was 63 %); full in combat, on target, low health')
one(('chat',), 'fade', 'true', False, 'chat text fades after inactivity')
# -------------------------------------------------------------------------------- one clash found in the Desk layout
one(('movers',), 'DebuffsMover', '"BOTTOMRIGHT,ElvUIParent,BOTTOM,-154,256"', 'BOTTOMRIGHT,ElvUIParent,BOTTOM,-154,236',
    'debuff row bottom y 844 -> 824: it overlapped the top 12 px of the 84 px player frame (top y 832); now 8 px gap')


def stop(msg):
    raise SystemExit('build: ' + msg + ' Nothing was written.')


def lua(text):
    return svlib.loads('X = ' + text)['X']


def same(a, b):
    if isinstance(a, float) or isinstance(b, float):
        try:
            return abs(float(a) - float(b)) < 1e-12 and type(a) is not bool and type(b) is not bool
        except (TypeError, ValueError):
            return False
    return a == b


def enthalpic_key(lines):
    """The value of the one profile key whose name holds Enthalpic. The key itself is never returned or printed."""
    i = lines.index('["profileKeys"] = {')
    j = i + lines[i:].index('},')
    hits = [l for l in lines[i + 1:j] if 'Enthalpic' in l.split('"] = ')[0] and '"] = "' in l]
    hits = [l for l in hits if l.split('"] = ')[0].count('"') == 1]
    vals = {l.split('"] = ', 1)[1].rstrip(',') for l in hits}
    return vals


def build(src, dst, changes_path=None):
    if os.path.abspath(src) == os.path.abspath(dst) or (os.path.exists(dst) and os.path.samefile(src, dst)):
        stop('the output is the input file.')
    sv = SV(src)
    sv.check()
    if sv.eol != '\r\n':
        stop('the input is not CRLF.')
    original = list(sv.L)
    if enthalpic_key(original) != {'"Bonhomme-TV-Desk"'}:
        stop('the Enthalpic profile key does not point at Bonhomme-TV-Desk.')
    root = ['["profiles"]', PROFILE]
    a = sv.resolve('ElvDB', root, create=False)
    if a is None or sum(1 for l in sv.L if l.strip() == PROFILE + ' = {') != 1:
        stop('profile Bonhomme-TV-Desk not found exactly once.')
    e0 = sv.end(a)

    def tpath(path):
        return root + [k if k.startswith('[') else '["%s"]' % k for k in path]

    def get(path, key):
        n = sv.resolve('ElvDB', tpath(path), create=False)
        if n is None:
            return ABSENT
        c = sv.child(n, '["%s"]' % key)
        if c is None:
            return ABSENT
        t = sv.L[c].strip()
        if t.endswith('{'):
            stop('%s/%s is a table.' % ('/'.join(path), key))
        return lua(t.split(' = ', 1)[1].rstrip(','))

    done, seen = [], set()
    for path, key, new, old, why, ev in CHANGES:
        p = '/'.join(('#' + k.strip('[]')) if k.startswith('[') else k for k in path) + '/' + key
        if p in seen:
            stop(p + ' listed twice.')
        seen.add(p)
        cur = get(path, key)
        if old is ABSENT:
            if cur is not ABSENT:
                stop('%s should be absent but holds %r.' % (p, cur))
        elif cur is ABSENT or not same(cur, old):
            stop('%s holds %r, written against %r.' % (p, cur, old))
        sv.set('ElvDB', tpath(path), '["%s"]' % key, new)
        done.append({'path': p, 'old': '(absent: ElvUI default)' if old is ABSENT else json.dumps(old), 'new': new, 'why': why, 'evidence': ev})

    # positional entries (the neutral reaction colour is the 2nd unkeyed entry of nameplates.colors.selection)
    for path, pos, new, old, why in POSITIONAL:
        t = sv.resolve('ElvDB', tpath(path), create=False)
        if t is None:
            stop('selection table missing.')
        end, i, n, d, start = sv.end(t), t + 1, 0, 0, None
        while i < end:
            s = sv.L[i].strip()
            if d == 0 and not s.startswith('['):
                n += 1
                if n == pos:
                    start = i
                    break
            x = s.replace('"', '')
            d += x.count('{') - x.count('}')
            i += 1
        if start is None or sv.L[start].strip() != '{':
            stop('positional entry %d of selection is not a table.' % pos)
        for k, nv, ov in zip('rgb', new, old):
            c = sv.child(start, '["%s"]' % k)
            if c is None or not same(lua(sv.L[c].strip().split(' = ', 1)[1].rstrip(',')), ov):
                stop('selection #%d/%s is not %r.' % (pos, k, ov))
            sv.L[c] = '["%s"] = %g,' % (k, nv)
            done.append({'path': 'nameplates/colors/selection/#%d/%s' % (pos, k), 'old': json.dumps(ov), 'new': '%g' % nv, 'why': why, 'evidence': 'E1'})

    e1 = sv.end(a)
    if sv.L[:a] != original[:a] or sv.L[e1 + 1:] != original[e0 + 1:]:
        stop('the edit touched lines outside the Desk block.')
    if enthalpic_key(sv.L) != {'"Bonhomme-TV-Desk"'}:
        stop('the Enthalpic profile key changed.')
    sv.path = dst
    sv.save()
    if changes_path:
        tmp = changes_path + '.tmp'
        with open(tmp, 'w', encoding='utf-8') as f:
            json.dump(done, f, ensure_ascii=False, indent=1)
            f.write('\n')
        os.replace(tmp, changes_path)
    return done, len(original), len(sv.L)


if __name__ == '__main__':
    if len(sys.argv) not in (3, 4):
        raise SystemExit(__doc__)
    d, n_in, n_out = build(sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else None)
    print('values changed:', len(d))
    print('lines in/out:', n_in, n_out)
