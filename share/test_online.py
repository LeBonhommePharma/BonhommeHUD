"""The lines on the page as it is online, typed as the page shows them, on a made-up game where the game's own installer puts it.

usage: python3 share/test_online.py --no-game-here [--from URL] [--pwsh COMMAND]

  --no-game-here  you say that this computer has no World of Warcraft: the lines look for the game by themselves, and would update a real one
  --from URL      another address than https://thebonhomme.com/bhud
  --pwsh COMMAND  the PowerShell to type into (on Windows; default powershell.exe)

A Mac types them into zsh, as Terminal does, with the Mac's own programs only. share/machines.yml runs this at GitHub, when asked for the lines
online. test_share.py is the long test, of these files before they go online. Exit 1 when a check fails."""
import hashlib
import html
import io
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import time
import zipfile

SHARE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(SHARE))
import build  # noqa: E402

WINDOWS = os.name == 'nt'
TOP = pathlib.Path(r'C:\Program Files (x86)' if WINDOWS else '/Applications') / 'World of Warcraft'
OLD, NEW = '0.0.9', build.version()
res = []


def option(name, default):
    return sys.argv[sys.argv.index(name) + 1] if name in sys.argv else default


URL = option('--from', build.HOME)
PWSH = option('--pwsh', 'powershell.exe').split()


def check(name, ok, seen=''):
    res.append(bool(ok))
    print('%s %s%s' % ('ok  ' if ok else 'FAIL', name, '' if ok else '\n--- seen ---\n%s\n------------' % seen), flush=True)


def fetch(name):
    return subprocess.run(['curl', '-fsSL', '%s/%s' % (URL, name)], capture_output=True, check=True).stdout


def typed(line):
    env = dict(os.environ)
    if not WINDOWS:
        env['PATH'] = '/usr/bin:/bin:/usr/sbin:/sbin'
    shell = PWSH + ['-NoProfile', '-NonInteractive', '-Command'] if WINDOWS else ['/bin/zsh' if os.path.exists('/bin/zsh') else '/bin/sh', '-c']
    r = subprocess.run(shell + [line], capture_output=True, text=True, errors='replace', env=env, timeout=180)
    return r.stdout + r.stderr


def prints(root):
    return {p.relative_to(root).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest() for p in root.rglob('*') if p.is_file()}


def zipped(data):
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        return {n: hashlib.sha256(z.read(n)).hexdigest() for n in z.namelist() if not n.endswith('/')}


def game(have=None):
    if TOP.exists():
        shutil.rmtree(TOP)      # the made-up one of the check before: main() saw that there was none at the start
    root = TOP / '_forever_'
    for f, text in (('WTF/Account/TEST/SavedVariables/BonhommeHUD.lua', 'BonhommeHUDDB = {}\n'), ('Wow.exe', 'not a program'), ('World of Warcraft.app/Contents/MacOS/x', '')) + (
            (('Interface/AddOns/ElvUI/ElvUI.toc', '## Version: 16.04\n'), ('Interface/AddOns/BonhommeHUD/BonhommeHUD.toc', '## Version: %s\n' % have),
             ('Interface/AddOns/BonhommeHUD/Gone.lua', '-- old\n')) if have else ()):
        (root / f).parent.mkdir(parents=True, exist_ok=True)
        (root / f).write_text(text)
    return root


def main():
    if '--no-game-here' not in sys.argv or TOP.exists():
        print(__doc__ if '--no-game-here' not in sys.argv else '%s is there: this is for a computer without the game' % TOP)
        return 2
    whole = {f: hashlib.sha256(d).hexdigest() for f, d in build.package(NEW, URL).items()}
    with tempfile.TemporaryDirectory() as t:
        subprocess.run([sys.executable, '-B', str(SHARE / 'build.py'), t, '--from', URL], check=True, stdout=subprocess.DEVNULL)
        for f in ['index.html', 'mac', 'win'] + sorted('art/' + p.name for p in (pathlib.Path(t) / 'art').iterdir()):
            check('%s/%s is the file this repository makes' % (URL, f), fetch('' if f == 'index.html' else f) == (pathlib.Path(t) / f).read_bytes())
    zips = [fetch('BonhommeHUD-%s.zip' % NEW), fetch('BonhommeHUD.zip')]
    check('the zip online is version %s of this repository, file for file, under both its names' % NEW, zips[0] == zips[1] and zipped(zips[0]) == {'BonhommeHUD/' + f: h for f, h in whole.items()})
    check('latest.txt online names that zip', fetch('latest.txt').decode().split('\n') == ['version=' + NEW, 'sha256=' + hashlib.sha256(zips[0]).hexdigest(), ''])
    lines = [html.unescape(c) for c in re.findall(r'<div class="line"><code>(.*?)</code>', fetch('').decode())]
    check('the page shows four lines', len(lines) == 4, lines)
    line, undo = (lines[1], lines[3]) if WINDOWS else (lines[0], lines[2])
    print('== typed: %s\n== typed: %s' % (line, undo), flush=True)
    print('== into', typed('"PowerShell $($PSVersionTable.PSVersion), scripts $(Get-ExecutionPolicy)"' if WINDOWS else 'echo "$0, and $(command -v bash) $(bash -c "echo \\$BASH_VERSION")"').strip(), flush=True)

    o = typed(line)
    check('no game on this computer: says so, and makes nothing', 'STOP: World of Warcraft: Forever was not found.' in o and not TOP.exists(), o)
    root = game()
    addon, before = root / 'Interface' / 'AddOns' / 'BonhommeHUD', prints(root)

    def others():
        return {k: v for k, v in prints(root).items() if '/BonhommeHUD/' not in k and not k.startswith('BonhommeHUD-backups/')}
    o = typed(line)
    check('first time: installed, whole, and nothing else in the game changed', 'DONE: BonhommeHUD %s is installed.' % NEW in o and prints(addon) == whole and others() == before, o)
    after = prints(root)
    o = typed(line)
    check('the same line again: says it is the newest and writes nothing', 'is already in place, the newest there is.' in o and prints(root) == after, o)
    o = typed(undo)
    check('undo of a first install: it is out', 'is out, as before the first install.' in o and not addon.exists(), o)

    root = game(have=OLD)
    old, rest = prints(addon), others()
    o = typed(line)
    check('an older one: updated, whole, and nothing else in the game changed', 'went from %s to %s.' % (OLD, NEW) in o and prints(addon) == whole and others() == rest, o)
    o = typed(undo)
    check('undo: the older one is back, file for file', 'BonhommeHUD %s is back, in place of %s.' % (OLD, NEW) in o and prints(addon) == old, o)
    place = root / ('Wow.exe' if WINDOWS else 'World of Warcraft.app/Contents/MacOS/World of Warcraft')
    if WINDOWS:
        shutil.copy(shutil.which('ping'), place)
    play = subprocess.Popen([str(place), '-n', '90', '127.0.0.1'], stdout=subprocess.DEVNULL) if WINDOWS else subprocess.Popen([str(place), '90'], executable=shutil.which('sleep'))
    time.sleep(1)
    try:
        before = prints(root)
        o = typed(line)
        check('the game is open: stops and changes nothing', 'STOP: World of Warcraft is open.' in o and prints(root) == before, o)
    finally:
        play.kill()
        play.wait()
    shutil.rmtree(TOP)
    print('%d checks, %d failed' % (len(res), res.count(False)))
    return 0 if all(res) else 1


if __name__ == '__main__':
    sys.exit(main())
