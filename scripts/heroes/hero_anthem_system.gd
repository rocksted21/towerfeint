extends RefCounted
class_name HeroAnthemSystem
## hero_anthem_system.gd — o HINO (pedido do usuário 2026-09-02): "fiz as
## músicas dos 4 heróis, o nome deles repete em vocal — quero que o time
## RIVAL ouça o nome do herói tocando"). Castável na célula do evento central
## (mesma âncora da Relíquia/Célula de Atributo, ver MapEventSystem.event_
## cell) — ROUBA a trilha de fundo da partida inteira pro hino do herói, e a
## ver docs/notas/heroes__hero_anthem_system.md#cabecalho
var game: Node2D

## DUPLA NA CÉLULA DO EVENTO (reescrito — pedido do usuário: "eu só queria tunar o…
## ver docs/notas/heroes__hero_anthem_system.md#dance-scene
const DANCE_SCENE := preload("res://scenes/NPCs/tocando.tscn")
## Números (turnos de dança, balanço do herói, posição da dupla) num Resource
## editável pelo Inspector — regra do projeto, ver [[feedback_tunable_via_inspector]].
const TUNING: HeroAnthemTuning = preload("res://tuning/hero_anthem_tuning.tres")

## Turno (game.beat) em que a dupla foi plantada — ver on_beat_start abaixo.
## A dupla fica só o turno da chegada e some sozinha no INÍCIO do próximo (a
## trilha em si continua tocando — só os NPCs no tabuleiro têm prazo curto).
var _band_spawn_beat := -1

func _init(match_node: Node2D) -> void:
	game = match_node

## Célula-alvo da ordem: a própria Relíquia.
## ver docs/notas/heroes__hero_anthem_system.md#target-cell
func target_cell() -> Vector2i:
	return game.map_event_system.event_cell()

## Chamado quando o ritual de hino COMPLETA.
## ver docs/notas/heroes__hero_anthem_system.md#claim
func claim(team: String) -> void:
	var hero_id := str(MatchConfig.player_hero) if team == "blue" else str(MatchConfig.ai_hero)
	var index := MatchConfig.player_anthem_index if team == "blue" else 0
	var track_name := HeroAnthems.track_for(hero_id, index)
	if track_name.is_empty():
		return
	# TIMESTOP antes de trocar de disco (pedido do usuário 2026-09-02)…
	# ver docs/notas/heroes__hero_anthem_system.md#bloco-5
	AudioManager.play_ui("TimeStop")
	MusicManager.play_hero_anthem(track_name)
	var hero_name := HeroAnthems.hero_name_of(hero_id)
	game.status = "%s tomou a trilha: %s no ar." % [game._team_name(team), hero_name]
	_announce(hero_name, game.BLUE if team == "blue" else game.RED)
	# Estado replicável (padrão de game.event_grab — ver CLAUDE.md item 1): o host…
	# ver docs/notas/heroes__hero_anthem_system.md#bloco-6
	game.anthem_dance_band = {"cell": target_cell(), "beat": game.beat}
	_band_spawn_beat = game.beat
	sync_band()

## Cria / segue / libera o nó da dupla de tocando.tscn a partir de…
## ver docs/notas/heroes__hero_anthem_system.md#sync-band
func sync_band() -> void:
	var band: Dictionary = game.anthem_dance_band
	if band.is_empty():
		if game.anthem_dance_band_node != null and is_instance_valid(game.anthem_dance_band_node):
			game.anthem_dance_band_node.queue_free()
		game.anthem_dance_band_node = null
		return
	if game.anthem_dance_band_node == null or not is_instance_valid(game.anthem_dance_band_node):
		game.anthem_dance_band_node = _build_band_node()
		game.add_child(game.anthem_dance_band_node)
	var cell: Vector2i = band.get("cell", game.map_event_system.event_cell())
	game.anthem_dance_band_node.position = game._cell_to_pos(cell)

## Instancia tocando.tscn SEM os TileMapLayer de chão de taverna e reposiciona
## a dupla em torno da origem (o pai leva a posição da célula em sync_band).
func _build_band_node() -> Node2D:
	var node := DANCE_SCENE.instantiate() as Node2D
	for junk_name in ["Taverna", "Taverna2"]:
		var junk := node.get_node_or_null(NodePath(junk_name))
		if junk != null:
			junk.queue_free()
	node.z_index = TUNING.npc_z_index
	_place_band_member(node, "guitarrista", TUNING.guitarrista_offset)
	_place_band_member(node, "jacare", TUNING.dancer_offset)
	return node

func _place_band_member(root: Node2D, member_name: String, offset: Vector2) -> void:
	var member := root.get_node_or_null(NodePath(member_name)) as Node2D
	if member == null:
		return
	member.position = offset
	member.scale = Vector2.ONE * TUNING.npc_scale
	member.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	member.z_index = TUNING.npc_z_index
	if member is AnimatedSprite2D:
		(member as AnimatedSprite2D).play("default")

## Chamado por game._start_beat a cada virada nova — derruba a dupla assim que o turno…
## ver docs/notas/heroes__hero_anthem_system.md#on-beat-start
func on_beat_start() -> void:
	if game.anthem_dance_band.is_empty():
		return
	if game.beat > _band_spawn_beat:
		game.anthem_dance_band = {}
		sync_band()

## Turnos que o herói fica preso dançando depois de CHEGAR na célula (ver
## RitualSystem._advance_projects). 1 = "o turno todo" ao pé da letra.
func hold_beats() -> int:
	return maxi(int(TUNING.hold_beats), 1)

## O herói deste time está PLANTADO na célula do evento cantando o hino (chegou e está…
## ver docs/notas/heroes__hero_anthem_system.md#is-dancing
func is_dancing(team: String) -> bool:
	if game.ritual_system == null:
		return false
	var project: Dictionary = game.ritual_system._project(team)
	if str(project.get("type", "")) != "hero_anthem":
		return false
	return game.ritual_system._hero_near(team, project.get("target", Vector2i.ZERO), str(project.get("slot", "")))

## A dupla de `tocando.tscn` está na célula do evento? Enquanto sim, o emote
## continua no palco e ações de INTERROMPER ficam suspensas para os dois lados.
func dance_band_active() -> bool:
	return not game.anthem_dance_band.is_empty()

## Balanço em Y do herói enquanto dança (o mundo está RODANDO aqui — usa
## game.animation_clock, não relógio de parede como EventGrab).
func dance_bob_offset() -> Vector2:
	return Vector2(0.0, -absf(sin(game.animation_clock * TAU * maxf(TUNING.dance_bob_speed, 0.01))) * TUNING.dance_bob_height)

func dance_anim_speed() -> float:
	return maxf(TUNING.dance_anim_speed, 0.01)

## O nome do herói estourando no centro da tela — mesmo efeito visual do leque de…
## ver docs/notas/heroes__hero_anthem_system.md#announce
func _announce(hero_name: String, color: Color) -> void:
	var target_h := 84.0
	var word := PixelWordFont.build(hero_name, color, target_h)
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word.anchor_left = 0.5
	word.anchor_right = 0.5
	word.anchor_top = 0.5
	word.anchor_bottom = 0.5
	word.offset_left = -word.size.x / 2.0
	word.offset_right = word.size.x / 2.0
	word.offset_top = -target_h / 2.0
	word.offset_bottom = target_h / 2.0
	word.pivot_offset = word.size / 2.0
	word.scale = Vector2.ONE * 0.4
	word.modulate = Color(1, 1, 1, 0)
	game.hud.add_child(word)
	var tween := game.create_tween()
	tween.tween_property(word, "scale", Vector2.ONE * 1.15, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(word, "modulate", Color(1, 1, 1, 1), 0.12)
	tween.tween_property(word, "scale", Vector2.ONE, 0.1)
	tween.tween_interval(1.6)
	tween.tween_property(word, "modulate", Color(1, 1, 1, 0), 0.5)
	tween.tween_callback(word.queue_free)
