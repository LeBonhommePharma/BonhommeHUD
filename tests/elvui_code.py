"""ElvUI's own code for the tests, read from a clone at run time; none of it is in this repository.

The clone: ELVUI_SRC, or ../elvui beside this repository. Without one the tests that need it say so and pass."""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = next((p for p in (os.environ.get('ELVUI_SRC'), os.path.join(HERE, '..', '..', 'elvui'))
            if p and os.path.isfile(os.path.join(p, 'ElvUI', 'Game', 'Shared', 'Defaults', 'Profile.lua'))), None)

# what a fresh ElvUI on Forever has for its party frames (commit 2b37900, 24 Dec 2026): the way the group grows, and of the row of buffs and the
# row of debuffs whether it is on, the side ElvUI hangs it by and the size of its icons. test_bonhommehud_elvui_code.py reads all of it in ElvUI's code
FRESH = {'way': 'UP_RIGHT', 'buffs': (False, 'RIGHT', 0), 'debuffs': (True, 'LEFT', 52)}


def read(path):
    return open(os.path.join(SRC, path), encoding='utf-8-sig').read()


def cut(path, start, end='\nend'):
    """one piece of a file, from the only place where `start` stands to the first `end` after it"""
    text = read(path)
    if text.count(start) != 1:
        raise SystemExit('ElvUI has moved on: %r stands %d times in %s' % (start, text.count(start), path))
    i = text.index(start)
    return text[i:text.index(end, i) + len(end)] + '\n'


def lua(text, *args):
    """Lua that runs this text as a file of its own"""
    return 'assert(loadstring([=====[\n%s]=====]))(%s)\n' % (text, ', '.join(args))
