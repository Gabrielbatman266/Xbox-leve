"""Publica uma ordem para o Controle remoto do Aurora Leve. Uso: ordem.py arquivo.lua  (depois: git commit e push)"""
import sys,hashlib,pathlib,re,shutil,subprocess
R=pathlib.Path(__file__).resolve().parent.parent/'remoto'; b=pathlib.Path(sys.argv[1]).read_bytes()
if shutil.which('luac5.2') and subprocess.run(['luac5.2','-p',sys.argv[1]]).returncode: sys.exit('erro de Lua')
n=max([int(p.stem) for p in R.glob('*.lua')]+[int(re.search(r'id=(\d+)',(R/'ordem.ini').read_text())[1])])+1
(R/f'{n}.lua').write_bytes(b); (R/'ordem.ini').write_bytes(f'id={n}\nmd5={hashlib.md5(b).hexdigest()}\n'.encode()); print('ordem',n)
