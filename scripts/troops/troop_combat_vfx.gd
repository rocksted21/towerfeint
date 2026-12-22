extends RefCounted
class_name TroopCombatVfx

## troop_combat_vfx.gd — VFX puros de golpe/status tirados de troop_combat.gd
## no split de 2026-08-31 (o arquivo tinha passado de 2900 linhas). Cada
## função aqui só INSTANCIA a cena de um efeito e faz add_child — nenhuma
## decide dano, alvo, status ou morte. troop_combat.gd guarda um repasse de
## 1 linha pra cada uma, então todo chamador (interno e o `combat._spawn_*`
## ver docs/notas/troops__troop_combat_vfx.md#cabecalho

var game: Node2D
const RAM_IMPACT_SCRIPT := preload("res://scripts/effects/ram_impact.gd")
const ECO_GUERRA_GHOST_SCRIPT := preload("res://scripts/effects/eco_guerra_ghost.gd")
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")

func _init(match_node: Node2D) -> void:
	game = match_node


## Marca de X do golpe de combo do Gnoll (ver COMBO_FINISHER_DAMAGE_MULT e…
## ver docs/notas/troops__troop_combat_vfx.md#spawn-x-slash-effect
func _spawn_x_slash_effect(world_position: Vector2) -> void:
	var effect := game.X_SLASH_EFFECT_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	# O root não desenha nada (só os dois CPUParticles2D filhos, que já têm
	# z_as_relative=false com o z_index real na própria XSlashEffect.tscn,
	# pensado pra ficar NA FRENTE do corpo da tropa) — isto aqui é só pra
	# não deixar o root com o z_index de edição (100) parado no nó.
	effect.z_index = 0
	game.add_child(effect)

## Respingo do Zumbi (ver VOMIT_SPLASH_EFFECT_SCENE) — nasce em cima do
## alvo, `direction_x` decide pra que lado o leque abre. Se autodestrói
## sozinho.
func _spawn_vomit_splash_effect(world_position: Vector2, direction_x: float) -> void:
	var effect := game.VOMIT_SPLASH_EFFECT_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.direction_x = direction_x
	effect.position = world_position
	effect.z_index = 1
	game.add_child(effect)

## Mancha da mordida do Fantasma (ver GROUND_BITE_EFFECT_SCENE) — nasce em
## cima do alvo. Se autodestrói sozinha.
func _spawn_ground_bite_effect(world_position: Vector2) -> void:
	var effect := game.GROUND_BITE_EFFECT_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	effect.z_index = 0
	game.add_child(effect)

## Pulso de cura (verde = LIFESTEAL_HEAL_EFFECT_SCENE de sempre, vermelho/
## roxo = VAMPIRE_DRAIN_HEAL_EFFECT_SCENE pro Vampiro, ver _apply_lifesteal)
## — nasce em cima de quem curou. Se autodestrói sozinho.
func _spawn_lifesteal_heal_effect(world_position: Vector2, effect_scene: PackedScene = null) -> void:
	var scene: PackedScene = effect_scene if effect_scene != null else game.LIFESTEAL_HEAL_EFFECT_SCENE
	var effect := scene.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	game.add_child(effect)

## Fumacinha do pulo pra trás do Diabrete (ver _apply_shot_recoil) — nasce
## no pé dele, no lugar de ONDE ELE SAIU, e se autodestrói sozinha (ver
## imp_burst.gd).
func _spawn_imp_recoil_puff(world_position: Vector2) -> void:
	var effect := game.IMP_RECOIL_PUFF_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	game.add_child(effect)


func _spawn_ram_impact(world_position: Vector2) -> void:
	var effect := Node2D.new()
	effect.set_script(RAM_IMPACT_SCRIPT)
	effect.position = world_position
	game.add_child(effect)


func _spawn_eco_guerra_hologram(echo: Dictionary, on_presented: Callable = Callable(), cast_delay: float = 0.0, hold_after_attack: float = 0.0) -> void:
	var scene: PackedScene = game.troop_body_scene(str(echo.get("type", "")))
	if scene == null:
		return
	var body := scene.instantiate() as Node2D
	if body == null:
		return
	var ghost := Node2D.new()
	ghost.name = "EcoGuerraGhost"
	ghost.z_as_relative = false
	ghost.z_index = 2
	ghost.set_script(ECO_GUERRA_GHOST_SCRIPT)
	game.troop_body_layer.add_child(ghost)
	ghost.add_child(body)
	echo["visual_nodes"] = [body]
	game.troop_system._update_troop_visual_node(body, echo)
	var attack_duration: float = game.troop_system._animation_duration(str(echo.get("type", "")), "attack")
	attack_duration /= maxf(game.troop_system._troop_attack_anim_speed(echo), 0.01)
	ghost.start(body, attack_duration, game, echo, on_presented, cast_delay, hold_after_attack)
	if game.net_match != null and game.net_match.is_host():
		game.net_match.record_war_echo(echo, cast_delay, hold_after_attack)

## Fogo da ponta do tridente do Demônio (ver DEMON_FIRE_EFFECT_SCENE) — nasce no…
## ver docs/notas/troops__troop_combat_vfx.md#spawn-demon-fire-effect
func _spawn_demon_fire_effect(world_position: Vector2, direction_x: float, level: int) -> void:
	var effect := game.DEMON_FIRE_EFFECT_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.direction_x = direction_x
	effect.level = level
	# A ponta do tridente fica à frente do corpo e um pouco abaixo do centro
	# (ver a estocada no 6º frame de attack_side_lvl*) — sem este empurrão o
	# fogo saía do umbigo do Demônio.
	effect.position = world_position + Vector2(game.DEMON_TRIDENT_TIP_OFFSET.x * direction_x, game.DEMON_TRIDENT_TIP_OFFSET.y)
	effect.z_index = 1
	game.add_child(effect)

## Estouro visual da bola de fogo do Beholder Infernal (ver…
## ver docs/notas/troops__troop_combat_vfx.md#spawn-beholder-fireball-burst
func _spawn_beholder_fireball_burst(world_position: Vector2) -> void:
	var effect := game.BEHOLDER_FIREBALL_BURST_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(effect)
	game.add_child(effect)

## Fogo do golpe de Ossos Amaldiçoados no instante do impacto (ver
## "hit_flame" "light" em troop_registry.gd, SKELETON_HIT_FLAME_SCENE) —
## nasce em cima do alvo. Se autodestrói sozinho.
func _spawn_skeleton_hit_flame(world_position: Vector2) -> void:
	var effect := game.SKELETON_HIT_FLAME_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	game.add_child(effect)


## Fogo do golpe do Demônio no instante do impacto (ver "hit_flame" "heavy" em…
## ver docs/notas/troops__troop_combat_vfx.md#spawn-demon-hit-flame
func _spawn_demon_hit_flame(world_position: Vector2, direction_x: float) -> void:
	var effect := game.DEMON_HIT_FLAME_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.direction_x = direction_x
	effect.position = world_position
	game.add_child(effect)


## Reunindo Chamas — instancia LICH_CAST_GATHER_SCENE como FILHO do corpo visual do…
## ver docs/notas/troops__troop_combat_vfx.md#spawn-lich-cast-gather
func _spawn_lich_cast_gather(troop: Dictionary, duration: float) -> void:
	var visual_nodes: Array = troop.get("visual_nodes", [])
	if visual_nodes.is_empty() or not is_instance_valid(visual_nodes[0]):
		return
	var body: Node2D = visual_nodes[0]
	var gather := game.LICH_CAST_GATHER_SCENE.instantiate() as Node2D
	if gather == null:
		return
	# "duration" precisa ser setado ANTES do add_child — o script lê no
	# _ready() (mesma convenção de "direction_x" em gamma_wave_effect.gd).
	gather.set("duration", duration)
	body.add_child(gather)


## Agenda o aparecimento em alpha de uma peça do altar do Grimório (Pentagrama/Mesa)…
## ver docs/notas/troops__troop_combat_vfx.md#fade-in-lich-altar-piece
func _fade_in_lich_altar_piece(troop: Dictionary, node_name: String, start_delay: float, fade_duration: float) -> void:
	var start_tween := game.create_tween()
	start_tween.tween_interval(start_delay)
	start_tween.tween_callback(_begin_lich_altar_piece_fade.bind(troop, node_name, fade_duration))

func _begin_lich_altar_piece_fade(troop: Dictionary, node_name: String, fade_duration: float) -> void:
	var visual_nodes: Array = troop.get("visual_nodes", [])
	if visual_nodes.is_empty() or not is_instance_valid(visual_nodes[0]):
		return
	var body: Node2D = visual_nodes[0]
	var piece := body.get_node_or_null(node_name) as CanvasItem
	if piece == null:
		return
	piece.visible = true
	piece.modulate.a = 0.0
	var fade_tween := game.create_tween()
	fade_tween.tween_property(piece, "modulate:a", 1.0, fade_duration)
