# Xbox Leve

Tudo o que o Xbox 360 instala pelo Aurora, sem pendrive. A **Central Leve** lê o `catalogo.ini` daqui.

## Colocar algo novo

Crie `pacotes/<nome-do-pacote>/` com `pacote.ini` e os arquivos em `arquivos/`. O catálogo é refeito sozinho a cada envio, em cerca de um minuto. O Xbox pode levar mais uns 5 minutos para enxergar.

```ini
nome=Meu App
tipo=app
pasta=Meu App
descricao=O que ele faz
```

| tipo | vai para |
| --- | --- |
| `jogo` | pasta do jogo. Precisa de `titulo=` (TitleID); `exige=` confere se um arquivo existe |
| `script` | scripts utilitários do Aurora |
| `aurora` | qualquer pasta do Aurora (`pasta=Skins`, `pasta=User\Scripts\Filters`) |
| `app`, `homebrew`, `emulador` | pasta configurada no Aurora ou `Apps`, `Homebrew`, `Emulators` |
| `disco` | raiz do disco, dentro de `pasta=` |
| `config` | só configurações do Aurora |

Opcionais: `versao=`, `novidades=`, `auto=sim` (instala sozinho), `extrair=sim` (arquivos .zip ou .7z), `sistema.NOME=valor` e `usuario.NOME=valor` (configurações do Aurora).

Limites: 100 MB por arquivo, 350 MB por arquivo dentro do zip, nomes de até 42 letras sem acento. `launch.ini`, `Aurora.xex` e arquivos de NAND são recusados.

`ferramentas/testar.py` simula o Aurora e testa a Central.
