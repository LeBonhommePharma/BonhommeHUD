#!/usr/bin/env python3
"""Each addon's version is written in one place: the "## Version:" line of its .toc.

Everything else reads it from there (the installers, the labels and the version list of tests/run.sh) or is checked
against it here. Why: on 13 Dec 2026 pull requests 14 (BonhommeHUD 1.9.2) and 15 (BonhommeGuide 0.15.0) were built
side by side and both edited README.md's installer table and its addons/ line. Git refuses edits on the same or
neighbouring lines, so the two collided and had to be merged by hand. A shared file that names no version cannot
collide that way, which is why the versions are not generated into README.md either: two releases regenerating
neighbouring rows would collide just the same.

usage: python3 tools/check_versions.py [--list | --get NAME | --selftest] [--root DIR]
  (no option)   check; exit 1 when anything below fails. tests/run.sh and tools/hooks/pre-commit run it
  --list        every addon and its version, one "Name version" per line
  --get NAME    the version of one addon (for scripts); exit 1 if it has none
  --selftest    run the check on a made-up repository with faults put in; exit 1 if it misses one

What the check fails on
  1. An addon folder addons/<Name>/ without <Name>.toc, or a .toc without exactly one "## Version:" line.
  2. A version number written into a shared file: README.md or tests/run.sh, which every addon's pull requests edit.
     README.md may say "since <Name> x.y.z" for when a feature came (that never changes); tests/run.sh may hold no
     x.y.z number at all, since it reads each version from the .toc when it runs. In docs/WOW_UI_COMMANDS.md and
     sync/README.md, which keep dated history in their text, no heading names a version (each pointed at a version
     that had already gone stale: BonhommeHUD 1.7.4 and BonhommeGuide 0.11.3 on 13 Dec 2026).
  3. A copy of the version that disagrees with the .toc: a VERSION constant (or a generated "version =") in the
     addon's own .lua files, the guide generator's ADDON_VERSION and the guide.web.json it writes, and the
     VERSION= line of each installer. These copies still have to follow the .toc by hand, inside the addon's own
     files; this check is what makes a forgotten one fail instead of shipping.
exit 0 = all agree, 1 = something disagrees, 2 = wrong call
"""
import os
import re
import shutil
import sys
import tempfile

SHARED = ('README.md', os.path.join('tests', 'run.sh'))            # no version anywhere in them ("since" excepted)
SHARED_HEADINGS = (os.path.join('docs', 'WOW_UI_COMMANDS.md'), os.path.join('sync', 'README.md'))   # none in a heading
TOC_VERSION = re.compile(r'^## Version:[ \t]*(\S+)[ \t]*$', re.M)
# a VERSION constant (local VERSION = "x", NS.VERSION = "x", local VERSION, SCHEMA = "x", 1) or a generated version = "x"
LUA_COPY = re.compile(r'''(?:\bVERSION\b[\w ,]*|^[ \t]*version[ \t]*)=[ \t]*["'](\d+(?:\.\d+)+)["']''', re.M)
OTHER_COPIES = (   # (addon, file, pattern): copies outside the addon folder
    ('BonhommeGuide', os.path.join('guide', 'gen_data.py'), re.compile(r'''^ADDON_VERSION[ \t]*=[ \t]*["']([^"']+)["']''', re.M)),
    ('BonhommeGuide', os.path.join('guide', 'guide.web.json'), re.compile(r'^\{"version":"([^"]+)"')),
)
INSTALLER_VERSION = re.compile(r'^VERSION="([^"]*)"', re.M)
ANY_XYZ = re.compile(r'(?<![\w.])\d+\.\d+\.\d+(?![\w.])')


def read(path):
    with open(path, encoding='utf-8', newline='') as f:
        return f.read().replace('\r\n', '\n')


def addons(root):
    base = os.path.join(root, 'addons')
    return sorted(d for d in os.listdir(base) if os.path.isdir(os.path.join(base, d)) and not d.startswith('.'))


def toc_versions(root):
    """{addon: version} for every addon with one clean version line, and the problems found on the way."""
    found, problems = {}, []
    for a in addons(root):
        toc = os.path.join(root, 'addons', a, a + '.toc')
        if not os.path.isfile(toc):
            problems.append('addons/%s has no %s.toc' % (a, a))
            continue
        hits = TOC_VERSION.findall(read(toc))
        if len(hits) != 1:
            problems.append('addons/%s/%s.toc has %d "## Version:" lines, not 1' % (a, a, len(hits)))
            continue
        found[a] = hits[0]
    return found, problems


def line_of(text, pos):
    return text.count('\n', 0, pos) + 1


def check(root):
    versions, problems = toc_versions(root)
    names = addons(root)
    # 2. no version written into a shared file
    named = re.compile(r'(?<!since )(?<![\w-])(%s)[\s|:(*`]+v?(\d+(?:\.\d+)+)(?![\w.])'
                       % '|'.join(re.escape(n) for n in sorted(names, key=len, reverse=True)))
    for rel in SHARED_HEADINGS:
        path = os.path.join(root, rel)
        if not os.path.isfile(path):
            continue
        text = read(path)
        for m in named.finditer(text):
            start = text.rfind('\n', 0, m.start()) + 1
            if text.startswith('#', start):
                problems.append('%s line %d: a heading names a version ("%s %s"); the version is the .toc\'s alone'
                                % (rel, line_of(text, m.start()), m.group(1), m.group(2)))
    for rel in SHARED:
        path = os.path.join(root, rel)
        if not os.path.isfile(path):
            continue
        text = read(path)
        for m in named.finditer(text):
            problems.append('%s line %d names a version ("%s %s"): a version is written only in its .toc '
                            '(README.md may say "since %s x.y.z" for the release a feature came with)'
                            % (rel, line_of(text, m.start()), m.group(1), m.group(2), m.group(1)))
        if rel.endswith('run.sh'):
            for m in ANY_XYZ.finditer(text):
                problems.append('%s line %d holds the number %s: run.sh reads versions from the .toc '
                                '(v NAME), so no version is written in it' % (rel, line_of(text, m.start()), m.group(0)))
    # 3. copies agree with the .toc
    for a, want in versions.items():
        folder = os.path.join(root, 'addons', a)
        for dirpath, dirnames, files in os.walk(folder):
            dirnames[:] = sorted(d for d in dirnames if d != 'tests')
            for fn in sorted(files):
                if not fn.endswith('.lua'):
                    continue
                path = os.path.join(dirpath, fn)
                text = read(path)
                for m in LUA_COPY.finditer(text):
                    if m.group(1) != want:
                        problems.append('%s line %d says %s, its .toc says %s'
                                        % (os.path.relpath(path, root), line_of(text, m.start()), m.group(1), want))
        inst = os.path.join(root, 'installers', 'install_%s.sh' % a.lower())
        if os.path.isfile(inst):
            text = read(inst)
            hits = INSTALLER_VERSION.findall(text)
            if hits and hits[0] != want:
                problems.append('installers/install_%s.sh installs %s, the .toc says %s (rebuild it: '
                                'installers/src/build_hud_installers.py)' % (a.lower(), hits[0], want))
    for a, rel, pat in OTHER_COPIES:
        path = os.path.join(root, rel)
        if a not in versions or not os.path.isfile(path):
            continue
        text = read(path)
        m = pat.search(text)
        if m and m.group(1) != versions[a]:
            problems.append('%s line %d says %s, the %s .toc says %s'
                            % (rel, line_of(text, m.start()), m.group(1), a, versions[a]))
    return versions, problems


def selftest():
    """The check on a made-up repository: clean first, then one fault at a time, each of which must be caught."""
    results = []

    def build(t):
        os.makedirs(os.path.join(t, 'addons', 'Alpha'))
        os.makedirs(os.path.join(t, 'addons', 'BetaHUD', 'tests'))
        os.makedirs(os.path.join(t, 'tests'))
        os.makedirs(os.path.join(t, 'installers'))
        os.makedirs(os.path.join(t, 'guide'))
        os.makedirs(os.path.join(t, 'docs'))
        files = {
            'addons/Alpha/Alpha.toc': '## Interface: 16001\r\n## Version: 1.2.3\r\n\r\nAlpha.lua\r\n',
            'addons/Alpha/Alpha.lua': 'local VERSION = "1.2.3"\nlocal MIN_VERSION = "1.0.0"\n',
            'addons/BetaHUD/BetaHUD.toc': '## Version: 0.4.0\n',
            'addons/BetaHUD/Data.lua': 'ns.DATA = {\n\tversion = "0.4.0", guideVersion = "11",\n}\n',
            'addons/BetaHUD/tests/test_beta.lua': 'ok(said("version 0.3.9"))\n',
            'installers/install_alpha.sh': '#!/bin/bash\nVERSION="1.2.3"\n',
            'guide/gen_data.py': "ADDON_VERSION = '9.9.9'\n",   # names BonhommeGuide, absent here: not checked
            'README.md': '| install_alpha.sh | Alpha, the version in its .toc |\n- **Plan (since Alpha 1.0.0):** text\n'
                         'an Alpha installer older than 1.0.0 stops the round; UI scale 0.6\n',
            'tests/run.sh': 'run "Alpha $(v Alpha), mock game" python3 t.py\n',
            'docs/WOW_UI_COMMANDS.md': '### `/alpha`: Alpha\n\nAlpha 1.0.0 was installed on 23 November.\n',
        }
        for rel, body in files.items():
            with open(os.path.join(t, rel), 'w', encoding='utf-8', newline='') as f:
                f.write(body)

    faults = [
        ('clean', None, 0),
        ('a version in a README table row', ('README.md', '| install_alpha.sh | Alpha 1.2.4 |\n'), 1),
        ('a version in its own README table cell', ('README.md', '| Alpha | 1.2.3 |\n'), 1),
        ('a version in a README list of addons', ('README.md', '| addons/ | Alpha 1.2.3, BetaHUD 0.4.0 |\n'), 2),
        ('a version in a run.sh label', ('tests/run.sh', 'run "Alpha 1.2.3, mock game" python3 t.py\n'), 2),
        ('a bare x.y.z in run.sh', ('tests/run.sh', 'run "mock game 1.2.3" python3 t.py\n'), 1),
        ('a version in a doc heading', ('docs/WOW_UI_COMMANDS.md', '### `/beta`: BetaHUD 0.4.0\n'), 1),
        ('a .lua VERSION left behind', ('addons/Alpha/Alpha.lua', 'local VERSION = "1.2.2"\n'), 1),
        ('a generated version left behind', ('addons/BetaHUD/Data.lua', '\tversion = "0.3.9",\n'), 1),
        ('an installer not rebuilt', ('installers/install_alpha.sh', 'VERSION="1.2.2"\n'), 1),
        ('a .toc with two version lines', ('addons/BetaHUD/BetaHUD.toc', '## Version: 0.4.0\n## Version: 0.4.1\n'), 1),
        ('a .toc with no version line', ('addons/BetaHUD/BetaHUD.toc', '## Interface: 16001\n'), 1),
    ]
    for label, fault, want in faults:
        t = tempfile.mkdtemp(prefix='check-versions-')
        try:
            build(t)
            if fault:
                rel, body = fault
                mode = 'w' if rel.endswith('.toc') or rel.endswith('install_alpha.sh') else 'a'
                with open(os.path.join(t, rel), mode, encoding='utf-8') as f:
                    f.write(body)
            versions, problems = check(t)
            ok = len(problems) == want
            if label == 'clean':
                ok = ok and versions == {'Alpha': '1.2.3', 'BetaHUD': '0.4.0'}
            results.append((ok, label, problems))
        finally:
            shutil.rmtree(t, ignore_errors=True)
    bad = 0
    for ok, label, problems in results:
        print('%s  %s%s' % ('PASS' if ok else 'FAIL', label, '' if ok else ': ' + ' | '.join(problems)))
        bad += not ok
    print('%d of %d self-test cases passed' % (len(results) - bad, len(results)))
    return 1 if bad else 0


def main(argv):
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    if '--root' in argv:
        i = argv.index('--root')
        if i + 1 >= len(argv):
            print(__doc__); return 2
        root = argv[i + 1]
        del argv[i:i + 2]
    if argv == ['--selftest']:
        return selftest()
    if argv == ['--list']:
        versions, problems = toc_versions(root)
        for a in addons(root):
            print('%s %s' % (a, versions.get(a, '(no version line)')))
        return 1 if problems else 0
    if len(argv) == 2 and argv[0] == '--get':
        versions, _ = toc_versions(root)
        if argv[1] not in versions:
            print('no version for %s (addons/%s/%s.toc)' % (argv[1], argv[1], argv[1]), file=sys.stderr)
            return 1
        print(versions[argv[1]])
        return 0
    if argv:
        print(__doc__); return 2
    versions, problems = check(root)
    for p in problems:
        print('VERSION: ' + p)
    if problems:
        print('%d problem(s). Each addon\'s version is the "## Version:" line of its .toc and nothing else.' % len(problems))
        return 1
    print('versions agree: %s' % ', '.join('%s %s' % kv for kv in sorted(versions.items())))
    print('no version written in %s, nor in a heading of %s' % (' or '.join(SHARED), ' or '.join(SHARED_HEADINGS)))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
