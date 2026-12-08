extends RefCounted
## Construtores de segmentos do mapa (parte 1: trechos básicos e auxiliares).
## A parte 2 (segments2.gd) herda daqui e adiciona os desafios de habilidade.
##
## Princípios aplicados (Mario, Donkey Kong, Super Meat Boy, Hollow Knight, Silksong):
##  - Cada trecho recebe um plano `p`: {kind, teach, twist, partner, d, ...}.
##  - teach : versão SEGURA de uma mecânica nova (cair não custa vida) com moedas
##            mostrando o caminho, como a fase 1-1 do Mario.
##  - twist : reviravolta, combina a mecânica com algo que o jogador já conhece
##            (camada extra no pouso: inimigo, espinhos, voador...).
##  - d     : dificuldade de 0 a 1; escolhe vãos, quantidades e velocidades.
##  - Perigos são legíveis (espinhos com ritmo tremem antes de sair) e rotas
##    opcionais arriscadas dão mais moedas e corações.
##
## Alcances do jogador, em tiles de 32 px (pulo ~3,4 de altura):
##   pulo correndo  ~6 de vão no plano  -> vãos "plain" usam no máximo 5
##   pulo + dash    ~10-11 de vão       -> vãos de dash usam no máximo 9
##   pogo encadeado: vãos de até 13 com espinhos embaixo
##   vãos de voadores/orbes (16+) só passam com pogo ou arpão

const T := 32.0

var L  # o Level (level.gd)


func _init(level) -> void:
	L = level


# ------------------------------------------------------------ auxiliares

## Interpola entre a e b pela dificuldade e arredonda para inteiro.
func di(a: float, b: float, d: float) -> int:
	return int(round(lerpf(a, b, d)))


func note_gap(c, type: String, tiles: int, rise: int = 0) -> void:
	c.gaps.append({"type": type, "tiles": tiles, "rise": rise})


## Largura do pouso (em px). A reviravolta precisa de espaço para a camada extra.
func landing_width(p: Dictionary, lo: int, hi: int) -> float:
	var w: int = L.rng.randi_range(lo, hi)
	if p.get("twist", false):
		w = maxi(w, 9)
	return float(w) * T


## Arco de moedas que mostra o salto (guia, como as bananas de Donkey Kong Country).
## x0,y0 = topo do chão de saída; x1,y1 = topo do chão de chegada.
func coin_arc(c, x0: float, y0: float, x1: float, y1: float, n: int, peak: float) -> void:
	for i in n:
		var t := (float(i) + 1.0) / (float(n) + 1.0)
		var x := lerpf(x0, x1, t)
		var y := lerpf(y0, y1, t) - 26.0 - peak * 4.0 * t * (1.0 - t)
		L._add_pickup(c, "coin", Vector2(x, y))


## Linha reta de moedas (mostra a trajetória do dash).
func coin_line(c, x0: float, x1: float, y: float, n: int) -> void:
	for i in n:
		var t := (float(i) + 1.0) / (float(n) + 1.0)
		L._add_pickup(c, "coin", Vector2(lerpf(x0, x1, t), y))


## Reviravolta: coloca no pouso (no primeiro terço) um elemento que o jogador já
## aprendeu, o "parceiro" da lição. Só age quando p.twist é verdadeiro.
func layer_on_landing(c, p: Dictionary, x: float, y: float, w: float) -> void:
	if not p.get("twist", false):
		return
	var lx := x + w * 0.3
	match p.get("partner", ""):
		"walkers":
			L._add_enemy(c, "walker", Vector2(lx + T, y - 14.0), lx - T, lx + 3.0 * T)
		"spikes":
			L._spikes(c, lx, y, 2.0 * T)
		"rhythm":
			L._spikes(c, lx - T, y, 3.0 * T, 1.8, 0.0)
		"flyers":
			L._add_enemy(c, "flyer", Vector2(lx + T, y - 2.8 * T), 0.0, 0.0)
		_:
			pass


## Rota opcional elevada (risco x recompensa). Só em plataformas largas.
## Lajes a 2,5 tiles do chão (alcançáveis com o pulo), moedas em cima e,
## nas dificuldades maiores, um coração no fim.
func bonus_route(c, p: Dictionary, x: float, y: float, w: float) -> void:
	if w < 9.0 * T:
		return
	var d: float = p.get("d", 0.0)
	var ytop := y - 2.5 * T
	var sx := x + w * 0.5
	var n := 2 if d < 0.5 else 3
	var last_x := sx
	for i in n:
		if sx + 2.0 * T > x + w - 0.5 * T:
			break
		L._slab(c, sx, ytop, 2.0 * T)
		L._add_pickup(c, "coin", Vector2(sx + 0.5 * T, ytop - 18.0))
		L._add_pickup(c, "coin", Vector2(sx + 1.5 * T, ytop - 18.0))
		last_x = sx
		sx += 3.5 * T
	if d >= 0.4 and last_x > x + w * 0.5:
		L._add_pickup(c, "heart", Vector2(last_x + T, ytop - 22.0))


# --------------------------------------------------------------- trechos

## Pulos simples. Ensina correr e pular com segurança (Mario 1-1).
func seg_warmup(c, p: Dictionary) -> void:
	var d: float = p.d
	var rise: int = L._bias_rise(L.rng.randi_range(0, 1) if p.teach else L.rng.randi_range(-2, 2))
	var gap: int = L.rng.randi_range(2, 3) if p.teach else di(3, 5, d)
	if rise > 0:
		gap = mini(gap, 4)
	var x0: float = L.cx
	var y0: float = L.cy
	L.cx += float(gap) * T
	L.cy -= float(rise) * T
	var w := landing_width(p, 6, 9)
	L._floor(c, L.cx, L.cy, w)
	note_gap(c, "plain", gap, rise)
	if p.teach or L.rng.randf() < 0.5:
		coin_arc(c, x0, y0, L.cx + T, L.cy, 4, 2.6 * T)
	layer_on_landing(c, p, L.cx, L.cy, w)
	if L.rng.randf() < 0.3:
		bonus_route(c, p, L.cx, L.cy, w)
	L.cx += w


## Patrulheiros: ensina o ataque. Um só no começo, mais com a dificuldade.
func seg_walkers(c, p: Dictionary) -> void:
	var d: float = p.d
	var rise: int = L._bias_rise(L.rng.randi_range(-2, 1))
	var gap: int = L.rng.randi_range(2, 3) if p.teach else L.rng.randi_range(2, 4)
	var x0: float = L.cx
	var y0: float = L.cy
	L.cx += float(gap) * T
	L.cy -= float(rise) * T
	var w := landing_width(p, 9, 13)
	var x: float = L.cx
	L._floor(c, x, L.cy, w)
	note_gap(c, "plain", gap, rise)
	var count := 1 if p.teach else clampi(di(1, 3, d), 1, 3)
	var left := x + 1.5 * T
	if p.get("twist", false):
		left = x + w * 0.5  # a camada extra fica no começo do pouso
	for i in count:
		var xi := lerpf(left + 1.0 * T, x + w - 2.0 * T, (float(i) + 0.5) / float(count))
		L._add_enemy(c, "walker", Vector2(xi, L.cy - 14.0), left, x + w - 1.5 * T)
	if not p.teach and d > 0.3 and L.rng.randf() < 0.4:
		# um voador pairando: alvo de pogo opcional
		L._add_enemy(c, "flyer", Vector2(x + w * 0.5, L.cy - 2.8 * T), 0.0, 0.0)
	if p.teach:
		coin_arc(c, x0, y0, x + T, L.cy, 3, 2.4 * T)
	layer_on_landing(c, p, x, L.cy, w)
	bonus_route(c, p, x, L.cy, w)
	L.cx += w


## Espinhos fixos: ensina a pular por cima (Super Meat Boy). O arco de moedas
## mostra onde pular.
func seg_spikes(c, p: Dictionary) -> void:
	var d: float = p.d
	var rise: int = L._bias_rise(L.rng.randi_range(-2, 1))
	var gap: int = L.rng.randi_range(2, 3)
	var x0: float = L.cx
	L.cx += float(gap) * T
	L.cy -= float(rise) * T
	var w := float(L.rng.randi_range(11, 14)) * T
	if p.get("twist", false):
		w = maxf(w, 13.0 * T)
	var x: float = L.cx
	L._floor(c, x, L.cy, w)
	note_gap(c, "plain", gap, rise)
	var sw := 2 if p.teach else clampi(di(2, 4, d), 2, 4)
	var sx := x + w * 0.55
	L._spikes(c, sx, L.cy, float(sw) * T)
	coin_arc(c, sx - 1.5 * T, L.cy, sx + float(sw) * T + 1.5 * T, L.cy, 4, 2.6 * T)
	if not p.teach and d > 0.55 and sx + float(sw) * T + 4.5 * T < x + w - 1.0 * T:
		L._spikes(c, sx + float(sw) * T + 3.0 * T, L.cy, 2.0 * T)
	layer_on_landing(c, p, x, L.cy, w)
	L.cx += w


## Espinhos com RITMO (Donkey Kong): saem e recolhem em ciclo, tremem antes de
## sair. Ilhas seguras entre os blocos de espinhos permitem esperar a hora certa.
func seg_rhythm(c, p: Dictionary) -> void:
	var d: float = p.d
	var gap: int = L.rng.randi_range(2, 3)
	L.cx += float(gap) * T
	var patches := 1 if p.teach else clampi(di(2, 3, d), 2, 3)
	var period := 2.4 if p.teach else lerpf(2.0, 1.4, d)
	var w := (4.0 + float(patches) * 6.5 + 2.0) * T
	var x: float = L.cx
	L._floor(c, x, L.cy, w)
	note_gap(c, "plain", gap, 0)
	var px := x + 4.0 * T
	for i in patches:
		# defasagem alternada: o jogador atravessa um bloco enquanto o outro está fora
		var phase := 0.0 if (p.teach or i % 2 == 0) else period * 0.5
		L._spikes(c, px, L.cy, 3.0 * T, period, phase)
		px += 6.5 * T
	layer_on_landing(c, p, x, L.cy, w)
	L.cx += w


## Escadinha de plataformas pequenas, subindo ou descendo. Pulos precisos.
func seg_stairs(c, p: Dictionary) -> void:
	var d: float = p.d
	var up: bool = L.cy > L.Y_MIN + 500.0 and L.rng.randf() < 0.8
	if L.cy > L.Y_MAX - 150.0:
		up = true
	var down: bool = p.get("down", false)  # descida forçada (abre espaço para um poço)
	if down:
		up = false
	var n := 3 if p.teach else clampi(di(3, 5, d), 3, 5)
	if down:
		n = 5
	var step := 3.0 if down else 2.0
	for i in n:
		var gap: int = L.rng.randi_range(3, 4)
		var x0: float = L.cx
		var y0: float = L.cy
		L.cx += float(gap) * T
		L.cy += (-step if up else step) * T
		var w := float(L.rng.randi_range(3, 4)) * T
		L._slab(c, L.cx, L.cy, w)
		note_gap(c, "plain", gap, int(step) if up else -int(step))
		if p.teach or i == 0:
			coin_arc(c, x0, y0, L.cx + 0.5 * T, L.cy, 3, 2.4 * T)
		L.cx += w


## Vão que só se atravessa de forma confiável com dash. Moedas em linha mostram
## a trajetória do dash. Na versão de ensino, cair é grátis.
func seg_dash(c, p: Dictionary) -> void:
	var d: float = p.d
	var gap: int = 7 if p.teach else di(7, 9, d)
	var x0: float = L.cx
	var y0: float = L.cy
	L.cx += float(gap) * T
	L.cy += float(L.rng.randi_range(0, 1)) * T
	var w := landing_width(p, 6, 8)
	L._floor(c, L.cx, L.cy, w)
	note_gap(c, "dash", gap, 0)
	if p.teach or d < 0.4:
		coin_line(c, x0 + 0.5 * T, L.cx + T, y0 - 56.0, 5)
	layer_on_landing(c, p, L.cx, L.cy, w)
	L.cx += w


## Descanso (ritmo: tensão e alívio). Plataforma segura com checkpoint.
## p.prep  : é a zona segura ANTES de um desafio difícil (checkpoint perto do perigo)
## p.reward: trilha de moedas e coração opcional (o prêmio de ter vencido o trecho)
func seg_rest(c, p: Dictionary) -> void:
	var gap: int = L.rng.randi_range(2, 3)
	var x0: float = L.cx
	var y0: float = L.cy
	L.cx += float(gap) * T
	var heart: bool = p.get("heart", false)
	var w := float(L.rng.randi_range(10, 11) if heart else L.rng.randi_range(8, 10)) * T
	var x: float = L.cx
	var y: float = L.cy
	L._floor(c, x, y, w)
	note_gap(c, "plain", gap, 0)
	L._add_checkpoint(c, Vector2(x + 2.5 * T, y))
	if p.get("reward", false):
		coin_arc(c, x0, y0, x + T, y, 4, 2.6 * T)
		for i in 4:
			L._add_pickup(c, "coin", Vector2(x + 4.5 * T + float(i) * 0.9 * T, y - 22.0))
	if heart:
		# escada opcional de 2 lajes até um coração
		L._slab(c, x + 5.5 * T, y - 2.5 * T, 2.0 * T)
		L._slab(c, x + 8.0 * T, y - 5.0 * T, 2.0 * T)
		L._add_pickup(c, "coin", Vector2(x + 6.0 * T, y - 2.5 * T - 18.0))
		L._add_pickup(c, "heart", Vector2(x + 9.0 * T, y - 5.0 * T - 22.0))
	L.cx += w
