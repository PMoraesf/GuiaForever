# Guia Forever

Addon para o WoW Forever: guia de qualquer classe, Mercado, venda rápida no Leilão e aviso de preços recordes.

**Para instalar:** baixe e abra o `Instalar.Guia.Forever.exe` na página de lançamentos (Releases) e clique em Instalar.
Com a caixinha **Atualizar sozinho** marcada, o addon e os preços do Leilão se atualizam sozinhos.
Desmarcada, nada fica rodando no Windows: para atualizar, rode o instalador de novo.

Dentro do jogo: `/guia` mostra ou esconde a caixinha e `/guia opcoes` liga e desliga cada função.

## Código

Tudo o que roda no computador de quem usa está aqui, sem nada escondido:

| Pasta | O que é |
|---|---|
| `addon/GuiaForever/` | O addon (Lua). Roda só dentro do jogo. |
| `instalador/Instalador.cs` | O instalador (`Instalar.Guia.Forever.exe`). Programa único em C#, sem PowerShell. |
| `instalador/construir.ps1` | Como o instalador é montado: roda os testes, compila o atualizador e o instalador. |
| `cliente/Atualizador.cs` | O atualizador (`GuiaForeverAtualizar.exe`). Só troca os arquivos .lua/.toc do addon e baixa os preços. Nunca baixa nem abre programa. Também desinstala (`-Desinstalar`). |
| `nuvem/` e `.github/workflows/` | O robô de preços. Roda na nuvem do GitHub e usa a API oficial da Blizzard (a chave fica nos segredos do GitHub, fora do código). |
| `addon/MagoGuia/` | Aviso para quem ainda tem o MagoGuia antigo (nome anterior do Guia). |

O que o Guia mexe no Windows: a pasta do addon no jogo, a pasta `%LOCALAPPDATA%\GuiaForever`,
a chave `HKCU\...\Run\GuiaForever` (só com "Atualizar sozinho" marcado) e a entrada de desinstalar em Configurações > Aplicativos.
Só acessa endereços do GitHub.

## Licença

GPL-3.0 (`LICENSE`). As estradas e as missões vêm de projetos abertos: veja `CREDITOS.md`.
