# Parkour Game: release mais recente

Esta branch (`release`) guarda **sempre apenas UM commit: o build mais recente do jogo**.

Ela é gerada automaticamente pelo GitHub Actions a cada atualização da `main`: a branch é recriada do zero e enviada com `git push --force`. Não existe histórico de versões antigas aqui; o código e o histórico de desenvolvimento ficam na `main`.

## Arquivos

| Arquivo | Para quê |
| --- | --- |
| `parkour-game-linux.zip` | Linux x86_64. Descompacte, `chmod +x parkour-game.x86_64` e execute. |
| `parkour-game-windows.zip` | Windows x86_64. Descompacte e abra `parkour-game.exe`. |
| `parkour-game-web.zip` | Navegador. Descompacte e sirva a pasta, por exemplo `python3 -m http.server 8000`. |
| `VERSION` | Versão deste release. |

## Controles

Mover: A/D ou setas. Pular: Espaço/Z/C. Dash: Shift/L (segure para correr). Atacar: X/J. Arpão: K/E. Novo mapa: R.
No ar, Baixo + atacar em inimigo ou espinho faz pogo.

Se já clonou esta branch, atualize com `git fetch && git reset --hard origin/release`.
