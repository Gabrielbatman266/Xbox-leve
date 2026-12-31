"""Simula o Aurora (disco, banco, internet) e roda a Central de verdade. Precisa: pip install lupa"""
import lupa.lua52 as L,hashlib,pathlib,shutil,subprocess,sys,tempfile,zipfile,urllib.parse
SRC=pathlib.Path(__file__).resolve().parent.parent; W=pathlib.Path(tempfile.mkdtemp())/'r'; shutil.copytree(SRC,W,ignore=shutil.ignore_patterns('.git','aurora-leve')); SNAP={}
def gerar(c='main',ok=True):
    r=subprocess.run([sys.executable,W/'ferramentas/gerar.py',c],capture_output=True,text=True)
    assert (r.returncode==0)==ok,r.stderr+r.stdout
    if ok: SNAP[c]={p.relative_to(W).as_posix():p.read_bytes() for p in W.rglob('*') if p.is_file()}; SNAP['main']=SNAP[c]
    return r.stderr
def pac(i,ini,**f):
    d=W/'pacotes'/i; shutil.rmtree(d,ignore_errors=True); d.mkdir(parents=True); (d/'pacote.ini').write_text(ini)
    for n,b in f.get('f',{}).items(): q=d/'arquivos'/n; q.parent.mkdir(parents=True,exist_ok=True); q.write_bytes(b)
B='Game:\\User\\Scripts\\Utility\\Central Leve\\'; G='Hdd1:\\Games\\Black Ops 2\\'; T=G+'obsidian\\gsc\\maps\\mp\\gametypes_zm\\_clientids.gsc'
class X:
    def __init__(s): s.fs={}; s.dirs={'hdd1:\\','game:\\'}; s.conf={'Skin':'padrao'}; s.net=True; s.bad=None; s.ro=None; s.apps=True; s.put(G+'default_mp.xex',b'x')
    def mk(s,p):
        q=''
        for a in p.lower().rstrip('\\').split('\\'): q+=a+'\\'; s.dirs.add(q)
    def put(s,p,b): s.mk(p.rsplit('\\',1)[0]); s.fs[p.lower()]=(p,b)
    def get(s,p): v=s.fs.get(p.lower()); return v and v[1]
    def run(s,*ans):
        """ans: respostas em ordem; texto escolhe item da lista ou botao pelo nome"""
        ans=list(ans); s.log=[]; s.rest=False; lua=L.LuaRuntime(encoding='latin-1',unpack_returned_tuples=True); g=lua.globals(); tb=lua.table_from
        ab=lambda p:p if ':' in p else B+p
        def ex(p): p=ab(p).lower(); return p in s.fs or (p if p.endswith('\\') else p+'\\') in s.dirs
        def cp(a,b,o,*x):
            a,b=ab(a),ab(b)
            if a.lower() not in s.fs or (s.ro and s.ro in b.lower() and not b.lower().startswith('game')) or b.rsplit('\\',1)[0].lower()+'\\' not in s.dirs: return False
            s.fs[b.lower()]=(b,s.fs[a.lower()][1]); return True
        def mv(a,b,o,*x): r=cp(a,b,o); r and s.fs.pop(ab(a).lower()); return r
        def rmd(p):
            p=ab(p).lower(); s.dirs={d for d in s.dirs if not d.startswith(p)}
            for k in [k for k in s.fs if k.startswith(p)]: del s.fs[k]
            return True
        def http(u,cb,p):
            assert u.startswith('https://raw.githubusercontent.com/Gabrielbatman266/Xbox-leve/'); c,f=u.split('/Xbox-leve/')[1].split('/',1); f=urllib.parse.unquote(f)
            if not s.net or f not in SNAP.get(c,{}): return tb({'Success':False})
            b=SNAP[c][f]; s.put(ab(p),b[:len(b)//2] if s.bad and s.bad in f else b); return tb({'Success':True})
        def ls(p):
            base=ab(p)[:-1].lower(); o={}
            for k,(n,_) in s.fs.items():
                if k.startswith(base): r=n[len(base):].split('\\'); o[r[0]]=len(r)>1
            return tb([tb({'Name':n,'IsDirectory':d}) for n,d in o.items()]) if o else None
        class Z: pass
        def opn(p):
            assert ':' not in p
            try: z=zipfile.ZipFile(__import__('io').BytesIO(s.get(B+p)))
            except Exception: return None
            def x(self,d):
                assert ':' not in d and d.endswith('\\')
                for i in z.infolist():
                    if not i.is_dir(): s.put(B+d+i.filename.replace('/','\\'),z.read(i))
                return True
            return tb({'Extract':x})
        def sql(q):
            if 'ContentItems' in q: return tb([tb({'Directory':'\\Games\\Black Ops 2','ScanPathId':'1'})] if '1096157379' in q else [])
            if 'ScriptData' in q: return tb([tb({'Path':'\\Meus Apps','DeviceId':'d'})] if s.apps and 'Applications' in q else [])
            if 'ScanPaths' in q: return tb([tb({'DeviceId':'d'})])
            return tb([tb({'MountPoint':'Hdd1:\\'})])
        def msg(t,m,*b):
            s.log.append(m)
            if len(b)==1: return tb({'Canceled':False,'Button':1})
            assert ans,('pergunta sem resposta',m,b); a=ans.pop(0); return tb({'Canceled':False,'Button':b.index(a)+1})
        def pop(t,e,l):
            it=list(l.values()); s.items=it
            if not ans or ans[0]=='SAIR': ans[:1]=[]; return tb({'Canceled':True})
            a=ans.pop(0); k=[n for n,x in enumerate(it,1) if a in x]; assert k,(a,it); return tb({'Canceled':False,'Selected':tb({'Key':k[0]})})
        gs=lambda n:tb({n:tb({'value':s.conf[n]})}) if n in s.conf else tb({})
        def ss(n,v): s.conf[n]=v; return tb({n:tb({'success':True})})
        g.Script=tb(dict(ShowMessageBox=msg,ShowPopupList=pop,SetStatus=lambda *a:None,SetProgress=lambda *a:None,IsCanceled=lambda:False,GetBasePath=lambda:B,RefreshListOnExit=lambda v:None))
        g.Aurora=tb(dict(HasInternetConnection=lambda:s.net is not None,Md5HashFile=lambda p:hashlib.md5(s.get(ab(p))).hexdigest().upper(),Restart=lambda:setattr(s,'rest',True),GetIPAddress=lambda:'192.168.0.9',GetDashVersion=lambda:tb({'Major':0,'Minor':7})))
        g.FileSystem=tb(dict(FileExists=ex,CopyFile=cp,MoveFile=mv,DeleteFile=lambda p:s.fs.pop(ab(p).lower(),None) is not None,CreateDirectory=lambda p:(s.mk(ab(p)),True)[1],DeleteDirectory=rmd,GetFilesAndDirectories=ls,ReadFile=lambda p:(s.get(ab(p)) or b'').decode('latin-1') or None,WriteFile=lambda p,t:(s.put(ab(p),t.encode('latin-1')),True)[1]))
        g.Http=tb(dict(GetEx=http,Get=lambda u,p=None:http(u,None,p))); g.Sql=tb(dict(ExecuteFetchRows=sql)); g.ZipFile=tb(dict(OpenFile=opn)); g.Settings=tb(dict(GetSystem=gs,GetUser=gs,SetSystem=ss,SetUser=ss)); g.os=None
        lua.execute(s.get(B+'main.lua')); g.main(); assert not any('Algo deu errado' in m for m in s.log),s.log; assert not ans,ans; assert not any(k.startswith((B+'Downloads').lower()) for k in s.fs); return s
C=W/'pacotes/central/arquivos'; MOD=(W/'pacotes/leve-zombies/arquivos/obsidian/gsc/maps/mp/gametypes_zm/_clientids.gsc').read_bytes()
def novo():
    x=X(); x.put(B+'main.lua',(C/'main.lua').read_bytes()); x.put(B+'icon.png',(C/'icon.png').read_bytes()); return x
n=0
def ok(c,*m):
    global n; assert c,m; n+=1
gerar('c1')
x=novo().run(); ok(x.get(T)==MOD and 'Atualizado' in x.log[0],x.log); ok('[ ok ]' in x.items[0]); x.run(); ok(x.log==[],x.log)          # instala sozinho; na 2a vez nao incomoda
v=novo(); v.put(T,b'mod velho'); v.run(); ok(v.get(T)==MOD); v.run('Leve Zombies','Remover','Remover'); ok(v.get(T)==b'mod velho')              # remover devolve o antigo
v=novo(); v.put(T,MOD); v.run(); ok(v.log==[] and '[ ok ]' in v.items[1])                                                                         # copiado por pendrive: reconhece
v=novo(); del v.fs[(G+'default_mp.xex').lower()]; v.run(); ok(v.log==[] and v.get(T) is None); v.run('Leve Zombies','Instalar'); ok('nao foi encontrado' in v.log[-1])
v=novo(); v.net=None; v.run(); ok('sem internet' in v.log[0]); v.net=False; v.run(); ok('catalogo' in v.log[0])
v=novo(); v.put(T,b'velho'); v.bad='_clientids'; v.run(); ok('incompleto' in v.log[0] and v.get(T)==b'velho',v.log)
v=novo(); v.put(T,b'velho'); v.ro='_clientids.gsc'; v.run(); ok('gravar' in v.log[0] and v.get(T)==b'velho',v.log)
# mod novo chega so por mudar o arquivo; outro script, app, skin, zip, configuracao, arquivo no disco
(W/'pacotes/leve-zombies/arquivos/obsidian/gsc/maps/mp/gametypes_zm/_clientids.gsc').write_bytes(MOD+b'2')
pac('meu-script','nome=Meu Script\ntipo=script\npasta=Meu Script\n',f={'main.lua':b'x=1','sub dir/a.txt':b'a'})
pac('meu-app','nome=Meu App\ntipo=app\npasta=Meu App\n',f={'default.xex':b'app'})
pac('skin','nome=Skin\ntipo=aurora\npasta=Skins\nsistema.Skin=nova\nsistema.NaoExiste=1\n',f={'nova.xzp':b's'})
z=tempfile.mktemp(); q=zipfile.ZipFile(z,'w'); q.writestr('emu.xex',b'e'); q.writestr('dados/vazio.txt',b''); q.close()
pac('emu','nome=Emu\ntipo=emulador\npasta=Emu\nextrair=sim\n',f={'p.zip':open(z,'rb').read()})
pac('disco','nome=Disco\ntipo=disco\npasta=Coisas\n',f={'b.txt':b'b'})
gerar('c2'); x.run('Meu Script','Instalar','Meu App','Instalar','Skin','Instalar','Emu','Instalar','Disco','Instalar','Informacoes','SAIR','Reiniciar agora')
ok(x.get(T)==MOD+b'2'); U='Game:\\User\\Scripts\\Utility\\Meu Script\\'; ok(x.get(U+'main.lua')==b'x=1' and x.get(U+'sub dir\\a.txt')==b'a'); ok(x.get('Hdd1:\\Meus Apps\\Meu App\\default.xex')==b'app',list(x.fs))
ok(x.get('Game:\\Skins\\nova.xzp')==b's' and x.conf['Skin']=='nova' and any('1 configuracao' in m for m in x.log)); ok(x.get('Hdd1:\\Emulators\\Emu\\emu.xex')==b'e' and x.get('Hdd1:\\Emulators\\Emu\\dados\\vazio.txt')==b''); ok(x.get('Hdd1:\\Coisas\\b.txt')==b'b'); ok(x.rest)
# arquivo que saiu da versao nova some; pacote apagado do GitHub pode ser removido; configuracao volta
pac('meu-script','nome=Meu Script\ntipo=script\npasta=Meu Script\n',f={'main.lua':b'x=2'}); shutil.rmtree(W/'pacotes/meu-app'); gerar('c3')
x.run('saiu do GitHub','Remover','Skin','Remover','Remover','SAIR','Depois'); ok(x.get(U+'main.lua')==b'x=2' and x.get(U+'sub dir\\a.txt') is None); ok(x.get('Hdd1:\\Meus Apps\\Meu App\\default.xex') is None); ok(x.conf['Skin']=='padrao' and x.get('Game:\\Skins\\nova.xzp') is None)
# a Central atualiza a si mesma e continua funcionando
(C/'main.lua').write_bytes((C/'main.lua').read_bytes()+b'\n-- nova\n'); gerar('c4'); x.run(); ok('foi atualizada' in x.log[0] and x.get(B+'main.lua').endswith(b'-- nova\n'),x.log); x.run(); ok(x.log==[])
# catalogo adulterado nao escapa da pasta
m=SNAP['main']['catalogo.ini']; import re
for mal in ('..\\..\\x.gsc','launch.ini','Hdd1:\\x','\\x'): SNAP['main']={**SNAP['c4'],'catalogo.ini':re.sub(rb'obsidian\\gsc\\maps[^\n]*',mal.replace('\\','\\\\').encode(),m)}; v=novo(); v.fs[(B+'main.lua').lower()]=(B+'main.lua',(C/'main.lua').read_bytes()); a=set(v.fs); v.run(); ok('nao permitido' in v.log[0],v.log); ok(set(v.fs)-a<={(B+'instalados.ini').lower()})
# o gerador recusa erro antes de publicar
for ini,f,e in (('nome=a\ntipo=jogo\n',{'a':b'1'},'TitleID'),('nome=a\ntipo=xyz\n',{'a':b'1'},'nao existe'),('nome=a\ntipo=disco\n',{'launch.ini':b'1'},'nao e permitido'),('nome=a\ntipo=disco\n',{'n'*43:b'1'},'42'),('nome=a\ntipo=disco\n',{},'vazio')): pac('ruim',ini,f=f); r=gerar('z',False); ok(e in r,r)
print(n,'verificacoes certas')
