# Parkour Game

Platformer 2D de parkour em **Godot 4.3+** com mapa procedural infinito e movimentação inspirada em Hollow Knight / Silksong: corrida, pulo variável, wall jump, dash, arpão e pogo em inimigos e espinhos.

Tudo é desenhado por código (sem imagens), então o projeto abre e roda direto.

## Como rodar

1. Instale o [Godot 4.3 ou mais novo](https://godotengine.org/download) (versão padrão, não precisa de .NET).
2. Abra o Godot, clique em **Importar** e escolha o arquivo `project.godot`.
3. Aperte **F5**.

## Gerar o executável

```bash
./build.sh            # Linux (padrão)
./build.sh windows    # .exe
./build.sh web        # versão para navegador
./build.sh all        # todos
./build.sh linux run  # compila e já abre
```

O script usa o Godot em modo headless e os presets de `export_presets.cfg`. Os arquivos saem em `build/`. Requisitos:

- `godot` no PATH, ou `GODOT=/caminho/do/godot ./build.sh`.
- **Export templates** da mesma versão do Godot instalados (no editor: *Editor > Gerenciar Templates de Exportação*).

## Controles

| Ação | Teclado | Gamepad |
| --- | --- | --- |
| Mover | A/D ou setas | analógico / direcional |
| Pular (segure = mais alto) | Espaço, Z ou C | A |
| Dash | Shift ou L | RB |
| Atacar | X ou J | X |
| Arpão | K ou E | Y |
| Novo mapa | R | — |

- **Pogo:** no ar, segure Baixo e ataque em cima de um inimigo ou espinho para quicar. Recupera o dash.
- **Wall jump:** encoste na parede, segure em direção a ela para deslizar e aperte pular.
- **Arpão:** mire com as setas (sem direção, ele mira para frente e levemente para cima). A âncora que será fisgada fica dourada. Pular durante a puxada cancela com impulso.
- **Dash no ar:** um por vez; volta ao tocar o chão, deslizar na parede, fazer pogo ou usar o arpão.

## Mapa procedural

O gerador (`scripts/level.gd`) cria segmentos da esquerda para a direita, calculados a partir da física do jogador, então tudo é atravessável:

| Segmento | O que exige |
| --- | --- |
| plataformas normais, com patrulheiros ou espinhos | pulo e ataque |
| vão de 7 tiles | dash |
| escadas de plataformas pequenas | pulos precisos |
| poço com paredes | wall jump |
| vão com espinhos no fundo | pogo nos espinhos ou dash |
| vão com orbes flutuantes | pogo nos orbes |
| vão enorme com âncoras | arpão |

Os desafios mais difíceis aparecem conforme você avança. Espinhos e queda tiram 1 de vida e te devolvem ao último lugar seguro; ficar sem vida só reinicia a vida.

## Releases

A branch `release` guarda **sempre apenas UM commit: o release mais recente**. A cada nova versão ela é recriada do zero (commit órfão) e enviada com `git push --force`, então o histórico dela nunca cresce. O histórico de desenvolvimento fica só na `main`.

Para publicar uma nova versão, a partir da `main` limpa e atualizada:

```bash
git checkout --orphan nova-release     # novo commit sem histórico, com os arquivos atuais
git add -A
git commit -m "Release vX"
git branch -M release                  # substitui a branch release local
git push --force origin release        # sobrescreve a remota (continua com 1 commit)
git checkout main
```

## Estrutura

```
project.godot
scenes/main.tscn          cena principal (só carrega main.gd)
scripts/main.gd           monta mapa, jogador, fundo e HUD; R = novo mapa
scripts/player.gd         toda a movimentação (constantes no topo para ajustar o "feeling")
scripts/level.gd          gerador procedural
scripts/chunk.gd          pedaço do mapa (desenha o chão)
scripts/enemy.gd          patrulheiro e orbe de pogo
scripts/spike.gd          espinhos
scripts/anchor.gd         âncora do arpão
scripts/input_setup.gd    autoload com os controles
scripts/background.gd     fundo com parallax
scripts/hud.gd            vida, dash, distância e dicas
```

## Próximos passos sugeridos

- Arte e animações (sprites no lugar dos desenhos por código).
- Coyote/ledge forgiveness extra nas quinas, "hitstop" nos golpes.
- Mais inimigos (voadores que atiram, perseguidores) e checkpoints.
- Biomas e música, recompensas pelo caminho.
