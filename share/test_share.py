"""The shared line, from the download to the game's folder, on a made-up game. No game and no internet needed.

usage: python3 share/test_share.py [--bash PATH] [--pwsh COMMAND] [--only mac|win] [--at FOLDER] [--usual-place]

It builds the folder that would be public, serves it on this computer and runs the very lines a player pastes:
  curl -fsSL URL/mac | bash        (needs curl, unzip, diff, shasum: a Mac has them all)
  irm URL/win | iex                (only where PowerShell is: --pwsh, or pwsh on the PATH; else it says it is left out)
  --at FOLDER    makes the games there, not in the computer's own folder for passing files
  --usual-place  one game more, where the game's own installer puts it, found by the line itself and taken out after. Only for a
                 computer without the game: it stops when there is one. share/machines.yml runs it at GitHub.
Without --usual-place the real game is never looked at: every run is told which folder is the game's. Exit 1 when a check fails."""
import hashlib
import html
import http.server
import io
import os
import pathlib
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
import zipfile

SHARE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(SHARE))
import build  # noqa: E402

NAME = 'BonhommeHUD'
res = []


def check(name, ok, seen=''):
    res.append(bool(ok))
    print('%s %s%s' % ('ok  ' if ok else 'FAIL', name, '' if ok else '\n--- seen ---\n%s\n------------' % seen))


def option(name, default):
    return sys.argv[sys.argv.index(name) + 1] if name in sys.argv else default


T = pathlib.Path(tempfile.mkdtemp(prefix='bhud share ', dir=option('--at', None))).resolve()      # a space in it, as in "World of Warcraft"
WEB = T / 'web'
VERSION = build.version()
OLD = '0.0.9'


class Quiet(http.server.SimpleHTTPRequestHandler):
    """GitHub's pages send a file without an ending as bytes, not as text; so does this"""
    def __init__(self, *a, **k):
        super().__init__(*a, directory=str(WEB), **k)

    def log_message(self, *a):
        pass


httpd = http.server.ThreadingHTTPServer(('127.0.0.1', 0), Quiet)
threading.Thread(target=httpd.serve_forever, daemon=True).start()
URL = 'http://127.0.0.1:%d' % httpd.server_address[1]
out = subprocess.run([sys.executable, '-B', str(SHARE / 'build.py'), str(WEB), '--from', URL, '--draft'], capture_output=True, text=True)
check('the folder is built: two scripts, the page and its pictures, the version, one zip under two names', out.returncode == 0 and sorted(p.name for p in WEB.iterdir()) ==
      sorted(['mac', 'win', 'index.html', 'art', 'latest.txt', NAME + '.zip', '%s-%s.zip' % (NAME, VERSION)]), out.stdout + out.stderr)
GOOD = {p.name: p.read_bytes() for p in WEB.iterdir() if p.is_file()}
check('the two zips are the same, and latest.txt names it', GOOD[NAME + '.zip'] == GOOD['%s-%s.zip' % (NAME, VERSION)] and
      GOOD['latest.txt'].decode().split('\n') == ['version=' + VERSION, 'sha256=' + hashlib.sha256(GOOD[NAME + '.zip']).hexdigest(), ''], GOOD['latest.txt'])
PAGE = GOOD['index.html'].decode('ascii')
LINES = [html.unescape(c) for c in re.findall(r'<div class="line"><code>(.*?)</code>', PAGE)]
check('the page gives the very lines tested below', LINES == ['curl -fsSL %s/mac | bash' % URL, 'irm %s/win | iex' % URL,
      'curl -fsSL %s/mac | bash -s -- --undo' % URL, '$env:BHUD_UNDO = 1; irm %s/win | iex' % URL], LINES)
out = subprocess.run([sys.executable, '-B', str(SHARE / 'page' / 'make.py'), '--check'], capture_output=True, text=True)
check('share/page.html is what the parts in share/page make', out.returncode == 0, out.stdout + out.stderr)
SELF = {URL + end for end in ('/', '/mac', '/win', '/art/card.png')} | {'https://github.com/LeBonhommePharma/BonhommeHUD', 'http://www.w3.org/2000/svg'}
check('the page asks nobody else for anything, and may not: no address outside the site, no request of its own, and its own policy forbids both',
      set(re.findall(r"""https?://[^"' <>)]+""", PAGE)) == SELF and not re.findall(r'fetch\(|XMLHttp|sendBeacon|cookie|WebSocket|EventSource|import\(|["\'(]//|<iframe', PAGE)
      and "content=\"default-src 'none'; style-src 'self' 'unsafe-inline'; script-src 'unsafe-inline'; font-src 'self'; img-src 'self'; base-uri 'none'; form-action 'none'\"" in PAGE,
      set(re.findall(r"""https?://[^"' <>)]+""", PAGE)) ^ SELF)
check('all it keeps is day or night, for the rest of the site too', set(re.findall(r"localStorage\.\w+\('([^']*)'", PAGE)) == {'lbp-theme'} and PAGE.count('localStorage') == len(re.findall(r"localStorage\.\w+\('lbp-theme'", PAGE)) and 'sessionStorage' not in PAGE)
named, there = set(re.findall(r'/art/([\w.-]+)', PAGE)), {p.name for p in (WEB / 'art').iterdir()}
check('every picture the page names is there, and no other', named == there, named ^ there)
ids = re.findall(r'\sid="([^"]+)"', PAGE)
points = set(re.findall(r'(?:href|xlink:href)="#([^"]+)"', PAGE)) | {i for v in re.findall(r'aria-(?:controls|labelledby|describedby)="([^"]+)"', PAGE) for i in v.split()} | set(re.findall(r'<label[^>]* for="([^"]+)"', PAGE))
check('no name is given twice on the page, and nothing points at one that is not there', len(ids) == len(set(ids)) and points <= set(ids), [sorted({i for i in ids if ids.count(i) > 1}), points - set(ids)])
check('every picture says what it shows, or that it only decorates', not [i for i in re.findall(r'<img\b[^>]*>', PAGE) if ' alt=' not in i])
LIVE = {f: hashlib.sha256(d).hexdigest() for f, d in build.package(VERSION, URL).items()}


def web(**change):
    """the public folder as built, but for what is named here (None: not there)"""
    for p in WEB.iterdir():
        if p.is_file():
            p.unlink()
    for n, d in {**GOOD, **{k.replace('zip', '%s-%s.zip' % (NAME, VERSION)).replace('latest', 'latest.txt'): v for k, v in change.items()}}.items():
        if d is not None:
            (WEB / n).write_bytes(d)


def prints(root, but=()):
    """every file, folder and link under root, with what is in it"""
    r = {}
    for d, dirs, files in os.walk(root):
        for x in dirs + files:
            p = pathlib.Path(d) / x
            k = p.relative_to(root).as_posix()
            if any(k == b or k.startswith(b + '/') for b in but):
                continue
            r[k] = 'link ' + os.readlink(p) if p.is_symlink() else hashlib.sha256(p.read_bytes()).hexdigest() if p.is_file() else 'folder'
    return r


def differs(before, root):
    now = prints(root)
    return ''.join('%s: %s\n' % (w, ', '.join(sorted(k)[:12])) for w, k in (
        ('gone', before.keys() - now.keys()), ('new', now.keys() - before.keys()), ('changed', {k for k in now.keys() & before.keys() if now[k] != before[k]})) if k)


class Game:
    count = 0

    def __init__(self, have=None, addons=True, top=None):
        Game.count += 1
        self.top = top or T / ('disk %d' % Game.count) / 'World of Warcraft'
        self.root = self.top / '_forever_'
        self.addons = self.root / 'Interface' / 'AddOns'
        self.addon = self.addons / NAME
        (self.root / 'WTF' / 'Account' / 'TEST' / 'SavedVariables').mkdir(parents=True)
        (self.root / 'WTF' / 'Account' / 'TEST' / 'SavedVariables' / 'BonhommeHUD.lua').write_text('BonhommeHUDDB = {}\n')
        (self.root / 'World of Warcraft.app' / 'Contents' / 'MacOS').mkdir(parents=True)
        (self.root / 'Wow.exe').write_text('not a program')
        if addons:
            (self.addons / 'ElvUI').mkdir(parents=True)
            (self.addons / 'ElvUI' / 'ElvUI.toc').write_text('## Version: 16.04\n')
        if have:
            self.put(have)
        self.other = self.others()

    def put(self, v):
        for f, d in build.package(v, URL).items():
            p = self.addon / f
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_bytes(d.replace(b'## Version: ' + VERSION.encode(), b'## Version: ' + v.encode()))
        if v == OLD:
            (self.addon / 'Gone.lua').write_text('-- a file the new version no longer has\n')

    def others(self):
        return prints(self.root, but=('Interface/AddOns/' + NAME, NAME + '-backups', 'Interface/AddOns', 'Interface')) | {
            k: v for k, v in prints(self.root).items() if k.startswith('Interface/AddOns/') and not k.startswith('Interface/AddOns/' + NAME)}

    def version(self):
        try:
            return re.search(r'^## Version: (\S+)', (self.addon / (NAME + '.toc')).read_text(), re.M).group(1)
        except OSError:
            return None

    def whole(self):
        """exactly the new version, nothing more and nothing less"""
        return {k: v for k, v in prints(self.addon).items() if v != 'folder'} == LIVE

    def backups(self):
        b = self.root / (NAME + '-backups')
        return sorted(b.iterdir()) if b.is_dir() else []


# ---- the two ways to run it ------------------------------------------------------------------------------------------
BIN = T / 'bin'
BIN.mkdir()
REAL_PS = shutil.which('ps') or '/bin/ps'
GAME_RE = r'\.app/Contents/MacOS/(World of Warcraft|Wow)'


def tool(name, text):
    p = BIN / name
    p.write_text('#!/bin/sh\n' + text)
    p.chmod(0o755)


class Mac:
    name = 'mac'
    shell = option('--bash', '/bin/bash')

    def run(self, game, undo=False, given=None, env=None, tools=None, timeout=60, script='mac'):
        # the real list of programs, without a World of Warcraft that may be open on this computer
        tool('ps', '"%s" "$@" | grep -viE "%s"\n' % (REAL_PS, GAME_RE.replace('\\', '\\\\')))
        for n, t in (tools or {}).items():
            tool(n, t)
        line = 'curl -fsSL "%s/%s" | "%s"%s' % (URL, script, self.shell, ' -s -- --undo' if undo else '')
        e = {**os.environ, 'PATH': '%s:%s' % (BIN, os.environ['PATH']), 'BHUD_GAME': str(given if given is not None else game.top), **(env or {})}
        r = subprocess.run(['/bin/sh', '-c', line], capture_output=True, text=True, env=e, timeout=timeout)
        for n in (tools or {}):
            (BIN / n).unlink()
        return r.stdout + r.stderr


class Win:
    name = 'win'
    shell = option('--pwsh', shutil.which('pwsh') or '')

    def run(self, game, undo=False, given=None, env=None, timeout=60, script='win', first='', **_):
        g = str(given if given is not None else game.top).replace("'", "''")
        line = "%s$env:BHUD_GAME = '%s'; %sirm %s/%s | iex" % (first, g, '$env:BHUD_UNDO = 1; ' if undo else '', URL, script)
        r = subprocess.run(self.shell.split() + ['-NoProfile', '-NonInteractive', '-Command', line], capture_output=True, text=True, env={**os.environ, **(env or {})}, timeout=timeout)
        return r.stdout + r.stderr


def common(way):
    w = way.name + ': '
    run = way.run
    web()
    # a first-timer
    g = Game(addons=False)
    o = run(g)
    check(w + 'first time: installed, whole, in a game that had no AddOns folder yet', 'DONE: %s %s is installed.' % (NAME, VERSION) in o and g.whole(), o)
    check(w + 'first time: it says that the game settings change and how to put them back', '/bhud revert typed twice' in o, o)
    check(w + 'first time: nothing else in the game changed, the saved settings included', g.others() == g.other)
    before = prints(g.root)
    o = run(g)
    check(w + 'the same line again: says it is the newest and writes nothing', 'is already in place, the newest there is.' in o and prints(g.root) == before, o)
    (g.addon / '.DS_Store').write_text('x')
    if way.name == 'mac':
        o = run(g)
        check(w + "... also when the Finder left its own file in the folder", 'is already in place' in o, o)
    (g.addon / '.DS_Store').unlink()
    o = run(g, undo=True)
    check(w + 'undo after a first install: the add-on is out, all else as it was', 'is out, as before the first install.' in o and g.version() is None and g.others() == g.other, o)
    o = run(g, undo=True)
    check(w + 'undo of that undo: it is back, whole', 'DONE:' in o and g.whole(), o)

    # an update
    g = Game(have=OLD)
    was = prints(g.addon)
    o = run(g)
    check(w + 'an older one: updated, whole, no file left over', 'went from %s to %s.' % (OLD, VERSION) in o and g.whole(), o)
    check(w + 'an older one: it is kept, file for file', len(g.backups()) == 1 and prints(g.backups()[0] / NAME) == was, g.backups())
    check(w + 'an older one: nothing else in the game changed', g.others() == g.other)
    o = run(g, undo=True)
    check(w + 'undo: the older one is back, file for file', '%s %s is back, in place of %s.' % (NAME, OLD, VERSION) in o and prints(g.addon) == was, o)
    o = run(g, undo=True)
    check(w + 'undo again: the newer one is back, whole', '%s %s is back' % (NAME, VERSION) in o and g.whole(), o)
    check(w + 'after all that: nothing else in the game changed, one copy kept, no half-made one', g.others() == g.other and len(g.backups()) == 1, g.backups())

    (g.addon / 'Plan.lua').write_text('damaged')
    (g.addon / 'art' / 'Round.tga').unlink()
    o = run(g)
    check(w + 'the same version with a damaged and a missing file: made whole', 'was not whole and is again.' in o and g.whole(), o)
    g = Game(have='99.0')
    before = prints(g.root)
    o = run(g)
    check(w + 'a newer one than on offer: left alone', 'you have %s 99.0, newer than' % NAME in o and prints(g.root) == before, o)
    a, b = VERSION.split('.')[:2]
    for v, newer in (('%s.%d' % (a, int(b) + 1), True), ('%s.%d.10' % (a, int(b) - 1), False), (VERSION + '.1', True), ('%s.9' % a if int(b) > 9 else '0.9', False)):
        g = Game(have=v)
        o = run(g)
        check(w + 'versions are compared number by number: %s is %s than %s' % (v, 'newer' if newer else 'older', VERSION), (g.version() == v) == newer and 'DONE' in o, o)

    # what stops it: each leaves every file as it was
    def stops(label, words, game=None, **k):
        for have in (OLD, None):
            g = game or Game(have=have)
            before = prints(g.root)
            o = run(g, **k)
            check(w + '%s (%s): stops and changes nothing' % (label, 'older one there' if have else 'first time'), 'STOP: ' + words in o and 'DONE' not in o and prints(g.root) == before, o)
            if game:
                break
    zipped = GOOD['%s-%s.zip' % (NAME, VERSION)]
    web(latest=None)
    stops('the page is not there', 'could not reach')
    web(latest=b'<!DOCTYPE html><title>Sign in to this wifi</title>')
    stops('another page answers, like a hotel\'s wifi', 'what http')
    web(zip=None)
    stops('the zip is not there', '%s-%s.zip did not come through' % (NAME, VERSION))
    web(zip=zipped[:-1000])
    stops('the zip is cut short', '%s-%s.zip arrived damaged' % (NAME, VERSION))
    web(zip=zipped[:5000] + bytes([zipped[5000] ^ 1]) + zipped[5001:])
    stops('one byte of the zip is wrong', '%s-%s.zip arrived damaged' % (NAME, VERSION))
    f = io.BytesIO()
    with zipfile.ZipFile(f, 'w') as z:
        z.writestr('Other/Other.toc', '## Version: %s\n' % VERSION)
    web(zip=f.getvalue(), latest=('version=%s\nsha256=%s\n' % (VERSION, hashlib.sha256(f.getvalue()).hexdigest())).encode())
    stops('the zip holds another add-on', '%s-%s.zip does not hold %s %s' % (NAME, VERSION, NAME, VERSION))
    web()
    stops('no internet', 'could not reach', env={'BHUD_FROM': 'http://127.0.0.1:9'})
    g = Game()
    stops('nothing to undo', 'there is nothing to undo', game=g, undo=True)
    g = Game()
    stops('a folder without the game', 'there is no World of Warcraft: Forever in', game=g, given=T)
    g = Game()
    (T / 'elsewhere').mkdir(exist_ok=True)
    g.addon.symlink_to(T / 'elsewhere', target_is_directory=True)
    stops('the add-on is a link to another folder', '%s is a link' % g.addon, game=g)
    g.addon.unlink()

    # where the game is: the folder above, the game's own, or one inside it
    for given in ('', '_forever_', '_forever_/Interface/AddOns'):
        g = Game(have=OLD)
        o = run(g, given=str(g.top / given) + ('/' if given == '_forever_' else ''))
        check(w + 'the folder given as .../World of Warcraft/%s' % given, g.whole(), o)

    # the game is open: a real program that runs out of the game's folder
    g = Game(have=OLD)
    place = g.root / 'World of Warcraft.app' / 'Contents' / 'MacOS' / 'World of Warcraft' if way.name == 'mac' else g.root / 'Wow.exe'
    if way.name == 'mac':
        play = subprocess.Popen([str(place), '60'], executable=shutil.which('sleep'))      # listed under the game's name, as the game is
    else:
        shutil.copy(shutil.which('ping' if os.name == 'nt' else 'sleep'), place)
        place.chmod(0o755)
        play = subprocess.Popen([str(place)] + (['-n', '60', '127.0.0.1'] if os.name == 'nt' else ['60']), stdout=subprocess.DEVNULL)
    time.sleep(0.5)
    try:
        before = prints(g.root)
        o = run(g, tools={'ps': 'exec "%s" "$@"\n' % REAL_PS})
        check(w + 'the game is open: stops and changes nothing', 'STOP: World of Warcraft is open.' in o and prints(g.root) == before, o)
    finally:
        play.kill()
        play.wait()

    # the script itself cut off on the way: nothing runs, wherever the cut falls
    text, bad = GOOD[way.name], []
    g = Game(have=OLD)
    before = prints(g.root)
    cuts = [int(len(text) * i / (8 if way.name == 'win' else 60)) for i in range(1, 8 if way.name == 'win' else 60)] + [len(text) - n for n in ((2, 9) if way.name == 'win' else (2, 5, 9, 12))]
    for n in cuts:
        (WEB / 'cut').write_bytes(text[:n])
        o = run(g, script='cut')
        if prints(g.root) != before:
            bad.append(n)
            break
    check(w + 'the script cut off at %d places: never touches the game' % len(cuts), not bad, bad)
    web()


def only_mac(way):
    run = way.run
    g = Game(have=OLD)
    before = prints(g.root)
    o = run(g, tools={'ps': 'exit 1\n'})
    check('mac: a window that cannot see the running programs: stops and changes nothing', "STOP: this window can't see" in o and prints(g.root) == before, o)
    o = run(g, tools={'ps': 'echo "1 /sbin/launchd"\n'})
    check('mac: ... or sees only a few of them', "STOP: this window can't see" in o and prints(g.root) == before, o)
    # the change itself is two renames: the second fails, or the window closes between them
    mv, count = shutil.which('mv'), T / 'count'
    wrap = 'n=$(cat "%s" 2>/dev/null || echo 0); n=$((n + 1)); echo $n > "%s"\n' % (count, count)
    old = prints(g.addon)
    count.unlink(missing_ok=True)
    o = run(g, tools={'mv': wrap + '[ $n = 1 ] && exit 1\nexec "%s" "$@"\n' % mv})
    check('mac: the old copy cannot be moved: stops and changes nothing', 'STOP: could not move the old copy' in o and prints(g.root) == before, o)
    for label, second in (('fails', '[ $n = 2 ] && exit 1\n'), ('is cut off by a closed window', '[ $n = 2 ] && { kill -HUP $PPID; sleep 1; exit 1; }\n'), ('is cut off by Ctrl-C', '[ $n = 2 ] && { kill -INT $PPID; sleep 1; exit 1; }\n')):
        count.unlink(missing_ok=True)
        o = run(g, tools={'mv': wrap + second + 'exec "%s" "$@"\n' % mv})
        check('mac: the last step %s: the old copy is back, file for file' % label, prints(g.addon) == old and 'DONE' not in o and 'The copy you had is back in place.' in o, o)
        check('mac: ... and every other file is as it was, with nothing half made', prints(g.root) == before, g.backups())
        check('mac: ... so an undo has nothing to undo, and takes nothing out', 'there is nothing to undo' in run(g, undo=True) and prints(g.root) == before)
    g2 = Game(have=OLD)
    count.unlink(missing_ok=True)
    o = run(g2, tools={'mv': wrap + '[ $n -ge 2 ] && exit 1\nexec "%s" "$@"\n' % mv})
    kept = [p for p in g2.backups() if (p / NAME).is_dir()]
    check('mac: the last step fails and so does putting the old copy back: it says where the old copy is, whole', len(kept) == 1 and prints(kept[0] / NAME) == old and
          'The copy you had is safe in %s.' % (kept[0] / NAME) in o and 'DONE' not in o, o)
    o = run(g)
    check('mac: ... and the next run updates it', g.whole(), o)
    g = Game(have=OLD)
    before = prints(g.root)
    o = run(g, tools={'cp': 'exec 2>/dev/null; "%s" "$@"; for l; do :; done; rm -f "$l/Plan.lua"; exit 0\n' % shutil.which('cp')})
    check('mac: a file lost while copying: stops and changes nothing', 'STOP: could not write the new copy' in o and prints(g.root) == before, o)
    if os.geteuid() != 0:
        g = Game(have=OLD)
        g.root.chmod(0o555)
        before = prints(g.root)
        o = run(g)
        g.root.chmod(0o755)
        check('mac: a game folder that cannot be written: stops and changes nothing', "STOP: can't write in" in o and prints(g.root) == before, o)
    # found by itself, but only where no real game could be found in its place
    if not pathlib.Path('/Applications/World of Warcraft').exists():
        g = Game(have=OLD)
        home = T / 'home'
        (home / 'Applications').mkdir(parents=True)
        o = run(g, given='', env={'HOME': str(home)})
        check('mac: no game on this computer: says so and says what to do', 'STOP: World of Warcraft: Forever was not found.' in o and '--game' in o, o)
        (home / 'Applications' / 'World of Warcraft').symlink_to(g.top)
        o = run(g, given='', env={'HOME': str(home)})
        check('mac: the game is found by itself', g.whole(), o)
    o = subprocess.run(['/bin/sh', '-c', 'curl -fsSL "%s/mac" | "%s" -s -- --help' % (URL, way.shell)], capture_output=True, text=True).stdout
    check('mac: an option it does not know: names the two it has', 'STOP: unknown option --help.' in o, o)


def only_win(way):
    # the change itself is two renames. In the script served here, the one of this number fails
    def fails(n):
        rename = b'[IO.Directory]::Move($old, $new)'
        assert GOOD['win'].count(rename) == 1
        (WEB / 'fails').write_bytes(GOOD['win'].replace(rename, b"$global:n++; if ($global:n %s) { throw 'the disk went away' }; " % n + rename))
        return {'script': 'fails'}
    g = Game(have=OLD)
    before = prints(g.root)
    o = way.run(g, **fails(b'-eq 1'))
    check('win: the old copy cannot be moved: stops and changes nothing', 'STOP: could not move the copy you had' in o and prints(g.root) == before, o)
    o = way.run(g, **fails(b'-eq 2'))
    check('win: the last step fails: the old copy is back and every other file is as it was, with nothing half made', prints(g.root) == before and 'DONE' not in o and
          'The copy you had is back in place.' in o, o)
    o = way.run(g, undo=True)
    check('win: ... so an undo has nothing to undo, and takes nothing out', 'there is nothing to undo' in o and prints(g.root) == before, o)
    if os.name == 'nt':
        with open(g.addon / 'Plan.lua', 'rb'):      # Windows will not move a folder while a program reads a file in it
            o = way.run(g)
        check('win: a program has one of the files open: stops and changes nothing', 'STOP: could not move the copy you had' in o and prints(g.root) == before, o + differs(before, g.root))
        everyone = '*S-1-1-0'
        subprocess.run(['icacls', str(g.root), '/deny', everyone + ':(OI)(CI)(WD,AD,DC,DE)'], check=True, stdout=subprocess.DEVNULL)
        o = way.run(g)
        subprocess.run(['icacls', str(g.root), '/remove:d', everyone], check=True, stdout=subprocess.DEVNULL)
        check('win: a game folder that cannot be written: stops and changes nothing', 'STOP: could not write the new copy' in o and prints(g.root) == before, o + differs(before, g.root))
    g2 = Game(have=OLD)
    o = way.run(g2, **fails(b'-ge 2'))
    kept = [p for p in g2.backups() if (p / NAME).is_dir()]
    check('win: the last step fails and so does putting the old copy back: it says where the old copy is, whole', len(kept) == 1 and prints(kept[0] / NAME) == prints(g.addon) and
          'The copy you had is safe in %s.' % (kept[0] / NAME) in o and 'DONE' not in o, o)
    o = way.run(g)
    check('win: ... and the next run updates it', g.whole(), o)
    g2 = Game(have=OLD)
    o = way.run(g2, given=g2.top.name, first="Set-Location -LiteralPath '%s'; " % g2.top.parent)
    check('win: a folder given from where the window stands, not in full', g2.whole(), o)
    o = way.run(g, given='', env={'BHUD_GAME': ''}, first="function Get-PSDrive { @() }; ")
    check('win: no game on this computer: says so and says what to do', 'STOP: World of Warcraft: Forever was not found.' in o and '$env:BHUD_GAME' in o, o)
    o = way.run(g, given='', first="function Get-PSDrive { @([pscustomobject]@{ Root = '%s' }) }; " % g.top.parent)
    check('win: the game is found by itself on a disk', 'is already in place' in o, o)
    o = way.run(g, given='', first="function Get-PSDrive { @() }; function Get-ItemProperty { [pscustomobject]@{ InstallPath = '%s' } }; " % (str(g.top / '_retail_') + '/'))
    check("win: the game is found by what its own installer wrote down, whichever version of the game that names", 'is already in place' in o, o)


def usual(way):
    top = pathlib.Path(r'C:\Program Files (x86)' if way.name == 'win' else '/Applications') / 'World of Warcraft'
    if top.exists():
        check('%s: --usual-place is for a computer without the game, and %s is there' % (way.name, top), False)
        return
    try:
        g = Game(have=OLD, top=top)
        was = prints(g.root)
        o = way.run(g, given='')
        check('%s: the game where its own installer puts it, %s: found and updated by the bare line' % (way.name, top), 'from %s to %s.' % (OLD, VERSION) in o and g.whole() and g.others() == g.other, o)
        o = way.run(g, given='', undo=True)
        check('%s: ... and undone by the bare undo line' % way.name, 'is back, in place of' in o and g.version() == OLD and g.others() == g.other and
              {k: v for k, v in prints(g.root).items() if not k.startswith(NAME + '-backups')} == was, o)
    finally:
        shutil.rmtree(top)


try:
    only = option('--only', '')
    if only != 'win':
        way = Mac()
        print('== mac, with', subprocess.run([way.shell, '--version'], capture_output=True, text=True).stdout.split('\n')[0])
        common(way)
        only_mac(way)
        if '--usual-place' in sys.argv:
            usual(way)
    if only != 'mac':
        way = Win()
        if way.shell:
            print('== win, with PowerShell', subprocess.run(way.shell.split() + ['-NoProfile', '-Command', '"$($PSVersionTable.PSVersion) on $($PSVersionTable.OS)"'], capture_output=True, text=True).stdout.strip())
            common(way)
            only_win(way)
            if '--usual-place' in sys.argv:
                usual(way)
        else:
            print('== win: LEFT OUT, there is no PowerShell here')
finally:
    httpd.shutdown()
    shutil.rmtree(T, ignore_errors=True)
print('%d checks, %d failed' % (len(res), res.count(False)))
sys.exit(0 if all(res) else 1)
