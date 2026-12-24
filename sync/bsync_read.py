#!/usr/bin/env python3
"""Second step of a sync, on Claude's side: reads what the exporter wrote plus the guide addon's saved file,
and prints the lines that matter: the pad test's verdict and each character's guide step.
Usage: bsync_read.py state.json [BonhommeGuide.lua]
Read-only: it writes nothing."""
import json, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bsync_export

def pad_verdict(pad):
    if pad is None: return ['pad: no test in this file']
    if not isinstance(pad, dict): return ['pad: the pad entry is not a table (%s): nothing can be read from it' % type(pad).__name__]
    out = []
    ids, dev, btn = pad.get('ids'), pad.get('dev'), pad.get('btn')
    if ids is None and 'v' not in pad and pad.get('on') is None:
        # the device line of 23 Nov sets v first; without it nothing tells "not run" from "stopped at its first call"
        out.append('pad: no device list: the device line was not run, or it stopped at its first call (then this client has neither GamePadEnable nor C_GamePad)')
    elif ids is None:
        out.append('pad: the device line stopped before the list of pads: C_GamePad.GetAllDeviceIDs is missing on this client (GamePadEnable = %r)' % pad.get('on'))
    elif not ids:
        out.append('pad: the client has the pad API and sees no pad (GamePadEnable = %r)' % pad.get('on'))
    else:
        out.append('pad: the client sees %d device(s)' % len(ids))
        devs = dev if isinstance(dev, list) else list((dev or {}).values())
        if not devs: out.append('pad: C_GamePad.GetDeviceRawState is missing: no device details')
        for d in devs:
            if isinstance(d, dict): out.append('pad: device %r, vendor %s, product %s, %s buttons, %s axes' % (d.get('name'), d.get('vendorID'), d.get('productID'), d.get('rawButtonCount'), d.get('rawAxisCount')))
    if btn is None:
        out.append('pad: the capture line was not run')
    elif not btn:
        out.append('pad: no press arrived: ' + ('the capture frame was armed' if pad.get('ok') else 'frames cannot take pad buttons on this client (EnableGamePadButton missing)'))
    else:
        order = ['A', 'B', 'C-up', 'C-right', 'C-down', 'C-left', 'Z', 'R', 'L', 'ZR', 'Start', 'D-up', 'D-right', 'D-down', 'D-left']
        out.append('pad: %d presses of 15 expected' % len(btn))
        for i, b in enumerate(btn): out.append('   %-8s -> %s' % (order[i] if i < len(order) else 'extra', b))
        dup = sorted({b for b in btn if btn.count(b) > 1})
        if dup: out.append('pad: the same name came twice: %s (two buttons share a name, or one was pressed twice)' % ', '.join(dup))
    return out

def main(argv):
    if len(argv) not in (2, 3):
        print(__doc__)
        return 2
    try:
        state = json.load(open(argv[1], encoding='utf-8'))
    except (OSError, ValueError) as e:
        sys.stderr.write('cannot read %s: %s\n' % (argv[1], e))
        return 1
    for line in pad_verdict(state.get('pad')): print(line)
    if len(argv) > 2 and not os.path.exists(argv[2]):
        print('guide: no file at %s' % argv[2])
    elif len(argv) > 2:
        g = bsync_export.load(argv[2]).get('BonhommeGuideDB') or {}
        for name, c in sorted((g.get('characters') or {}).items()):
            print('guide: %s step %s of %s: %s (saved %s)' % (name, c.get('step'), c.get('of'), c.get('head'), c.get('updated')))
        d = g.get('diag')
        if d: print('guide check: position %s, facing %s, drawn arrow %s, font %s, locale %s, unresolved %s, renamed %s' % (d.get('position'), d.get('facing'), d.get('lines'), d.get('font'), d.get('locale'), d.get('unresolved'), d.get('names')))
        if g.get('problem'): print('guide problem recorded:', g['problem'])
    return 0

if __name__ == '__main__':
    sys.exit(main(sys.argv))
