extends RefCounted
## core_gate.gd — o NÚCLEO de cada time desenhado no tabuleiro: a arte, a barra
## de vida e o golpe.
## ver docs/notas/rendering__core_gate.md#cabecalho

## preload e não class_name: arquivo novo só entra no cache de classes globais
## depois de uma varredura do editor. Sem tipo, pelo mesmo motivo.
const TUNING = preload("res://tuning/core_gate_tuning.tres")
const CoreHealthBar = preload("res://scripts/rendering/core_health_bar.gd")
const CoreDockAnchor = preload("res://scripts/rendering/core_dock_anchor.gd")
## A plaquinha de ouro/cargas do time, no vão da dock logo abaixo da barra de
## vida (2026-09-08) — ver o cabeçalho de core_status_pip.gd.
const CoreStatusPip = preload("res://scripts/rendering/core_status_pip.gd")

const TEAMS := ["blue", "red"]


## Centro do núcleo daquele time, em mundo.
## ver docs/notas/rendering__core_gate.md#core-world
static func core_world(game: Node2D, team: String) -> Vector2:
	return CoreDockAnchor.core_world(game, team)


# ------------------------------------------------------------------- a arte

## Garante que as duas cenas existam e reflitam o estado da partida. Chamada
## todo quadro pelo _process da camada — barata: só cria na primeira vez, e
## depois é atribuição de position/modulate.
static func sync_nodes(game: Node2D, host: Node2D) -> void:
	if not bool(TUNING.enabled):
		return
	for team in TEAMS:
		var node := _ensure_node(game, host, team)
		if node == null:
			continue
		var life: float = life_ratio(game, team)
		var t: float = pulse_t(game, team)
		# Tremida no golpe, na horizontal — a mesma que o coração do dock faz.
		node.position = _shaken_center(game, team) + Vector2(0.0, float(TUNING.art_sort_bias))
		# Escurece e puxa pro vermelho conforme a vida cai; clareia no instante
		# do golpe, pra o estalo aparecer também na arte e não só no desenho.
		var hurt: Color = Color(TUNING.hurt_tint)
		node.modulate = Color.WHITE.lerp(hurt, 1.0 - life).lerp(Color.WHITE, t * float(TUNING.hit_flash_alpha))


## A arte NÃO mora na camada do núcleo: mora na camada Y-ORDENADA das tropas…
## ver docs/notas/rendering__core_gate.md#art-host
static func _art_host(game: Node2D, host: Node2D) -> Node2D:
	var ysorted := game.get("troop_body_layer") as Node2D
	return ysorted if ysorted != null else host


## O nó devolvido é um INVÓLUCRO vazio, não a arte: y-sort ordena pela posição do NÓ…
## ver docs/notas/rendering__core_gate.md#ensure-node
static func _ensure_node(game: Node2D, host: Node2D, team: String) -> Node2D:
	var parent := _art_host(game, host)
	var wrap_name := "CoreArt_%s" % team
	# NÚCLEO DUPLICADO (2026-09-13, bug do usuário: "um fica cravado na dock,
	# parece que tá instanciado na dock"). _art_host muda de resposta entre o
	# primeiro quadro e os seguintes: enquanto `troop_body_layer` ainda é null
	# o invólucro nasce no `host`, e quando a camada Y-ordenada aparece nasce
	# OUTRO lá. O primeiro fica órfão — ninguém mais o reposiciona, então ele
	# congela no lugar onde nasceu (o vão da dock, ver CoreDockAnchor) e a
	# barra de vida segue só o de verdade. Some com ele antes de procurar.
	if host != parent:
		var stray := host.get_node_or_null(wrap_name)
		if stray != null:
			host.remove_child(stray)
			stray.queue_free()
	var found := parent.get_node_or_null(wrap_name) as Node2D
	if found != null:
		# O bias é editável em tempo de execução pelo Inspector, então o filho
		# se reposiciona todo quadro em vez de só no nascimento.
		for child in found.get_children():
			(child as Node2D).position = Vector2(0.0, -float(TUNING.art_sort_bias))
		return found
	var packed: PackedScene = _skinned_scene(team)
	if packed == null:
		return null
	var node := packed.instantiate() as Node2D
	if node == null:
		return null
	var wrap := Node2D.new()
	wrap.name = wrap_name
	# z_index 0 RELATIVO dentro da camada Y-ordenada, igual ao corpo de tropa…
	# ver docs/notas/rendering__core_gate.md#bloco-5
	wrap.z_index = int(TUNING.art_z_index)
	wrap.z_as_relative = true
	wrap.position = core_world(game, team)
	node.position = Vector2(0.0, -float(TUNING.art_sort_bias))
	node.scale = Vector2.ONE * float(TUNING.art_scale)
	# Barra de vida ANTES da arte na fila de filhos = desenhada atrás dela.
	var bar := Node2D.new()
	bar.set_script(load("res://scripts/rendering/core_health_bar_behind.gd"))
	bar.name = "HealthBarBehind"
	bar.set("game", game)
	bar.set("team", team)
	bar.position = node.position
	wrap.add_child(bar)
	wrap.add_child(node)
	parent.add_child(wrap)
	return wrap


# ------------------------------------------------------------ leitura do estado

static func life_ratio(game: Node2D, team: String) -> float:
	var hp: int = int(game.blue_core if team == "blue" else game.red_core)
	return clampf(float(hp) / maxf(float(game.CORE_MAX_HP), 1.0), 0.0, 1.0)

static func pulse_left(game: Node2D, team: String) -> float:
	return float(game.blue_core_pulse_left if team == "blue" else game.red_core_pulse_left)

## 1 no instante do golpe, 0 quando o pulso acaba. É o relógio de todo o efeito
## de impacto — nenhum estado próprio precisou nascer pra isso.
static func pulse_t(game: Node2D, team: String) -> float:
	var left: float = pulse_left(game, team)
	if left <= 0.0:
		return 0.0
	return clampf(left / float(game.CORE_PULSE_DURATION), 0.0, 1.0)


# ---------------------------------------------------------------- o desenho

## Centro já com a tremida do golpe.
## ver docs/notas/rendering__core_gate.md#shaken-center
static func _shaken_center(game: Node2D, team: String) -> Vector2:
	if _hit_came_from_lane(game, team):
		return core_world(game, team)
	var t: float = pulse_t(game, team)
	return core_world(game, team) + Vector2(sin(pulse_left(game, team) * 90.0) * float(TUNING.hit_shake) * t, 0.0)


## O pulso ATUAL foi um golpe pela faixa de virada (portal), não pelo campo?
static func _hit_came_from_lane(game: Node2D, team: String) -> bool:
	var v: float = float(game.get("%s_core_pulse_via_lane" % team))
	if v <= 0.0:
		return false
	var lane = game.comeback_lane_system
	return lane != null and lane.active


## Onde encenar o impacto (clarão/lascas/"-N") deste golpe: SEMPRE o próprio
## núcleo. Até 2026-09-13 um golpe pela faixa era encenado na célula do PORTAL
## daquele time — o portal saiu junto com o segundo núcleo (ver
## TroopRunnerRoute), e agora o corredor termina a rota no núcleo de verdade.
static func _impact_center(game: Node2D, team: String) -> Vector2:
	return _shaken_center(game, team)


# ------------------------------------------------------- o alto (vida/golpe)

static func draw_all(game: Node2D, canvas: CanvasItem) -> void:
	if not bool(TUNING.enabled):
		return
	for team in TEAMS:
		_draw_core(game, canvas, str(team))


static func _draw_core(game: Node2D, canvas: CanvasItem, team: String) -> void:
	var life: float = life_ratio(game, team)
	var t: float = pulse_t(game, team)
	var color: Color = game.BLUE if team == "blue" else game.RED
	var center: Vector2 = _shaken_center(game, team)
	var radius: float = float(TUNING.core_radius)

	var amount: int = int(game.blue_core_hit_amount if team == "blue" else game.red_core_hit_amount)
	# `ghost` é a vida de ANTES da pancada, reconstruída do próprio dano: a
	# barra não guarda estado nenhum, e por isso o cliente online — que preenche
	# *_core_hit_amount pela queda que ele mesmo observa — herda o efeito.
	var ghost: float = clampf(life + float(amount) / maxf(float(game.CORE_MAX_HP), 1.0), 0.0, 1.0)
	if not bool(TUNING.bar_behind_art):
		CoreHealthBar.draw(canvas, TUNING, center, life, ghost, t, color)
	# A plaquinha desce da mesma `center` TREMIDA que a barra: arte, barra e
	# plaquinha formam uma coluna só e sacodem juntas na pancada.
	CoreStatusPip.draw(game, canvas, TUNING, team, center, color)

	if t > 0.0:
		# O "-N" sai pro lado DO CAMPO (ver TUNING.hit_side_offset): o azul mora na borda…
		# ver docs/notas/rendering__core_gate.md#bloco-7
		_draw_impact(canvas, _impact_center(game, team), radius, t, amount, 1.0 if team == "blue" else -1.0)


## Hash de seno no lugar de um RandomNumberGenerator: isto roda todo quadro, pros dois…
## ver docs/notas/rendering__core_gate.md#noise
static func _noise(i: int, k: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(k) * 78.233) * 43758.5453, 1.0)


## Clarão + lascas + "-N", tudo cravado no `t` do pulso.
static func _draw_impact(canvas: CanvasItem, center: Vector2, radius: float, t: float, amount: int, side: float) -> void:
	# Estalo branco: some com t² pra ser um flash, não um piscar lento.
	var flash: float = float(TUNING.hit_flash_alpha) * t * t
	if flash > 0.0:
		canvas.draw_circle(center, radius * 0.9, Color(1.0, 0.96, 0.88, flash))

	# Lascas abrindo em leque e caindo conforme o pulso passa.
	var shards: int = maxi(int(TUNING.shard_count), 0)
	var spread: float = float(TUNING.shard_spread)
	var size: float = float(TUNING.shard_size)
	var travel: float = 1.0 - t
	for i in shards:
		var ang: float = lerpf(0.0, TAU, _noise(i, 6))
		var dist: float = spread * lerpf(0.45, 1.0, _noise(i, 7)) * travel
		var pos: Vector2 = center + Vector2(cos(ang), sin(ang)) * dist + Vector2(0.0, travel * travel * 14.0)
		canvas.draw_rect(Rect2(pos, Vector2(size, size)), Color(0.85, 0.80, 0.90, t), true)

	# O "-N". Fonte grande de propósito: os avisos flutuantes do jogo usam 6…
	# ver docs/notas/rendering__core_gate.md#bloco-9
	if not bool(TUNING.show_hit_amount) or amount <= 0:
		return
	var font := ThemeDB.fallback_font
	var fsize: int = int(TUNING.hit_font_size)
	var text := "-%d" % amount
	var metrics: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	var rise: float = float(TUNING.hit_rise) * (1.0 - t)
	# AO LADO do núcleo, subindo (ver TUNING.hit_side_offset pro porquê de não
	# ser mais em cima dele). Nasce na altura do próprio núcleo — o golpe
	# acontece ALI, e sair de mais alto faria o número parecer de outra coisa.
	var pos := Vector2(
		center.x + side * float(TUNING.hit_side_offset) - metrics.x * 0.5,
		center.y + metrics.y * 0.3 - rise)
	var tint: Color = Color(TUNING.hit_amount_color)
	tint.a = clampf(t * 1.6, 0.0, 1.0)
	canvas.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 7, Color(0.05, 0.03, 0.07, tint.a))
	canvas.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, tint)


## A cena do núcleo daquele time: a SKIN equipada (janela SKINS > NÚCLEO, ver
## CoreSkinCatalog) quando o time é o do jogador local, senão a padrão do
## herói. Cosmético local, como a skin de torre: o rival vê o padrão.
static func _skinned_scene(team: String) -> PackedScene:
	var hero_id := _hero_of(team)
	if _is_local_team(team):
		var skin_path := CoreSkinCatalog.equipped_scene_path(hero_id)
		if skin_path != "" and ResourceLoader.exists(skin_path):
			var packed := load(skin_path) as PackedScene
			if packed != null:
				return packed
	return TUNING.scene_for(hero_id, team)

static func _is_local_team(team: String) -> bool:
	var local_is_red: bool = MatchConfig.online_active and MatchConfig.online_local_team == "red"
	return (team == "blue") != local_is_red

## Herói dono do núcleo daquele time. `player_hero` é o AZUL nos DOIS aparelhos
## (o cliente recebe o do host no payload) — a troca que existia aqui invertia
## os núcleos no cliente. ver docs/notas/rendering__core_gate.md#hero-of
static func _hero_of(team: String) -> String:
	return str(MatchConfig.player_hero if team == "blue" else MatchConfig.ai_hero)
