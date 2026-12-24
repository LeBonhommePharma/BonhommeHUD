"""Makes the folder that the one shared line installs from. It publishes nothing: it only writes files where you say.

usage: python3 share/build.py OUT [--from URL] [--draft]

  OUT         a folder that is empty or not there yet
  --from URL  the address the folder will be served at (default https://thebonhomme.com/bhud)
  --draft     build even when the add-on is not ready for somebody else's computer, or out of the author's working
              repository instead of the copy for others (tests only, never to publish)

What it writes, and all that would be public:
  mac                        share/mac.sh, what "curl -fsSL URL/mac | bash" runs
  win                        share/win.ps1, what "irm URL/win | iex" runs
  index.html                 share/page.html, the page at URL: the right line for each computer, with a Copy button. It takes its
                             colours, letters and logo from the site it stands on (/tokens.css, /assets/)
  art/                       share/page/art, the pictures of that page
  latest.txt                 the version on offer and the SHA-256 of its zip
  BonhommeHUD-<version>.zip  the add-on's folder as the game reads it: every file of addons/BonhommeHUD but its .md
                             pages and PlanData.lua, with LICENSE and share/READ-ME.txt
  BonhommeHUD.zip            the same zip under a name that never changes, for the page's link: by hand

PlanData.lua stays home: its prices are AHledger's, whose terms want no copy kept past its day, and the gold plan made
from them is LP's own. The add-on has to run without it, so the build stops while Plan.lua cannot.

The version is the "## Version:" line of the .toc. The same files give the same zip with the same Python, byte for byte,
so anybody can build it again and compare. When a new version goes up, leave the zip before it in place for a day: a copy of
latest.txt kept on the way still names it.
"""
import hashlib
import pathlib
import re
import sys
import zipfile

SHARE = pathlib.Path(__file__).resolve().parent
REPO = SHARE.parent
ADDON = REPO / 'addons' / 'BonhommeHUD'
HOME = 'https://thebonhomme.com/bhud'
HOME_ONLY = 'PlanData.lua'
READY = re.compile(r'^if not Data\(\) then return end', re.M)       # in Plan.lua: without its data it stops there


def version():
    m = re.search(r'^## Version: ([0-9]+(?:\.[0-9]+)*)$', (ADDON / 'BonhommeHUD.toc').read_text(encoding='utf-8'), re.M)
    if not m:
        sys.exit('no version in BonhommeHUD.toc')
    return m.group(1)


def package(new, home):
    """name in the zip -> bytes"""
    files = {p.relative_to(ADDON).as_posix(): p.read_bytes()
             for p in ADDON.rglob('*') if p.is_file() and p.suffix != '.md' and not p.name.startswith('.') and p.name != HOME_ONLY}
    toc = files['BonhommeHUD.toc'].decode('utf-8')
    for gone in (r'^%s\r?\n' % re.escape(HOME_ONLY), r'/bhud plan shows the gold plan[^.]*\. '):
        toc = re.sub(gone, '', toc, flags=re.M)
    if HOME_ONLY in toc or 'gold plan' in toc:
        sys.exit('BonhommeHUD.toc has changed: it still names %s or the gold plan' % HOME_ONLY)
    files['BonhommeHUD.toc'] = toc.encode('utf-8')
    listed = re.findall(r'^(?!#)(\S.*?)\s*$', files['BonhommeHUD.toc'].decode('utf-8'), re.M)
    missing = [f for f in listed if f.replace('\\', '/') not in files]
    if missing:
        sys.exit('the .toc names files that are not there: ' + ', '.join(missing))
    files['LICENSE'] = (REPO / 'LICENSE').read_bytes()
    files['READ-ME.txt'] = (SHARE / 'READ-ME.txt').read_text(encoding='utf-8').replace('{version}', new).replace('{from}', home).encode('utf-8')
    return files


def main(argv):
    args, home = argv[1:], HOME
    draft = '--draft' in args
    args = [a for a in args if a != '--draft']
    if '--from' in args:
        i = args.index('--from')
        home = args[i + 1].rstrip('/') if i + 1 < len(args) else ''
        del args[i:i + 2]
    if len(args) != 1 or args[0].startswith('-') or not re.match(r'https?://[^\s\'"$`\\]+$', home):
        print(__doc__.strip())
        return 2
    if not draft and not READY.search((ADDON / 'Plan.lua').read_text(encoding='utf-8')):
        sys.exit('not ready for somebody else: Plan.lua still needs %s, which is not in the package' % HOME_ONLY)
    if not draft and (SHARE / 'public_copy.py').exists():
        sys.exit('not from the working repository: make the copy for others first (share/public_copy.py) and run its share/build.py')
    out = pathlib.Path(args[0])
    if out.exists() and any(out.iterdir()):
        sys.exit('%s is not empty' % out)
    out.mkdir(parents=True, exist_ok=True)
    new = version()
    name = 'BonhommeHUD-%s.zip' % new
    with zipfile.ZipFile(out / name, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for f, data in sorted(package(new, home).items()):
            i = zipfile.ZipInfo('BonhommeHUD/' + f, (1980, 1, 1, 0, 0, 0))      # no clock and no owner in it
            i.compress_type, i.external_attr, i.create_system = zipfile.ZIP_DEFLATED, 0o100644 << 16, 3
            z.writestr(i, data)
    digest = hashlib.sha256((out / name).read_bytes()).hexdigest()
    (out / 'latest.txt').write_bytes(('version=%s\nsha256=%s\n' % (new, digest)).encode('ascii'))
    (out / 'BonhommeHUD.zip').write_bytes((out / name).read_bytes())
    for src, dst in (('mac.sh', 'mac'), ('win.ps1', 'win'), ('page.html', 'index.html')):
        text = (SHARE / src).read_text(encoding='ascii')
        if HOME not in text:
            sys.exit('%s does not name %s' % (src, HOME))
        (out / dst).write_bytes((text.replace(HOME, home)).encode('ascii'))
    (out / 'art').mkdir()
    for p in sorted((SHARE / 'page' / 'art').iterdir()):
        (out / 'art' / p.name).write_bytes(p.read_bytes())
    for p in sorted(out.rglob('*')):
        if p.is_file():
            print('%9d  %s' % (p.stat().st_size, p.relative_to(out).as_posix()))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
