extends RefCounted
class_name EventGrab
## event_grab.gd — A COMEMORAÇÃO DE CONQUISTA DE EVENTO (2026-09-05).
## ver docs/notas/events__event_grab.md#cabecalho

const TUNING: EventGrabTuning = preload("res://tuning/event_grab_tuning.tres")

var game: Node2D

func _init(match_node: Node2D) -> void:
	game = match_node

## Chave curta do prêmio pra escolher a arte na cena (ver
## EventGrabCelebration.NODE_FOR_KEY) e pra viajar no retrato.
static func prize_key(prize: Dictionary) -> String:
	if BlackoutShield.is_shield(prize):
		return "blackout"
	if prize.has("attribute"):
		return str(prize.get("attribute", {}).get("attr", ""))
	if prize.has("gold"):
		return "gold"
	if prize.has("wave_count"):
		return "wave"
	if prize.has("tower_level"):
		return "tower_%d" % int(prize.get("tower_level", 1))
	return str(prize.get("id", ""))

## Começa a comemoração. Chamado por map_event_system.tick quando o herói
## vencedor está adjacente à célula e não há outro congelamento de pé.
func begin(team: String, cell: Vector2i, prize: Dictionary) -> void:
	if MemProbe.is_enabled():
		MemProbe.mark("evento recompensa aplicada: %s / turno %d" % [prize_key(prize), int(game.beat)])
	AudioManager.play_event_grab()
	# O PRÊMIO SAI PRIMEIRO, e a ordem importa: _grant_apply zera game.event_grab (ele…
	# ver docs/notas/events__event_grab.md#bloco-2
	game.map_event_system._grant_apply(team, prize, cell)
	game.event_grab = {
		"team": team,
		"cell": cell,
		"prize_key": prize_key(prize),
		# A VIRADA em que a festa começou.
		# ver docs/notas/events__event_grab.md#bloco-3
		"beat": int(game.beat),
	}
	_step_out_of_the_lane(team)


## O P2 DESCE PRA COMEMORAR (2026-09-08, pedido do usuário: "quando o P2 ganhar o…
## ver docs/notas/events__event_grab.md#step-out-of-the-lane
func _step_out_of_the_lane(team: String) -> void:
	if team != "red":
		return
	# Herói com caminho ainda pendente: não atropela o que ele já estava fazendo.
	if not game.red_path.is_empty():
		return
	var target: Vector2i = game.red_cell + Vector2i(0, 2)
	if not game._valid_cell(target) or game.towers.has(target) or game.tower_footprint_owner.has(target):
		# Duas fileiras não cabem (torre no caminho, borda do tabuleiro): tenta
		# uma. Se nem isso, ele fica onde está — festa na lane é melhor que
		# herói dentro de uma torre.
		target = game.red_cell + Vector2i(0, 1)
		if not game._valid_cell(target) or game.towers.has(target) or game.tower_footprint_owner.has(target):
			return
	game.red_path = game._manhattan_path(game.red_cell, target)

# ─────────────────────────── DESENHO / VISUAL ─────────────────────────── Estático…
# ver docs/notas/events__event_grab.md#is-celebrating

static func is_celebrating(match_node: Node2D, team: String) -> bool:
	var grab: Dictionary = match_node.event_grab
	if grab.is_empty() or str(grab.get("team", "")) != team:
		return false
	# A FESTA ACABA COM A VIRADA — mesma regra da comemoração do blefe (ver
	# HeroStun.celebrating). Ele dança o resto do turno que acabou de ganhar e
	# volta pra base na janela seguinte, junto com quem construiu torre.
	return int(match_node.beat) == int(grab.get("beat", -1))


## O herói deste time está A CAMINHO de um evento que ele JÁ VENCEU (a decisão sai por…
## ver docs/notas/events__event_grab.md#is-claiming
static func is_claiming(match_node: Node2D, team: String) -> bool:
	if match_node.map_event.is_empty():
		return false
	return str(match_node.map_event.get("won_by", "")) == team


## Relógio da dança, em segundos. É de PAREDE e puramente local: nada aqui
## decide jogo (só quadro de sprite e quique), e a fase de decisão congela o
## relógio do mundo — uma dança travada num quadro só seria pior que nenhuma.
static func _dance_seconds(match_node: Node2D) -> float:
	return float(Time.get_ticks_msec()) / 1000.0 + float(int(match_node.beat)) * 0.0


## A animação da dança: o sheet de VITÓRIA do herói quando ele tem um (é a mesma…
## ver docs/notas/events__event_grab.md#victory-animation
static func victory_animation(match_node: Node2D, character_type: String) -> String:
	var art: Dictionary = match_node.HERO_AVATAR_ART.get(character_type, {})
	return "victory" if art.has("victory") else "attack"


## Quadro do ciclo da pose de vitória, em laço. Sem começo e sem fim: a dança
## roda a virada inteira (ver is_celebrating).
static func pose_frame(match_node: Node2D, frame_count: int) -> int:
	if frame_count <= 0:
		return 0
	var fps := float(match_node.SPRITE_FPS) * maxf(TUNING.victory_anim_speed, 0.01)
	return int(posmod(floor(_dance_seconds(match_node) * fps), float(frame_count)))


## O quique da dança: agora é um laço constante (era um decaimento ao longo do
## congelamento de 2s, que não existe mais). Meia amplitude do pulo antigo —
## isto fica na tela por um turno inteiro, não por dois segundos.
static func hero_hop_offset(match_node: Node2D) -> Vector2:
	var t: float = _dance_seconds(match_node) * TUNING.hop_count
	return Vector2(0.0, -TUNING.hop_height * 0.5 * absf(sin(t * PI)))


## Escala do herói dançando: o mesmo squash de antes, só que no ritmo do laço.
static func hero_scale(match_node: Node2D) -> Vector2:
	var t: float = _dance_seconds(match_node) * TUNING.hop_count
	var ground: float = 1.0 - absf(sin(t * PI))
	var squash: float = TUNING.hop_squash * 0.5 * ground
	return Vector2(1.0 + squash, 1.0 - squash)


## A ARTE DO PRÊMIO ACIMA DA CABEÇA SAIU (2026-09-07, 3ª passada): "abandona a ideia…
## ver docs/notas/events__event_grab.md#sync-visuals
static func sync_visuals(match_node: Node2D) -> void:
	# Nó de uma partida anterior a esta mudança (ou de um save/cena recarregada):
	# solta e esquece.
	if match_node.event_grab_node != null:
		match_node.event_grab_node.queue_free()
		match_node.event_grab_node = null
	var grab: Dictionary = match_node.event_grab
	if grab.is_empty():
		return
	# FESTA VENCIDA: a virada passou (ver is_celebrating) — o estado morre aqui,
	# nos dois lados. É o que solta o herói pra voltar pra base na janela
	# seguinte (HeroHomecoming.tick).
	if int(match_node.beat) != int(grab.get("beat", -1)):
		match_node.event_grab = {}


## O ANEL DE CHOQUE saiu em 2026-09-07 junto com o resto dos círculos do tabuleiro (o…
## ver docs/notas/events__event_grab.md#bloco-9
