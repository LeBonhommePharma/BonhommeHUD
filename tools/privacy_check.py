#!/usr/bin/env python3
"""Stop an account name, a realm name, an e-mail address or a Battle.net tag from reaching a commit.

Two kinds of check:
  1. Patterns that need no secret list: a path under WTF/Account/<folder>, an e-mail address, a Battle.net tag (a name, "#", then four to six digits),
     a character key with a realm part ("Name - Realm" or "Name-Realm" as a quoted table key), and files that are
     saved-settings copies by their content (a top-level "ElvDB = {" and the like outside tests/fixtures).
  2. Your own deny list: one term per line in a file that is NOT in the repository. Its place is given by --deny,
     by the environment variable BONHOMME_PRIVACY_DENY_FILE, or it is .git/info/privacy-deny (never committed).
     In CI the terms come from a repository secret through the variable BONHOMME_PRIVACY_DENY (newline separated).
     Realm names are a short public list, so a hashed list in the repository would hide nothing; the list stays local.

Only kinds and file names are printed, never the matched text.

usage: privacy_check.py [--deny FILE] [--staged] [PATH ...]
  --staged   check the files `git diff --cached --name-only` lists (what a commit would take); used by the hook
  PATH       files or folders to check (default: the current folder)
exit 0 = clean, 1 = something found, 2 = wrong call
"""
import os
import re
import subprocess
import sys

EMAIL = re.compile(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}')
BTAG = re.compile(r'(?<![A-Za-z0-9#])[A-Za-z][A-Za-z0-9]{2,11}#[0-9]{4,6}(?![0-9A-Za-z])')
ACCOUNT = re.compile(r'WTF[/\\]Account[/\\]([^/\\<>*$\s"\'`)\]]+)')
REALM_KEY = re.compile(r'\["[^"\]]{2,40} - (?!Realm-\d+")[^"\]]{2,40}"\]\s*=')
SAVED = re.compile(r'^(ElvDB|ElvPrivateDB|ElvCharacterDB|BonhommeSyncDB|BonhommeHUDDB|BonhommeHUDState|BonhommeHUDPrices|BonhommeGuideDB) = \{', re.M)
OK_EMAIL = ('noreply@anthropic.com', '@example.com', '@example.org', '@users.noreply.github.com')
OK_ACCOUNT = ('ACCOUNT', 'ACCOUNTNAME', 'account', 'acct', '%s', '{account}', 'NAME', '...',
              'TEST', 'TESTACCT', 'ACCSECRET1', 'ACCSECRET2')   # self-test placeholders: the installers', bonhomme_ui.sh's, update_everything.sh's
SKIP_DIRS = ('.git', '__pycache__', 'node_modules', 'dist')
FIXTURES = os.path.join('tests', 'fixtures')


def deny_terms(path):
    terms = set(t.strip() for t in os.environ.get('BONHOMME_PRIVACY_DENY', '').splitlines() if t.strip())
    for p in (path, os.environ.get('BONHOMME_PRIVACY_DENY_FILE'), os.path.join('.git', 'info', 'privacy-deny')):
        if p and os.path.isfile(p):
            with open(p, encoding='utf-8') as fh:
                terms.update(t.strip() for t in fh if t.strip() and not t.startswith('#'))
    return terms


def check_file(path, terms):
    try:
        raw = open(path, 'rb').read()
    except OSError:
        return []
    if b'\x00' in raw[:4096]:
        return []
    text = raw.decode('utf-8', 'replace')
    found = []
    for t in terms:
        if re.search(r'(?<![A-Za-z])' + re.escape(t) + r'(?![A-Za-z])', text):
            found.append('a term of the deny list')
    if any(not any(ok in m.group(0) for ok in OK_EMAIL) for m in EMAIL.finditer(text)):
        found.append('an e-mail address')
    if BTAG.search(text):
        found.append('a Battle.net tag')
    if any(m.group(1) not in OK_ACCOUNT and not m.group(1).startswith('<') for m in ACCOUNT.finditer(text)):
        found.append('an account folder name')
    if REALM_KEY.search(text):
        found.append('a character key with a realm part')
    if SAVED.search(text) and FIXTURES not in os.path.normpath(path):
        found.append('a saved-settings file outside tests/fixtures')
    return sorted(set(found))


def walk(paths):
    for p in paths:
        if os.path.isfile(p):
            yield p
        else:
            for d, dirs, names in os.walk(p):
                dirs[:] = sorted(x for x in dirs if x not in SKIP_DIRS)
                for fn in sorted(names):
                    yield os.path.join(d, fn)


def main(argv):
    deny, staged, paths = None, False, []
    args = argv[1:]
    while args:
        a = args.pop(0)
        if a == '--deny' and args:
            deny = args.pop(0)
        elif a == '--staged':
            staged = True
        elif a.startswith('--'):
            print(__doc__.strip())
            return 2
        else:
            paths.append(a)
    if staged:
        r = subprocess.run(['git', 'diff', '--cached', '--name-only', '--diff-filter=ACMR', '-z'], capture_output=True)
        if r.returncode != 0:
            print('privacy check: could not ask git for the staged files; nothing was checked.')
            return 2
        paths = [p for p in r.stdout.decode('utf-8', 'replace').split('\0') if p and os.path.isfile(p)]
    elif not paths:
        paths = ['.']
    terms = deny_terms(deny)
    bad = 0
    for f in walk(paths):
        if os.path.abspath(f) == os.path.abspath(__file__):
            continue
        for kind in check_file(f, terms):
            print('privacy check: %s holds %s' % (f, kind))
            bad += 1
    print('privacy check: %d file(s) looked at, %d problem(s); deny list: %d term(s)' % (len(list(walk(paths))), bad, len(terms)))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
