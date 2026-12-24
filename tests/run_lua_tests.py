import sys, lupa
# --lua51: run on Lua 5.1, the language version the game runs (lupa carries several). Without it, lupa's default.
args = [a for a in sys.argv[1:] if a != '--lua51']
if '--lua51' in sys.argv[1:]:
    try:
        from lupa import lua51 as lupa
    except ImportError:
        print('this lupa carries no Lua 5.1: install a current one (python3 -m pip install -U lupa)'); sys.exit(4)
L = lupa.LuaRuntime(unpack_returned_tuples=True)
addon, test = args[0], args[1]
L.execute('arg = {...}', addon)
L.execute('os.exit = function(c) error("__EXIT__" .. tostring(c) .. "__", 0) end')
try:
    L.execute(open(test, encoding='utf-8').read())
    print('no exit call'); sys.exit(2)
except lupa.LuaError as e:
    import re
    m = re.search(r'__EXIT__(.*?)__', str(e))
    if not m: print('LUA ERROR', e); sys.exit(3)
    sys.exit(0 if m.group(1) in ('0', 'true') else 1)
