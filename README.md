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

## Mapa procedural e level design

O gerador (`scripts/level.gd`) monta o mapa como uma sequência de **lições**, cada uma ensinando uma habilidade, com base no que se estuda em Super Mario, Donkey Kong, Super Meat Boy, Hollow Knight e Silksong.

### Estrutura de cada lição

| Etapa | O que acontece | Inspiração |
| --- | --- | --- |
| 1. Ensinar | Versão **segura** da mecânica nova: cair não custa vida (só volta ao último chão), sem espinhos no fundo, moedas desenham o caminho do salto | fase 1-1 do Mario |
| 2. Desenvolver | O mesmo desafio, de verdade | Mario |
| 3. Reviravolta | O desafio + algo que você já conhece (inimigo, espinhos, voador ou espinhos com ritmo no pouso) | Mario, Hollow Knight |
| 4. Concluir | Zona segura com **checkpoint** e depois 2 desafios seguidos (gauntlet) | Hollow Knight (banco perto do perigo) |
| 5. Descansar | Alívio: checkpoint, trilha de moedas e um coração opcional em lugar arriscado | ritmo de tensão e alívio |

A dificuldade sobe a cada lição, mas cai no descanso. A ordem de ensino (currículo) é: pulos, patrulheiros, espinhos, dash, pogo, poço de parede, espinhos com ritmo, voadores, orbes e arpão. Depois disso as lições se repetem em ordem aleatória, mais difíceis.

### Desafios

| Segmento | O que exige |
| --- | --- |
| pulos e escadinhas de plataformas | pulo e precisão |
| patrulheiros | ataque |
| espinhos fixos | pular por cima (as moedas mostram onde) |
| espinhos com ritmo | ler o padrão: tremem em laranja antes de sair (Donkey Kong) |
| vão de 7 a 9 tiles | dash |
| orbe flutuante, depois vala com espinhos no fundo | pogo |
| poço com paredes | wall jump |
| vala larga com voadores | pogo nos voadores ou arpão neles (pulo + dash não alcança) |
| vão com 2 ou 3 orbes | pogo encadeado |
| vão enorme com âncoras | arpão |

### Recompensas, checkpoints e vida

- **Fragmentos (moedas):** a cada 25, a vida máxima sobe em 1 (até 8). Arcos de moedas guiam os saltos e rotas opcionais elevadas dão mais moedas.
- **Corações:** curam 1 de vida; ficam em rotas opcionais arriscadas.
- **Checkpoints (lampiões):** curam toda a vida e viram o ponto de retorno quando a vida acaba.
- **Espinhos e queda:** tiram 1 de vida e te devolvem ao último chão seguro, quase na hora. Em trechos de ensino, cair não custa vida.
- Os **voadores** têm 3 de vida e renascem depois de uns 4 segundos, então não dá para "acabar" com a travessia.

## Releases

A branch `release` guarda **sempre apenas UM commit, só com as builds prontas para jogar**: `parkour-game-linux.zip`, `parkour-game-windows.zip` e `parkour-game-web.zip`. Não tem código, workflow, README nem outros arquivos. A cada atualização ela é recriada do zero (commit órfão) e enviada com `git push --force`, então o histórico dela nunca cresce. O código e o histórico de desenvolvimento ficam só na `main`.

Como jogar: baixe o zip do seu sistema e descompacte. No Linux, rode `chmod +x parkour-game.x86_64` antes. A versão Web precisa de um servidor local (por exemplo `python3 -m http.server 8000` dentro da pasta).

Quem gera a release é o workflow `.github/workflows/release.yml` (que fica só na `main`): a cada push na `main`, ou manualmente em *Actions > Release > Run workflow*, ele compila com o Godot 4.3 e recria a `release`. A versão (`v1`, `v2`...) vem do arquivo `VERSION` da `main` e aparece na mensagem do commit da `release`.

## Estrutura de cada lição

| Etapa | O que acontece | Inspiração |
| --- | --- | --- |
| 1. Ensinar | Versão **segura** da mecânica nova: cair não custa vida (só volta ao último chão), sem espinhos no fundo, moedas desenham o caminho do salto | fase 1-1 do Mario |
| 2. Desenvolver | O mesmo desafio, de verdade | Mario |
| 3. Reviravolta | O desafio + algo que você já conhece (inimigo, espinhos, voador ou espinhos com ritmo no pouso) | Mario, Hollow Knight |
| 4. Concluir | Zona segura com **checkpoint** e depois 2 desafios seguidos (gauntlet) | Hollow Knight (banco perto do perigo) |
| 5. Descansar | Alívio: checkpoint, trilha de moedas e um coração opcional em lugar arriscado | ritmo de tensão e alívio |

A dificuldade sobe a cada lição, mas cai no descanso. A ordem de ensino (currículo) é: pulos, patrulheiros, espinhos, dash, pogo, poço de parede, espinhos com ritmo, voadores, orbes e arpão. Depois disso as lições se repetem em ordem aleatória, mais difíceis.

### Desafios

| Segmento | O que exige |
| --- | --- |
| pulos e escadinhas de plataformas | pulo e precisão |
| patrulheiros | ataque |
| espinhos fixos | pular por cima (as moedas mostram onde) |
| espinhos com ritmo | ler o padrão: tremem em laranja antes de sair (Donkey Kong) |
| vão de 7 a 9 tiles | dash |
| orbe flutuante, depois vala com espinhos no fundo | pogo |
| poço com paredes | wall jump |
| vala larga com voadores | pogo nos voadores ou arpão neles (pulo + dash não alcança) |
| vão com 2 ou 3 orbes | pogo encadeado |
| vão enorme com âncoras | arpão |

### Recompensas, checkpoints e vida

- **Fragmentos (moedas):** a cada 25, a vida máxima sobe em 1 (até 8). Arcos de moedas guiam os saltos e rotas opcionais elevadas dão mais moedas.
- **Corações:** curam 1 de vida; ficam em rotas opcionais arriscadas.
- **Checkpoints (lampiões):** curam toda a vida e viram o ponto de retorno quando a vida acaba.
- **Espinhos e queda:** tiram 1 de vida e te devolvem ao último chão seguro, quase na hora. Em trechos de ensino, cair não custa vida.
- Os **voadores** têm 3 de vida e renascem depois de uns 4 segundos, então não dá para "acabar" com a travessia.

## Releases

A branch `release` guarda **sempre apenas UM commit, com o build mais recente** (zips de Linux, Windows e Web). A cada atualização ela é recriada do zero (commit órfão) e enviada com `git push --force`, então o histórico dela nunca cresce. O histórico de desenvolvimento fica só na `main`.

Quem faz isso é o workflow `.github/workflows/release.yml`: a cada push na `main` (ou manualmente, em *Actions > Release > Run workflow*) ele compila com o Godot 4.3 e recria a `release`. A versão exibida vem do arquivo `VERSION`; edite-o para subir de versão (`v2`, `v3`...).

## Estrutura

```
project.godot
scenes/main.tscn          cena principal (só carrega main.gd)
scripts/main.gd           monta mapa, jogador, fundo e HUD; R = novo mapa
scripts/player.gd         toda a movimentação (constantes no topo para ajustar o "feeling")
scripts/level.gd          gerador procedural: currículo e planejador de lições
scripts/segments.gd       trechos básicos (pulos, patrulheiros, espinhos, ritmo, dash, descanso)
scripts/segments2.gd      desafios de habilidade (poço, pogo, orbes, voadores, arpão)
scripts/chunk.gd          pedaço do mapa (desenha o chão)
scripts/enemy.gd          patrulheiro, orbe de pogo e voador
scripts/spike.gd          espinhos (fixos ou com ritmo)
scripts/pickup.gd         moedas e corações
scripts/checkpoint.gd     checkpoint (lampião)
tests/smoke_test.gd       testes automáticos rodados pelo CI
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
