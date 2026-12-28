"""Le pacotes/<id>/pacote.ini + arquivos/ e escreve catalogo.ini. Uso: gerar.py [commit]. Para no primeiro erro."""
import sys,hashlib,pathlib,re,urllib.parse,subprocess,shutil,zipfile
R=pathlib.Path(__file__).resolve().parent.parent; commit=sys.argv[1] if len(sys.argv)>1 else 'main'
TIPOS={'jogo','script','aurora','app','homebrew','emulador','disco','config'}
PROIBIDO={'launch.ini','aurora.xex','updflash.bin','nandflash.bin','xell.bin','content.db','settings.db'}
def erro(m): sys.exit('ERRO: '+m)
out=['[catalogo]','formato=1','commit='+commit,'']
dirs=sorted((d for d in (R/'pacotes').iterdir() if d.is_dir()),key=lambda d:(d.name!='central',d.name))
for d in dirs:
    i=d.name
    if not re.fullmatch(r'[a-z0-9][a-z0-9\-]{0,39}',i) or i=='catalogo': erro(f'pasta "{i}": use so letras minusculas, numeros e -')
    f=d/'pacote.ini'
    if not f.exists(): erro(f'{i}: falta o pacote.ini')
    m={}
    for l in f.read_text('utf-8-sig').splitlines():
        if '=' in l and l.strip()[:1] not in '#;[': k,v=l.split('=',1); m[k.strip()]=v.strip()
    t=m.get('tipo')
    if t not in TIPOS: erro(f'{i}: tipo "{t}" nao existe. Use: {", ".join(sorted(TIPOS))}')
    if not m.get('nome'): erro(f'{i}: falta nome')
    if t=='jogo' and not re.fullmatch('[0-9A-Fa-f]{8}',m.get('titulo','')): erro(f'{i}: falta titulo (TitleID do jogo, 8 letras/numeros)')
    if t in('script','app','homebrew','emulador') and not m.get('pasta'): erro(f'{i}: falta pasta')
    pasta=m.get('pasta','').replace('/','\\')
    if re.search(r'[:*?"<>|]|\.\.|^\\',pasta): erro(f'{i}: pasta invalida')
    arqs=[]; h=hashlib.md5()
    a=d/'arquivos'
    for x in sorted(a.rglob('*')) if a.exists() else []:
        if not x.is_file() or x.name in('.gitkeep','.DS_Store','Thumbs.db'): continue
        r=x.relative_to(a).as_posix(); b=x.read_bytes()
        if x.name.lower() in PROIBIDO: erro(f'{i}: {x.name} nao e permitido, porque pode impedir o Xbox de ligar')
        if any(len(p)>42 or re.search(r'[:*?"<>|\\]',p) or not p.isascii() for p in r.split('/')): erro(f'{i}: nome de arquivo invalido para o Xbox (ate 42 letras, sem acento): {r}')
        if len(b)>100*1024*1024: erro(f'{i}: {r} passa de 100 MB, o limite do GitHub. Divida em partes')
        if x.suffix.lower()=='.lua' and shutil.which('luac5.2') and subprocess.run(['luac5.2','-p',str(x)]).returncode: erro(f'{i}: {r} tem erro de Lua')
        if x.suffix.lower()=='.zip' and m.get('extrair')=='sim':
            for z in zipfile.ZipFile(x).infolist():
                if z.file_size>350*1024*1024: erro(f'{i}: {r}: {z.filename} passa de 350 MB, e o Aurora extrai vazio')
                if any(len(p)>42 for p in z.filename.split('/')): erro(f'{i}: {r}: nome muito longo dentro do zip: {z.filename}')
        k=hashlib.md5(b).hexdigest(); arqs.append((k,len(b),urllib.parse.quote(x.relative_to(R).as_posix()),r.replace('/','\\')))
    conf=[('sistema' if k.startswith('sistema.') else 'usuario',k.split('.',1)[1],v) for k,v in m.items() if k.startswith(('sistema.','usuario.'))]
    if m.get('extrair')=='sim' and any(not q[3].lower().endswith(('.zip','.7z')) for q in arqs): erro(f'{i}: com extrair=sim, em arquivos/ so pode ter .zip ou .7z')
    if not arqs and not conf: erro(f'{i}: pacote vazio')
    # a chave muda sozinha quando qualquer arquivo ou regra muda; nao precisa mexer na versao
    regras=[(k,m.get(k,'')) for k in('tipo','titulo','exige','extrair')]+[('pasta',pasta)]
    chave=hashlib.md5(repr((regras,[(q[0],q[3]) for q in arqs],conf)).encode()).hexdigest()[:12]
    out+=[f'[{i}]','chave='+chave,'versao='+(m.get('versao') or chave[:6])]
    if pasta: out.append('pasta='+pasta)
    out+=[f'{k}={m[k]}' for k in('nome','tipo','titulo','exige','auto','extrair','descricao','novidades') if m.get(k)]
    out+=[f'a{n}='+'|'.join(map(str,q)) for n,q in enumerate(arqs,1)]+[f'c{n}='+'|'.join(q) for n,q in enumerate(conf,1)]+['']
    print(f'{i}: {len(arqs)} arquivo(s), {len(conf)} configuracao(oes)')
(R/'catalogo.ini').write_text('\n'.join(out),'utf-8',newline='\n')
