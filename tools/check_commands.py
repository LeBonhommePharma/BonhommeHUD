#!/usr/bin/env python3
"""Every slash command an addon answers to is on the one command page, docs/WOW_UI_COMMANDS.md.

Why: on 14 Dec 2026 that page still opened with the N64HUD install of 23 Nov, and its /bhud table lacked colors,
plates, lowhp, trim, bless, fps, quiet, cast and plan; /bguide lacked arrow, quests and transmute. A page that falls
behind the code is a page nobody trusts, and one page for everything is what makes the commands easy to use.

What is read: in every addons/*/*.lua, each handler SlashCmdList["X"] = function(msg) ... end with its
SLASH_X1 = "/word" line, and inside it every first word the handler compares: cmd == "word" and msg == "word ...".
What is checked: the page holds a code span that starts with that command and word, like `/bhud plan`. Second words
(`/bhud plan report`) are not checked: the page lists them, and each addon's own help prints them.

usage: python3 tools/check_commands.py [--list | --selftest] [--root DIR]
exit 0 = every command is on the page, 1 = one is missing (each is named), 2 = wrong call
"""
import glob
import os
import re
import sys
import tempfile

PAGE = os.path.join('docs', 'WOW_UI_COMMANDS.md')
SLASH = re.compile(r'^([ \t]*)SLASH_(\w+?)1[ \t]*=[ \t]*"(/\w+)"', re.M)
WORD = re.compile(r'\b(?:cmd|msg)[ \t]*==[ \t]*"([^" ]+)')


def handlers(root):
    """{"/bhud": {"plan", "state", ...}} for every slash command the addons register."""
    found = {}
    for path in sorted(glob.glob(os.path.join(root, 'addons', '*', '*.lua'))):
        text = open(path, encoding='utf-8').read()
        for m in SLASH.finditer(text):
            indent, key, slash = m.group(1), m.group(2), m.group(3)
            start = re.search(r'^%sSlashCmdList\["%s"\][ \t]*=[ \t]*function' % (re.escape(indent), re.escape(key)), text[m.end():], re.M)
            if not start:
                continue
            body = text[m.end() + start.end():]
            close = re.search(r'^%send[ \t]*$' % re.escape(indent), body, re.M)      # the handler's own "end": same indentation
            body = body[:close.start()] if close else body
            found.setdefault(slash, set()).update(WORD.findall(body))
    return found


def missing(root):
    page = open(os.path.join(root, PAGE), encoding='utf-8').read()
    out = []
    for slash, words in sorted(handlers(root).items()):
        if not re.search(r'`%s(?![\w])' % re.escape(slash), page):
            out.append(slash)
        for w in sorted(words):
            if not re.search(r'`%s %s(?![\w])' % (re.escape(slash), re.escape(w)), page):
                out.append('%s %s' % (slash, w))
    return out


def selftest():
    with tempfile.TemporaryDirectory() as root:
        os.makedirs(os.path.join(root, 'addons', 'Thing'))
        os.makedirs(os.path.join(root, 'docs'))
        lua = ('SLASH_THING1 = "/thing"\nSlashCmdList["THING"] = function(msg)\n\tlocal cmd = msg\n'
               '\tif cmd == "on" then go()\n\telseif msg == "bars undo" or cmd == "bar" then stop() end\nend\n'
               'local function later() if cmd == "never" then end end\n')
        open(os.path.join(root, 'addons', 'Thing', 'Thing.lua'), 'w', encoding='utf-8').write(lua)
        cases = (
            ('every word on the page', '`/thing` `/thing on` `/thing bars` · `bars undo` `/thing bar`', []),
            ('a word missing', '`/thing` `/thing on` `/thing bars`', ['/thing bar']),          # "bars" does not stand for "bar"
            ('the command itself missing', 'thing on, thing bars', ['/thing', '/thing bar', '/thing bars', '/thing on']),
            ('a word outside the handler is not asked for', '`/thing` `/thing on` `/thing bars` `/thing bar`', []),
        )
        bad = 0
        for name, page, want in cases:
            open(os.path.join(root, PAGE), 'w', encoding='utf-8').write(page)
            got = missing(root)
            ok = got == want
            bad += not ok
            print('%s  %s%s' % ('ok  ' if ok else 'FAIL', name, '' if ok else ' (got %r, want %r)' % (got, want)))
        print('%d cases, %d failed' % (len(cases), bad))
        return 1 if bad else 0


def main(argv):
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    if '--root' in argv:
        i = argv.index('--root')
        if i + 1 >= len(argv):
            return 2
        root = argv[i + 1]
        argv = argv[:i] + argv[i + 2:]
    if argv == ['--selftest']:
        return selftest()
    if argv == ['--list']:
        for slash, words in sorted(handlers(root).items()):
            print(slash, ' '.join(sorted(words)))
        return 0
    if argv:
        print(__doc__)
        return 2
    gone = missing(root)
    for g in gone:
        print('not on %s: %s' % (PAGE, g))
    total = sum(len(w) + 1 for w in handlers(root).values())
    print('%d commands in the code, %d missing from the page' % (total, len(gone)))
    return 1 if gone else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
