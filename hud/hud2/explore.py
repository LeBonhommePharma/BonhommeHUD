"""Look inside a saved ElvUI settings file: its profiles, who uses which, and chosen parts of one profile.

usage: explore.py <ElvUI.lua> [--profile NAME] [--show a/b/c ...] [--dump out.json]

The file is parsed as data and never run. Nothing is written unless --dump is given. A dump holds the file's
character and realm keys: keep it out of any folder that is shared or committed.

`svlib` is looked for beside this script, in ./tools, in $BONHOMME_TOOLS, then in the repository checkout.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
for cand in (HERE, os.path.join(HERE, 'tools'), os.environ.get('BONHOMME_TOOLS') or '', __import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '..', 'tools')):
    if cand and os.path.isfile(os.path.join(cand, 'svlib.py')):
        sys.path.insert(0, cand)
        break
import svlib  # noqa: E402


def plain(t):
    if isinstance(t, dict):
        return {str(int(k) if isinstance(k, float) and k.is_integer() else k): plain(v) for k, v in t.items()}
    if isinstance(t, float) and t.is_integer():
        return int(t)
    return t


def main(argv):
    if len(argv) < 2 or argv[1].startswith('-'):
        raise SystemExit(__doc__.strip())
    path, profile, shows, dump = argv[1], 'Bonhomme-HUD', [], None
    args = argv[2:]
    while args:
        a = args.pop(0)
        if a == '--profile' and args:
            profile = args.pop(0)
        elif a == '--dump' and args:
            dump = args.pop(0)
        elif a == '--show':
            while args and not args[0].startswith('--'):
                shows.append(args.pop(0))
        else:
            raise SystemExit('explore: unknown argument %r' % a)
    try:
        data = svlib.load(path)
    except (OSError, ValueError, UnicodeDecodeError) as e:
        raise SystemExit('explore: %s is not readable saved-variables data: %s' % (os.path.basename(path), e))
    E = plain(data.get('ElvDB') or {})
    profiles = E.get('profiles') or {}
    print('tables in the file:', sorted(data))
    print('profiles:', sorted(profiles))
    used = {}
    for who, name in (E.get('profileKeys') or {}).items():
        used[name] = used.get(name, 0) + 1
    print('characters per profile:', ', '.join('%s: %d' % kv for kv in sorted(used.items())))   # counts only: the keys hold realm names
    P = profiles.get(profile)
    if P is None:
        raise SystemExit('explore: no profile named %r' % profile)
    print('top keys of %s:' % profile, sorted(P))
    for spec in shows:
        node = P
        for k in spec.split('/'):
            if not isinstance(node, dict) or k not in node:
                node = None
                break
            node = node[k]
        text = json.dumps(node, ensure_ascii=False, sort_keys=True)
        print('\n## %s (%d characters)\n%s' % (spec, len(text), text[:4200]))
    if dump:
        if os.path.exists(dump) and os.path.samefile(dump, path):
            raise SystemExit('explore: the dump would overwrite the settings file')
        tmp = dump + '.tmp'
        with open(tmp, 'w', encoding='utf-8') as fh:
            json.dump(E, fh, ensure_ascii=False, indent=0)
        os.replace(tmp, dump)
        print('dump written (it holds character and realm keys; do not share or commit it):', dump)


if __name__ == '__main__':
    main(sys.argv)
