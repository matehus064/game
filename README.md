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
| Dash (segure = corrida) | Shift ou L | RB |
| Atacar | X ou J | X |
| Arpão | K ou E | Y |
| Novo mapa | R | — |

- **Pogo:** no ar, segure Baixo e ataque em cima de um inimigo ou espinho para quicar. Recupera o dash.
- **Wall jump:** encoste na parede, segure em direção a ela para deslizar e aperte pular.
- **Arpão:** sempre sai para a frente (a direção em que você olha) e puxa você até o que fisgar:
  - **bolinhas (âncoras):** têm prioridade e funcionam mesmo bem acima de você, se estiverem à frente e ao alcance. A bolinha que será fisgada fica dourada;
  - **inimigos:** você é puxado até eles (precisam estar na altura do seu peito), acerta o golpe e quica para cima e para frente, dando para encadear no próximo;
  - **paredes:** você é puxado até a parede e fica colado nela, podendo deslizar ou fazer wall jump.

  Pular durante a puxada cancela o arpão com impulso.
- **Corrida:** aperte o dash e **continue segurando** o botão: depois do dash você segue correndo mais rápido (500 em vez de 300) enquanto segurar; a câmera se afasta, aparecem linhas de velocidade e poeira e o personagem se inclina para a frente. Soltar o botão volta à velocidade normal, e o embalo vale também no pulo. Os vãos do mapa foram feitos já contando com isso.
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
| vala larga com inimigos voadores | pogo nos voadores ou arpão neles (pulo + dash não alcança) |

Os desafios mais difíceis aparecem conforme você avança. Os **voadores** têm 3 de vida e renascem depois de uns 4 segundos, então não dá para "acabar" com a travessia; alguns também ficam pairando sobre plataformas comuns. Espinhos e queda tiram 1 de vida e te devolvem ao último lugar seguro; ficar sem vida só reinicia a vida.

## Releases

A branch `release` guarda **sempre apenas UM commit, com o build mais recente** (zips de Linux, Windows e Web). A cada atualização ela é recriada do zero (commit órfão) e enviada com `git push --force`, então o histórico dela nunca cresce. O histórico de desenvolvimento fica só na `main`.

Quem faz isso é o workflow `.github/workflows/release.yml`: a cada push na `main` (ou manualmente, em *Actions > Release > Run workflow*) ele compila com o Godot 4.3 e recria a `release`. A versão exibida vem do arquivo `VERSION`; edite-o para subir de versão (`v2`, `v3`...).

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
