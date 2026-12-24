"""Rebuild installers/install_bonhommehud.sh and install_n64hud.sh from the addon folders in this repo.

usage: python3 installers/src/build_hud_installers.py [--check]

  (no option)  write the three installers
  --check      write nothing; exit 1 when an installer in the repo is not what the addon folders would build

Each installer carries the addon's files inside itself, with a SHA-256 for every file, so an installer and the
addon folder it was built from have to move together. The version comes from the "## Version:" line of the .toc,
and the line each prints when it is done from installers/src/next/<addon>.txt (one file per addon).

BonhommeHUD and BonhommeGuide use the generic template (installer_generic.sh, same steps as build_generic.py): every
file in addons/BonhommeHUD or addons/BonhommeGuide (BonhommeGuide since 0.13.0, 13 Dec 2026). N64HUD uses its own template (installer_main.sh, same steps as build_installer.py): the .toc,
the .lua, README.md, tests/test_n64hud.lua and the two key-binding lists in installers/src/payload/. On 12 Dec 2026
both steps were checked by rebuilding the 23 Nov installers from the 23 Nov files: byte for byte the same.
"""
import base64
import hashlib
import pathlib
import re
import sys

SRC = pathlib.Path(__file__).resolve().parent
REPO = SRC.parent.parent


def version(toc):
    m = re.search(r'^## Version: (\S+)$', toc.read_text(encoding='utf-8'), re.M)
    assert m, 'no "## Version:" line in %s' % toc
    return m.group(1)


def next_line(addon):
    """The "In game:" line the installer prints when it is done, from installers/src/next/<addon>.txt. One file per
    addon: when both lines sat next to each other in this script, two addons' releases built side by side would edit
    neighbouring lines, which git refuses to merge (as it refused README's version lines for pull requests 14 and 15
    on 13 Dec 2026)."""
    path = SRC / 'next' / (addon + '.txt')
    text = path.read_text(encoding='utf-8').rstrip('\n')
    assert text and '\n' not in text and '@@' not in text, 'one line, without @@, in %s' % path
    return text


# Carries a font or a picture as text. The tool that turns it back is told -d on some Macs and -D on others, where -d may mean something
# else, so it is asked first; the installer checks the SHA-256 of every file after.
UNPACK = '''# a font or a picture is carried as text; which letter turns it back depends on the Mac
unpack() {
  if [ "$(printf 'QQ==' | base64 -d 2>/dev/null)" = A ]; then base64 -d
  elif [ "$(printf 'QQ==' | base64 -D 2>/dev/null)" = A ]; then base64 -D
  else openssl base64 -d; fi
}
'''


def build_generic(addon):
    root = REPO / 'addons' / addon
    nxt = next_line(addon)
    slug, ver = addon.lower(), version(root / (addon + '.toc'))
    files = sorted(str(p.relative_to(root)) for p in root.rglob('*') if p.is_file() and not p.name.startswith('.') and p.name != 'PlanData.lua')
    pay, shas = [], []
    for i, rel in enumerate(files):
        data = (root / rel).read_bytes()
        if b'\0' in data:          # a font or a picture: carried as base64, byte for byte
            pay = pay if UNPACK in pay else [UNPACK] + pay
            pay.append("payload_%d() {\nunpack <<'%s'\n%s%s\n}\n" % (i, 'BH_PAYLOAD_END_%d' % i, base64.encodebytes(data).decode('ascii'), 'BH_PAYLOAD_END_%d' % i))
            shas.append('    "%s") echo %s ;;' % (rel, hashlib.sha256(data).hexdigest()))
            continue
        text = data.decode('utf-8')
        if not text.endswith('\n'):
            text += '\n'
        delim = 'BH_PAYLOAD_END_%d' % i
        assert delim not in text
        pay.append("payload_%d() {\ncat <<'%s'\n%s%s\n}\n" % (i, delim, text, delim))
        shas.append('    "%s") echo %s ;;' % (rel, hashlib.sha256(text.encode('utf-8')).hexdigest()))
    fors = ['payload_for() {', '  case "$1" in'] + ['    "%s") payload_%d ;;' % (rel, i) for i, rel in enumerate(files)] + ['    *) return 1 ;;', '  esac', '}']
    s = (SRC / 'installer_generic.sh').read_text(encoding='utf-8')
    s = s.replace('@@PAYLOADS@@', '\n'.join(pay) + '\n' + '\n'.join(fors)).replace('@@SHAS@@', '\n'.join(shas)).replace('@@FILES@@', ' '.join(files))
    s = s.replace('@@ADDON@@', addon).replace('@@VERSION@@', ver).replace('@@SLUG@@', slug).replace('@@NEXT@@', nxt)
    assert '@@' not in s, [line for line in s.split('\n') if '@@' in line][:3]
    return REPO / 'installers' / ('install_%s.sh' % slug), s, ver, files


def build_n64hud():
    root = REPO / 'addons' / 'N64HUD'
    ver = version(root / 'N64HUD.toc')
    files = [('toc', root / 'N64HUD.toc', 'N64HUD.toc'), ('lua', root / 'N64HUD.lua', 'N64HUD.lua'), ('readme', root / 'README.md', 'README.md'),
             ('tests', root / 'tests' / 'test_n64hud.lua', 'tests/test_n64hud.lua'),
             ('binds_pve', SRC / 'payload' / 'binds_pve.txt', 'binds_pve'), ('binds_pvp', SRC / 'payload' / 'binds_pvp.txt', 'binds_pvp')]
    pay, shas = [], []
    for name, path, key in files:
        data = path.read_bytes()
        if not data.endswith(b'\n'):
            data += b'\n'
        delim = 'N64HUD_PAYLOAD_END_%s' % name
        assert delim.encode() not in data
        pay.append("payload_%s() {\ncat <<'%s'\n%s%s\n}\n" % (name, delim, data.decode('utf-8'), delim))
        shas.append('    "%s") echo %s ;;' % (key, hashlib.sha256(data).hexdigest()))
    s = (SRC / 'installer_main.sh').read_text(encoding='utf-8')
    s = s.replace('@@VERSION@@', ver).replace('@@PAYLOADS@@', '\n'.join(pay)).replace('@@SHAS@@', '\n'.join(shas))
    assert '@@' not in s, [line for line in s.split('\n') if '@@' in line][:3]
    return REPO / 'installers' / 'install_n64hud.sh', s, ver, [key for _, _, key in files]


def main():
    check = '--check' in sys.argv[1:]
    stale = 0
    for out, text, ver, files in (build_generic('BonhommeHUD'), build_n64hud()):
        if check:
            same = out.is_file() and out.read_text(encoding='utf-8') == text
            print('%s %s: %s' % (out.name, ver, 'matches the addon folder' if same else 'DOES NOT match the addon folder; run this script without --check'))
            stale += 0 if same else 1
        else:
            out.write_text(text, encoding='utf-8')
            print('%s: version %s, %d bytes, %d files: %s' % (out.name, ver, len(text), len(files), ' '.join(files)))
    sys.exit(1 if stale else 0)


if __name__ == '__main__':
    main()
