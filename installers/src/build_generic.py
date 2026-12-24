"""usage: python3 build_generic.py ADDON VERSION SLUG SRC_DIR "NEXT line" OUT  (files: every file under SRC_DIR)"""
import hashlib, pathlib, sys
addon, ver, slug, src, nxt, out = sys.argv[1:7]
root = pathlib.Path(src)
files = sorted(str(p.relative_to(root)) for p in root.rglob('*') if p.is_file() and not p.name.startswith('.'))
pay = []; shas = []
for i, rel in enumerate(files):
    data = (root / rel).read_bytes()
    assert b'\r' not in data or True
    text = data.decode('utf-8')
    if not text.endswith('\n'): text += '\n'
    delim = 'BH_PAYLOAD_END_%d' % i
    assert delim not in text
    pay.append("payload_%d() {\ncat <<'%s'\n%s%s\n}\n" % (i, delim, text, delim))
    shas.append('    "%s") echo %s ;;' % (rel, hashlib.sha256(text.encode('utf-8')).hexdigest()))
fors = ['payload_for() {', '  case "$1" in'] + ['    "%s") payload_%d ;;' % (rel, i) for i, rel in enumerate(files)] + ['    *) return 1 ;;', '  esac', '}']
s = pathlib.Path('installer_generic.sh').read_text()
s = s.replace('@@PAYLOADS@@', '\n'.join(pay) + '\n' + '\n'.join(fors)).replace('@@SHAS@@', '\n'.join(shas)).replace('@@FILES@@', ' '.join(files))
s = s.replace('@@ADDON@@', addon).replace('@@VERSION@@', ver).replace('@@SLUG@@', slug).replace('@@NEXT@@', nxt)
assert '@@' not in s, [l for l in s.split('\n') if '@@' in l][:3]
pathlib.Path(out).write_text(s); print(out, len(s), 'bytes,', len(files), 'files:', ' '.join(files))
