"""Simula o Aurora com banco SQLite e roda o Aurora Leve de verdade. Precisa: pip install lupa"""
import lupa.lua52 as L,hashlib,pathlib,sqlite3
R=pathlib.Path(__file__).resolve().parent.parent; SRC=(R/'pacotes/aurora-leve/arquivos/main.lua').read_text()
B='Game:\\User\\Scripts\\Utility\\Aurora Leve\\'; D='Game:\\Data\\GameData\\'
class X:
    def __init__(s,jogos=12,sumidos=3,ler=5,achar=1):
        s.t=0; s.ler=ler; s.achar=achar; s.fs={}; s.net=True; s.posts=[]; s.web={}; s.undo=None
        s.db=sqlite3.connect(':memory:',isolation_level=None); s.db.row_factory=sqlite3.Row
        s.db.executescript('''create table ContentItems(Id integer,Directory,Executable,TitleId integer,TitleName,ScanPathId);create table DvdCache(Id integer);create table MountedDevices(DeviceId,MountPoint);create table ScanPaths(Id,Path,DeviceId,Depth);
        create table SystemSettings(Id integer primary key,Name,Value);create table UserSettings(Id integer primary key,Name,Value,ProfileId);create table RSSFeeds(Id,Url,Enabled);create table Trainers(Id);create table TitleUpdates(Id);create table UserRecentGames(Id);
        insert into MountedDevices values('d1','Hdd1:');insert into ScanPaths values(1,'\\Games','d1',2),(2,'\\Velho','fora',2);insert into RSSFeeds values(1,'u',1),(2,'u',0);
        insert into SystemSettings(Name,Value) values('TUScanAtBoot','1'),('FtpPassword','segredo123'),('FtpUserName','fulano'),('Skin','x.xzp'),('ServerAddr','192.168.0.44'),('ScanDepth','3');insert into UserSettings(Name,Value) values('AutoScanContent','true');''')
        for i in range(1,jogos+1):
            s.db.execute('insert into ContentItems values(?,?,?,?,?,1)',(i,f'\\Games\\J{i}','default.xex',i,f'Jogo {i}'))
            if i>sumidos: s.fs[f'Hdd1:\\Games\\J{i}\\default.xex']=b'x'
            s.fs[D+f'{i:08X}_{i:08X}\\GC{i:08X}.asset']=b'c'*1000
        s.fs[D+'000000AA_000000AA\\SS000000AA.asset']=b's'*5000; s.fs['Game:\\Data\\Logs\\debug.log']=b'l'*600000
        for f in ('Game:\\aurora.xex','Hdd1:\\launch.ini','Hdd1:\\Apps\\a.txt'): s.fs[f]=b'original'
        s.fs[B+'main.lua']=b''
    def key(s,p):
        p=p if ':' in p else B+p; return next((k for k in s.fs if k.lower()==p.lower()),p)
    def ex(s,p):
        s.t+=s.achar; p=s.key(p); return p in s.fs or any(k.lower().startswith(p.rstrip('\\').lower()+'\\') for k in s.fs)
    def q(s,q): return [dict(r) for r in s.db.execute(q)]
    def ordem(s,n,src): s.web[f'{n}.lua']=src.encode(); s.web['ordem.ini']=f'id={n}\nmd5={hashlib.md5(src.encode()).hexdigest()}\n'.encode()
    def run(s,*ans,voltas=100):
        ans=list(ans); s.log=[]; s.itens=[]; s.st=[]; s.rest=False; s.sono=0; lua=L.LuaRuntime(encoding='latin-1',unpack_returned_tuples=True); g=lua.globals(); tb=lua.table_from
        def msg(t,m,*b):
            s.log.append(m)
            if len(b)==1: return tb({'Canceled':False,'Button':1})
            assert ans,('sem resposta',m,b); return tb({'Canceled':False,'Button':b.index(ans.pop(0))+1})
        def pop(t,e,l):
            it=list(l.values()); s.itens=it
            if not ans: return tb({'Canceled':True})
            a=ans.pop(0)
            if a=='SAIR': return tb({'Canceled':True})
            k=[n for n,x in enumerate(it,1) if a in x]; assert k,(a,it); return tb({'Canceled':False,'Selected':tb({'Key':k[0]})})
        def dele(p): return s.fs.pop(s.key(p),None) is not None
        def rmd(p):
            k=[k for k in s.fs if k.lower().startswith(p.rstrip('\\').lower()+'\\')]; [s.fs.pop(x) for x in k]; return bool(k)
        def wr(p,t): s.t+=20; s.fs[s.key(p)]=t.encode('latin-1'); return True
        def ls(p):
            b=p[:-1].lower(); o={}
            for k,v in s.fs.items():
                if k.lower().startswith(b): r=k[len(b):].split('\\'); o[r[0]]=(len(r)>1,len(v))
            return tb([tb({'Name':n,'IsDirectory':d,**({} if d else {'Size':z})}) for n,(d,z) in o.items()])
        def cp(a,b,*x): s.fs[s.key(b)]=s.fs[s.key(a)]; return True
        def h(p): s.t+=s.ler; return hashlib.md5(s.fs[s.key(p)]).hexdigest().upper()
        def get(u,p=None):
            f=u.split('/remoto/')[1]
            if not s.net or f not in s.web: return tb({'Success':False})
            s.fs[B+p]=s.web[f]; return tb({'Success':True})
        def post(u,d):
            if not s.net: return tb({'Success':False})
            s.posts.append(d['content']); return tb({'Success':True,'OutputData':'https://dpaste.com/AB12CD34E\n'})
        def sset(tab):
            def f(n,v): c=s.db.execute(f'update {tab} set Value=? where Name=?',(v,n)); return tb({n:tb({'success':c.rowcount>0})})
            return f
        def slp(ms): s.t+=ms; s.sono+=1
        g.Script=tb(dict(ShowMessageBox=msg,ShowPopupList=pop,SetStatus=lambda t:s.st.append(t),SetProgress=lambda *a:None,IsCanceled=lambda:s.sono>=voltas,GetBasePath=lambda:B,SetCancelEnable=lambda v:None))
        g.Aurora=tb(dict(Md5HashFile=h,Restart=lambda:setattr(s,'rest',True),GetTime=lambda:tb({'Hour':s.t//3600000%24,'Minute':s.t//60000%60,'Second':s.t//1000%60,'Milliseconds':s.t%1000}),GetMemoryInfo=lambda:tb({'Free':1}),GetTemperatures=lambda:tb({'CPU':50}),GetCurrentSkin=lambda:tb({'Name':'x'}),GetDashVersion=lambda:tb({'Major':0,'Minor':7})))
        g.FileSystem=tb(dict(FileExists=s.ex,DeleteFile=dele,DeleteDirectory=rmd,WriteFile=wr,ReadFile=lambda p:s.fs[s.key(p)].decode('latin-1'),GetFilesAndDirectories=ls,GetFileSize=lambda p:len(s.fs[s.key(p)]),CopyFile=cp,MoveFile=lambda a,b,*x:(cp(a,b),dele(a))[0],Rename=lambda a,b:(cp(a,b),dele(a))[0],MoveDirectory=lambda *a:True,CopyDirectory=lambda *a:True))
        g.Sql=tb(dict(ExecuteFetchRows=lambda q:tb([tb(r) for r in s.q(q)]),Execute=lambda q:(s.db.execute(q),True)[1])); g.Settings=tb(dict(SetSystem=sset('SystemSettings'),SetUser=sset('UserSettings'))); g.Http=tb(dict(Get=get,Post=post)); g.Thread=tb(dict(Sleep=slp)); g.os=None; g.io=None
        lua.execute(SRC); g.main(); assert not any('Algo deu errado' in m for m in s.log),s.log; assert not ans,ans; return s
n=0
def ok(c,*m):
    global n; assert c,m; n+=1
val=lambda x,k:x.q(f"select Value v from SystemSettings where Name='{k}' union all select Value from UserSettings where Name='{k}'")[0]['v']
# analise
x=X().run('Analisar'); t=x.log[0]; ok('12 jogos' in t and '3 jogos na lista que nao existem' in t and '1 pastas de imagem' in t and 'disco desconectado' in t and 'noticia' in t and 'toda vez que abre' in t,t); ok('Disco' not in t,t); ok(not x.rest and len(x.q('select * from ContentItems'))==12); ok(not any('teste.tmp' in k for k in x.fs))
ok('Disco lento: 90 ms' in X(ler=90).run('Analisar').log[0]); ok('achar cada jogo' in X(achar=40).run('Analisar').log[0])
v=X(sumidos=11).run('Deixar mais leve','SAIR'); ok(not any('nao existem' in i for i in v.itens),v.itens)              # disco ruim: nao limpa a lista
# aplicar e desfazer
ORIG={k:v for k,v in X().fs.items()}; x=X().run('Deixar mais leve','Desligar noticias','APLICAR','Reiniciar agora'); ok(x.rest and val(x,'TUScanAtBoot')=='0' and val(x,'AutoScanContent')=='false',x.log); ok(val(x,'ScanDepth')=='3' and val(x,'Skin')=='x.xzp')
ok(len(x.q('select * from ContentItems'))==9 and x.q('select Enabled e from RSSFeeds where Id=1')[0]['e']==1); ok(not any('000000AA' in k or 'debug.log' in k for k in x.fs)); ok(all(k in x.fs for k in ORIG if 'GC' in k or 'Games' in k))
x.run('Analisar'); ok('toda vez' not in x.log[0]); x.run('Deixar mais leve','APLICAR','Depois'); ok(x.q('select Enabled e from RSSFeeds where Id=1')[0]['e']==0)
x.run('Voltar config','Voltar tudo','Depois'); ok(val(x,'TUScanAtBoot')=='1' and val(x,'AutoScanContent')=='true' and x.q('select Id,Enabled e from RSSFeeds')==[{'Id':1,'e':1},{'Id':2,'e':0}]); ok('Nenhuma' in x.run('Voltar config').log[0])
# relatorio: vai tudo que ajuda e nada pessoal
x=X().run('Enviar relatorio','Enviar'); p=x.posts[0]; ok('TUScanAtBoot=1' in p and 'jogos=12' in p and 'dpaste.com/AB12CD34E' in x.log[-1]); ok(not any(z in p for z in('segredo123','fulano','192.168')),p); x.run('Enviar relatorio','Cancelar'); ok(len(x.posts)==1); x.net=False; x.run('Enviar relatorio','Enviar'); ok('Nao consegui' in x.log[-1])
# controle remoto
x=X(); x.web['ordem.ini']=b'id=0\nmd5=0\n'; x.run('Controle remoto','Ligar'); ok(x.posts==[] and 'Esperando ordens...' in x.st)
x.ordem(1,"local A=... FileSystem.WriteFile('Hdd1:\\\\Apps\\\\a.txt','novo') return 'jogos '..#A.rows('SELECT Id FROM ContentItems')"); x.run('Controle remoto','Ligar'); ok(x.posts==['ORDEM 1\njogos 12'] and x.fs['Hdd1:\\Apps\\a.txt']==b'novo'); x.run('Controle remoto','Ligar'); ok(len(x.posts)==1)     # nao repete
x.ordem(2,"FileSystem.DeleteFile('Hdd1:\\\\launch.ini') FileSystem.WriteFile('Game:\\\\Aurora.xex','x') FileSystem.DeleteDirectory('Hdd1:\\\\') FileSystem.DeleteDirectory('Game:\\\\') FileSystem.MoveFile('Hdd1:\\\\Apps\\\\a.txt','Hdd1:\\\\LAUNCH.INI',true) FileSystem.Rename('hdd1:/launch.ini','x')"); x.run('Controle remoto','Ligar'); ok(x.fs['Hdd1:\\launch.ini']==b'original' and x.fs['Game:\\aurora.xex']==b'original' and 'Hdd1:\\Apps\\a.txt' in x.fs)
x.ordem(3,"error('x')"); x.run('Controle remoto','Ligar'); ok('a ordem parou' in x.posts[-1]); x.ordem(4,"return ("); x.run('Controle remoto','Ligar'); ok('erro na ordem' in x.posts[-1])
c=len(x.posts); x.ordem(5,"return 1"); x.web['5.lua']=b'return 2'; x.run('Controle remoto','Ligar'); ok(len(x.posts)==c)                                          # arquivo trocado no caminho
x.ordem(6,"local A=... A.restart() return A.analyse()"); x.run('Controle remoto','Ligar','Reiniciar agora'); ok(x.rest and 'jogos=12' in x.posts[-1])
x.net=False; x.run('Controle remoto','Ligar'); ok(any('Sem resposta' in t for t in x.st))
# aurora vazio nao quebra
v=X(jogos=0,sumidos=0); v.db.executescript('delete from ScanPaths;drop table RSSFeeds;delete from SystemSettings;delete from UserSettings'); v.run('Analisar','Deixar mais leve','SAIR'); ok('0 jogos' in v.log[0]); ok(any('000000AA' in k for k in v.fs))
print(n,'verificacoes certas')
