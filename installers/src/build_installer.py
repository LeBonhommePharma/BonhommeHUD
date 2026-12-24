import hashlib, pathlib
V='0.4'
files=[('toc','v2/N64HUD.toc','N64HUD.toc'),('lua','v2/N64HUD.lua','N64HUD.lua'),('readme','v2/README.md','README.md'),
       ('tests','v2/test_n64hud.lua','tests/test_n64hud.lua'),('binds_pve','payload/binds_pve.txt','binds_pve'),('binds_pvp','payload/binds_pvp.txt','binds_pvp')]
pay=[]; shas=[]
for name,path,key in files:
    data=pathlib.Path(path).read_bytes()
    if not data.endswith(b'\n'): data+=b'\n'
    delim='N64HUD_PAYLOAD_END_%s'%name
    assert delim.encode() not in data
    pay.append("payload_%s() {\ncat <<'%s'\n%s%s\n}\n"%(name,delim,data.decode('utf-8'),delim))
    shas.append('    "%s") echo %s ;;'%(key,hashlib.sha256(data).hexdigest()))
s=pathlib.Path('installer_main.sh').read_text().replace('@@VERSION@@',V).replace('@@PAYLOADS@@','\n'.join(pay)).replace('@@SHAS@@','\n'.join(shas))
pathlib.Path('install_n64hud_v2.sh').write_text(s)
print('written', len(s), 'bytes')
