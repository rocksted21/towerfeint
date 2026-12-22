extends RefCounted
class_name TowerSupport
## tower_support.gd — o suporte das torres melee_base/melee_especial (escudo com ricochete, buff de armadura/arma, rodízio de alvo), tirado de tower_system.gd no split de 2026-08-24
## (o arquivo tinha passado de 2200 linhas, ver REFACTOR_NOTES.md).
## ver docs/notas/towers__tower_support.md#cabecalho
const EffectScenes := preload("res://scripts/data/effect_scenes.gd")
const UIKitScript := preload("res://scripts/ui/kit/ui_kit.gd")
const GameLogo := preload("res://scripts/ui/kit/game_logo.gd")
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const GUARD_TUNING := preload("res://tuning/orc_bastion_guard_tuning.tres")
# Passivas de bônus de ataque/defesa das torres base e elite ficam desligadas
# para teste. Mantemos a lógica pronta para reativar sem refazer o sistema.
const PASSIVE_TOWER_BUFFS_ENABLED := false
var game: Node2D
var core: TowerSystem

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system


func _make_label(label_name: String, position: Vector2, size: Vector2, font_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := UIKitScript.pixel_label("", font_size, color, alignment)
	label.name = label_name
	label.theme = game.ARCANE_THEME
	label.position = position
	label.size = size
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Reaplica depois do Theme: este método é usado por todos os textos do
	# menu de contexto (título, detalhes, buffs e preços).
	label.add_theme_font_override("font", GameLogo.pixel_font())
	label.add_theme_font_size_override("font_size", font_size)
	return label

## Varre recursivamente a cena de uma torre e desarma qualquer Control (ex.:
## ColorRect das torres placeholder) que engoliria clique do mouse antes de
## chegar em _unhandled_input — ver chamada em _sync_tower_node.
func _disable_control_mouse_filter(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_disable_control_mouse_filter(child)

## Escudo (Bastião/melee_base, não-vampiro): depois de bufar o aliado (acima), o MESMO…
## ver docs/notas/towers__tower_support.md#ricochet-max-grid-range
const RICOCHET_MAX_GRID_RANGE := 3.0

func _ricochet_shield_at_enemy(cell: Vector2i, _origin: Vector2, ally_position: Vector2, support_stats: Dictionary) -> void:
	var ricochet_damage := int(support_stats.get("ricochet_damage", 0))
	if ricochet_damage <= 0:
		return
	var owner: String = game.towers.get(cell, "neutral")
	# 2026-08-30: era minf(alcance da torre, cap).
	# ver docs/notas/towers__tower_support.md#ricochet-range
	var ricochet_range: float = RICOCHET_MAX_GRID_RANGE * float(game.CELL)
	var candidates: Array[int] = []
	var enemy_index := -1
	var enemy_distance := INF
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if troop.team == owner or game.troop_system._group_count(troop) <= 0:
			continue
		var distance := ally_position.distance_to(game.troop_system._troop_world_position(troop))
		if distance <= ricochet_range:
			candidates.append(index)
	candidates = core.dmg.prefer_marching(candidates)
	for index in candidates:
		var distance := ally_position.distance_to(game.troop_system._troop_world_position(game.troops[index]))
		if distance < enemy_distance:
			enemy_index = index
			enemy_distance = distance
	if enemy_index < 0:
		return
	var enemy: Dictionary = game.troops[enemy_index]
	# 2026-08-26: o dano do ricochete saia ANTES de o escudo sair do aliado.
	# Agora viaja com ele e entra no pouso (ver `on_arrival` abaixo).
	_fire_shield_projectile(cell, ally_position, game.troop_system._troop_world_position(enemy), false, core._apply_tower_hit.bind(enemy, ricochet_damage, cell), null, enemy)

## Escolhe quem a torre de suporte (melee_base/melee_especial) mira: ordena `indices`…
## ver docs/notas/towers__tower_support.md#pick-round-robin-ally
func _pick_round_robin_ally(cell: Vector2i, indices: Array[int]) -> int:
	if indices.size() == 1:
		return indices[0]
	var sorted_indices := indices.duplicate()
	sorted_indices.sort_custom(func(a: int, b: int) -> bool:
		var pos_a: Vector2 = game.troop_system._troop_world_position(game.troops[a])
		var pos_b: Vector2 = game.troop_system._troop_world_position(game.troops[b])
		if pos_a.y != pos_b.y:
			return pos_a.y < pos_b.y
		return pos_a.x < pos_b.x
	)
	var turn := int(game.tower_support_round_robin.get(cell, 0))
	game.tower_support_round_robin[cell] = turn + 1
	return sorted_indices[turn % sorted_indices.size()]

## Acha (ou cria) a entrada de troop.buffs com este ícone e devolve por
## referência (Dictionary é tipo-referência em GDScript — mexer no retorno já
## mexe no Array original), pra quem chama só precisar setar os campos.
func _apply_armor_buff(troop: Dictionary, stats: Dictionary, source_cell: Vector2i) -> void:
	if not PASSIVE_TOWER_BUFFS_ENABLED:
		return
	var shield_max := int(stats.get("shield_stacks", 0))
	if shield_max > 0:
		var shield: Dictionary = game.troop_system._troop_buff_entry(troop, "shield")
		# Balanceamento 2026-08-21: reforça até o teto do disparo (igual armor/dano), não…
		# ver docs/notas/towers__tower_support.md#bloco-5
		shield.stacks = maxi(int(shield.get("stacks", 0)), shield_max)
	var reduction := int(stats.get("reduction", 0))
	if reduction > 0:
		# STACK POR TORRE (2026-08-29, pedido do usuário: "vamos fazer estacar sim"): a…
		# ver docs/notas/towers__tower_support.md#armor
		var armor: Dictionary = game.troop_system._troop_buff_entry(troop, "armor")
		var sources: Dictionary = armor.get("sources", {})
		sources[source_cell] = reduction
		armor.sources = sources
		armor.value = _armor_buff_total(sources)

## Combina duas reduções percentuais DENTRO de 100% (multiplicativo): 15 e 15
## viram 28 (1 - 0.85*0.85 = 0.2775, arredondado). Base 100, inteiro — mesmo
## tipo que as tabelas guardam.
static func _stack_reduction(a: int, b: int) -> int:
	return int(round((1.0 - (1.0 - float(a) / 100.0) * (1.0 - float(b) / 100.0)) * 100.0))

## Redução TOTAL de várias torres Bastião — empilha uma "source" de cada vez
## pelo _stack_reduction acima (ver "sources" em _apply_armor_buff). Irmã de
## _weapon_buff_total, mas a defesa combina dentro de 100% em vez de somar.
static func _armor_buff_total(sources: Dictionary) -> int:
	var total := 0
	for source_cell in sources:
		total = _stack_reduction(total, int(sources[source_cell]))
	return total

## melee_especial: bônus percentual de dano e bônus de execução, sem críticos.
## ver docs/notas/towers__tower_support.md#apply-weapon-buff
func _apply_weapon_buff(troop: Dictionary, stats: Dictionary, source_cell: Vector2i, active_weapon: bool = false) -> void:
	# A arma ativa arremessada/equipada pela Elite do Orc continua valendo; o
	# interruptor desliga só o bônus passivo comum da Elite.
	if not PASSIVE_TOWER_BUFFS_ENABLED and not active_weapon:
		return
	var weapon: Dictionary = game.troop_system._troop_buff_entry(troop, "dano")
	var sources: Dictionary = weapon.get("sources", {})
	sources[source_cell] = int(stats.get("damage_bonus", 0))
	weapon.sources = sources
	weapon.value = _weapon_buff_total(sources)
	var source_levels: Dictionary = weapon.get("source_levels", {})
	source_levels[source_cell] = int(stats.get("weapon_level", 1))
	weapon.source_levels = source_levels
	weapon.execute_bonus = maxi(int(weapon.get("execute_bonus", 0)), int(stats.get("execute_bonus", 0)))


func _troop_weapon_source_level(troop: Dictionary, source_cell: Vector2i) -> int:
	for buff in troop.get("buffs", []):
		if str(buff.get("icon", "")) != "dano":
			continue
		var source_levels: Dictionary = buff.get("source_levels", {})
		return int(source_levels.get(source_cell, 0))
	return 0

## Soma das contribuições de cada torre de força (ver "sources" acima) — o
## número que vira weapon.value e que _troop_attack soma no ataque base.
static func _weapon_buff_total(sources: Dictionary) -> int:
	var total := 0
	for source_cell in sources:
		total += int(sources[source_cell])
	return total

## Escudo do Bastião/melee_base (não-vampiro) — mesmo projétil nas duas pernas do…
## ver docs/notas/towers__tower_support.md#fire-shield-projectile
func _fire_shield_projectile(cell: Vector2i, source_position: Vector2, target_position: Vector2, play_shot_sound: bool, on_arrival: Callable = Callable(), scene_override: PackedScene = null, target_troop: Dictionary = {}, on_landed_visual: Callable = Callable()) -> void:
	var tower_node := game.tower_nodes.get(cell) as Node2D
	# Sem escudo pra voar (torre sem nó, sem cena, ou cena que falhou), o `on_arrival`…
	# ver docs/notas/towers__tower_support.md#bloco-9
	if tower_node == null or not tower_node.has_method("get_projectile_scene"):
		core._resolve_projectile_hit(on_arrival)
		return
	var tower_level := core._tower_level(cell)
	var projectile_scene: PackedScene = scene_override
	if projectile_scene == null:
		projectile_scene = tower_node.call("get_projectile_scene", tower_level) as PackedScene
	if projectile_scene == null:
		core._resolve_projectile_hit(on_arrival)
		return
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_audio_id := str(tower_node.get("tower_audio_id"))
	if play_shot_sound and audio_manager != null and audio_manager.has_method("play_tower_shot"):
		audio_manager.call("play_tower_shot", tower_audio_id, tower_level)
	var projectile := projectile_scene.instantiate() as Node2D
	if projectile == null:
		core._resolve_projectile_hit(on_arrival)
		return
	# Projétil de skin-por-nível (2026-09-02, ver Projectiles/projectile_skin_by_level.gd…
	# ver docs/notas/towers__tower_support.md#bloco-10
	if projectile.has_method("set_skin_level"):
		projectile.call("set_skin_level", tower_level)
	game.add_child(projectile)
	if game.net_match != null:
		var target_net_id := int(target_troop.get("net_id", 0)) if not target_troop.is_empty() else 0
		game.net_match.record_projectile(projectile_scene.resource_path, source_position, target_position, 1, target_net_id)
	projectile.position = source_position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile)
	var distance := source_position.distance_to(target_position)
	var travel_time := clampf(distance / game.SHIELD_PROJECTILE_SPEED, game.SHIELD_PROJECTILE_MIN_TRAVEL_TIME, game.SHIELD_PROJECTILE_MAX_TRAVEL_TIME)
	var spin_direction := 1.0 if randf() < 0.5 else -1.0
	var tween := game.create_tween()
	tween.set_parallel(true)
	# O cliente refaz a trajetória a partir da cena (NetVfxReplay). Calcular o
	# estilo antes do ramo teleguiado garante que o host use a mesma curva quando
	# o escudo persegue uma tropa em movimento.
	var style := TowerProjectileFlight._flight_style_for(projectile, projectile_scene.resource_path)
	var arc_height := float(projectile.get_meta("travel_arc_height", TowerProjectileFlight._style_arc_height(style, distance)))
	var wobble_amplitude := float(projectile.get_meta("travel_wobble_amplitude", TowerProjectileFlight._style_wobble_amplitude(style, distance)))
	var wobble_cycles := float(projectile.get_meta("travel_wobble_cycles", TowerProjectileFlight._style_wobble_cycles(style)))
	if TowerProjectileFlight._should_home(projectile, target_troop, game):
		# O replay online usa t linear; manter o mesmo easing deixa a curva e o
		# acompanhamento do alvo iguais nos dois lados.
		tween.tween_method(TowerProjectileFlight._move_projectile_homing_lively.bind(projectile, source_position, target_position, target_troop, game, arc_height, wobble_amplitude, wobble_cycles, false), 0.0, 1.0, travel_time)
	else:
		# O replay do cliente já usa o estilo associado à cena para animar a curva
		# (NetVfxReplay._replay_projectile). Repete a mesma trajetória no host;
		# a posição é animada separada da rotação para preservar o giro do escudo.
		if style == "straight":
			tween.tween_property(projectile, "position", target_position, travel_time) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		else:
			tween.tween_method(_apply_shield_flight_curve.bind(projectile, source_position, target_position, arc_height, wobble_amplitude, wobble_cycles), 0.0, 1.0, travel_time) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(projectile, "rotation", projectile.rotation + spin_direction * TAU * game.SHIELD_PROJECTILE_SPIN_TURNS, travel_time) \
		.set_trans(Tween.TRANS_LINEAR)
	tween.set_parallel(false)
	tween.tween_callback(func() -> void:
		var impact_position := projectile.position if is_instance_valid(projectile) else target_position
		if not target_troop.is_empty() and game.troop_system._group_count(target_troop) > 0:
			impact_position = game.troop_system._troop_world_position(target_troop)
		_spawn_shield_impact_effect(impact_position)
	)
	var sound_method := "play_tower_impact" if play_shot_sound else "play_tower_ricochet_impact"
	if audio_manager != null and audio_manager.has_method(sound_method):
		tween.tween_callback(Callable(audio_manager, sound_method).bind(tower_audio_id, tower_level))
	if on_arrival.is_valid():
		tween.tween_callback(on_arrival)
	# STAGGER do Bastião do Orc (2026-09-18): quem chamou pode pedir pra segurar…
	# ver docs/notas/towers__tower_support.md#on-landed-visual
	if on_landed_visual.is_valid():
		tween.tween_callback(on_landed_visual.bind(projectile))
	else:
		tween.tween_callback(projectile.queue_free)

## Mesma curva por cena que NetVfxReplay reproduz no cliente, sem alterar o
## giro do escudo que o host anima em paralelo.
func _apply_shield_flight_curve(t: float, projectile: Node2D, source_position: Vector2, target_position: Vector2, arc_height: float, wobble_amplitude: float, wobble_cycles: float) -> void:
	if not is_instance_valid(projectile):
		return
	var offset := target_position - source_position
	var perpendicular := offset.orthogonal().normalized() if not offset.is_zero_approx() else Vector2.ZERO
	projectile.position = TowerProjectileFlight._lively_flight_point(source_position, target_position, perpendicular, t, arc_height, wobble_amplitude, wobble_cycles)

## Altura do arco do arremesso da armadura (pixels) e quantas voltas ela tumba no ar…
## ver docs/notas/towers__tower_support.md#armor-toss-arc-height
const ARMOR_TOSS_ARC_HEIGHT := 18.0
const ARMOR_TOSS_TUMBLE_TURNS := 0.4

## Arremesso do armor do Bastião do Orc (2026-09-02, pedido do usuário: "o projétil da…
## ver docs/notas/towers__tower_support.md#fire-armor-toss-projectile
## `target_troop` (2026-09-17, teleguiado igual ao escudo contra inimigo: a
## bolha tava mirando a posição de quando a torre disparou e errava o aliado
## que já tinha andado) — vazio cai na mira fixa de sempre.
func _fire_armor_toss_projectile(cell: Vector2i, source_position: Vector2, target_position: Vector2, play_shot_sound: bool, on_arrival: Callable = Callable(), scene_override: PackedScene = null, target_troop: Dictionary = {}) -> void:
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if tower_node == null or not tower_node.has_method("get_projectile_scene"):
		core._resolve_projectile_hit(on_arrival)
		return
	var tower_level := core._tower_level(cell)
	var projectile_scene: PackedScene = scene_override
	if projectile_scene == null:
		projectile_scene = tower_node.call("get_projectile_scene", tower_level) as PackedScene
	if projectile_scene == null:
		core._resolve_projectile_hit(on_arrival)
		return
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_audio_id := str(tower_node.get("tower_audio_id"))
	if play_shot_sound and audio_manager != null and audio_manager.has_method("play_tower_shot"):
		audio_manager.call("play_tower_shot", tower_audio_id, tower_level)
	var projectile := projectile_scene.instantiate() as Node2D
	if projectile == null:
		core._resolve_projectile_hit(on_arrival)
		return
	if projectile.has_method("set_skin_level"):
		projectile.call("set_skin_level", tower_level)
	game.add_child(projectile)
	if game.net_match != null:
		game.net_match.record_projectile(projectile_scene.resource_path, source_position, target_position)
	projectile.position = source_position
	# O arco muda só a posição; a peça e o impacto ficam abaixo das tropas
	# durante todo o voo e também no pouso.
	PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile)
	var distance := source_position.distance_to(target_position)
	var travel_time := clampf(distance / game.SHIELD_PROJECTILE_SPEED, game.SHIELD_PROJECTILE_MIN_TRAVEL_TIME, game.SHIELD_PROJECTILE_MAX_TRAVEL_TIME)
	var tumble_direction := 1.0 if randf() < 0.5 else -1.0
	var tween := game.create_tween()
	tween.set_parallel(true)
	if TowerProjectileFlight._should_home(projectile, target_troop, game):
		tween.tween_method(TowerProjectileFlight._move_projectile_homing_lively.bind(projectile, source_position, target_position, target_troop, game, ARMOR_TOSS_ARC_HEIGHT, 0.0, 0.0, false), 0.0, 1.0, travel_time)
	else:
		tween.tween_method(_apply_armor_toss_position.bind(projectile, source_position, target_position), 0.0, 1.0, travel_time)
	tween.tween_property(projectile, "rotation", projectile.rotation + tumble_direction * TAU * ARMOR_TOSS_TUMBLE_TURNS, travel_time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.set_parallel(false)
	tween.tween_callback(func() -> void:
		if is_instance_valid(projectile):
			PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile))
	tween.tween_callback(func() -> void:
		var impact_position := projectile.position if is_instance_valid(projectile) else target_position
		if not target_troop.is_empty() and game.troop_system._group_count(target_troop) > 0:
			impact_position = game.troop_system._troop_world_position(target_troop)
		_spawn_shield_impact_effect(impact_position)
	)
	var sound_method := "play_tower_impact" if play_shot_sound else "play_tower_ricochet_impact"
	if audio_manager != null and audio_manager.has_method(sound_method):
		tween.tween_callback(Callable(audio_manager, sound_method).bind(tower_audio_id, tower_level))
	if on_arrival.is_valid():
		tween.tween_callback(on_arrival)
	tween.tween_callback(projectile.queue_free)

## Posição de uma perna do arremesso no instante "t" (0 a 1): reta entre origem e…
## ver docs/notas/towers__tower_support.md#apply-armor-toss-position
func _apply_armor_toss_position(t: float, projectile: Node2D, source_position: Vector2, target_position: Vector2) -> void:
	if not is_instance_valid(projectile):
		return
	var straight := source_position.lerp(target_position, t)
	var arc_offset := -ARMOR_TOSS_ARC_HEIGHT * sin(t * PI)
	projectile.position = straight + Vector2(0.0, arc_offset)

## Explosão de partículas do escudo pousando (ver _fire_shield_projectile) —
## a cena se autodestrói sozinha (ver shield_impact_effect.gd), quem chama
## não precisa lembrar de dar queue_free().
func _spawn_shield_impact_effect(world_position: Vector2) -> void:
	var scene: PackedScene = game.shield_impact_effect_scene()
	if scene == null:
		return
	var effect := scene.instantiate() as Node2D
	if effect == null:
		return
	# Posição ANTES do add_child: o _ready() da cena (que já dispara o burst, ver…
	# ver docs/notas/towers__tower_support.md#bloco-14
	effect.position = world_position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(effect)
	game.add_child(effect)

## Torre elite do Orc ("Furioso"): equipa/atualiza a espada única do aliado (ver…
## ver docs/notas/towers__tower_support.md#attach-weapon-effect-node
func _attach_weapon_effect_node(troop: Dictionary, source_cell: Vector2i, weapon_level: int) -> bool:
	var visual_nodes: Array = troop.get("visual_nodes", [])
	if visual_nodes.is_empty() or not is_instance_valid(visual_nodes[0]):
		return false
	var body: Node2D = visual_nodes[0]
	var holder := body.get_node_or_null(game.WEAPON_EFFECT_NODE_NAME) as OrcCarriedWeapons
	if holder == null:
		holder = OrcCarriedWeapons.new()
		holder.name = game.WEAPON_EFFECT_NODE_NAME
		body.add_child(holder)
		# Mantém a espada à frente do corpo.
		holder.z_index = 4
	var display_level := maxi(holder.weapon_level(), clampi(weapon_level, 1, 3))
	var display_source := source_cell if weapon_level >= holder.weapon_level() else holder.source_cell()
	var added := holder.equip_weapon(EffectScenes.weapon_buff_scene(display_level - 1), display_source, display_level)
	# O visual é criado pela torre no host; o cliente o reconstrói a partir do retrato.
	# ver docs/notas/towers__tower_support.md#bloco-16
	TroopWeaponRackNet.publish(troop, holder)
	return added


## --- Iconografia de buff da torre -------------------------------------- Regra geral…
## ver docs/notas/towers__tower_support.md#tower-buff-badges
func _tower_buff_badges(cell: Vector2i) -> Array[Dictionary]:
	var badges: Array[Dictionary] = []
	if not PASSIVE_TOWER_BUFFS_ENABLED:
		return badges
	var owner: String = str(game.towers.get(cell, ""))
	if owner != "blue" and owner != "red":
		return badges
	# Torre neutra conquistada é sempre o Altar do Demônio, não vira torre de suporte do…
	# ver docs/notas/towers__tower_support.md#bloco-19
	if game.captured_towers.has(cell):
		return badges
	var slot := core._tower_slot(cell)
	if slot != "melee_base" and slot != "melee_especial":
		return badges
	# Mesmas exceções de sempre (antes moravam no renderer): as duas melee do Infernal…
	# ver docs/notas/towers__tower_support.md#hero
	var hero: String = game._hero_id_for_team(owner)
	if hero == "infernal":
		return badges
	if hero == "vampire" and slot == "melee_base":
		return badges
	# Nenhuma das duas melee do Slime dá nada a aliado (removido 2026-08-28, ver…
	# ver docs/notas/towers__tower_support.md#bloco-21
	if hero == "slime":
		return badges
	var level := core._tower_level(cell)
	# Totem do Orc não dá mais armadura: o selo conta a bolha (ver orc_bastion_guard.gd).
	if hero == "orc" and slot == "melee_base":
		var pct := int(GUARD_TUNING.level_value(GUARD_TUNING.hp_bonus_pct_by_level, level, 0))
		badges.append({"icon": "shield", "amount": pct, "value": "+%d%%" % pct, "total": "+%d%%" % pct, "label": "Vida Bolha"})
		return badges
	if slot == "melee_base":
		var own_stats := _armor_buff_stats(hero, level)
		var shield_total := 0
		# Empilha DENTRO de 100% igual _apply_armor_buff faz na tropa (ver
		# _armor_buff_total) — o selo tem que dizer o mesmo número que o
		# combate aplica.
		var reduction_sources: Dictionary = {}
		for tower_cell in _buff_towers_of(owner, "melee_base"):
			var other_stats := _armor_buff_stats(hero, core._tower_level(tower_cell))
			shield_total = maxi(shield_total, int(other_stats.get("shield_stacks", 0)))
			var other_reduction := int(other_stats.get("reduction", 0))
			if other_reduction > 0:
				reduction_sources[tower_cell] = other_reduction
		var reduction_total := _armor_buff_total(reduction_sources)
		var shield := int(own_stats.get("shield_stacks", 0))
		if shield_total > 0:
			badges.append({"icon": "shield", "amount": shield, "value": str(shield), "total": str(shield_total), "label": "Escudo Aliado"})
		# Célula de atributo (GAME_DESIGN.md §9.2.1, 2026-08-28): soma no TOTAL, não no…
		# ver docs/notas/towers__tower_support.md#bloco-22
		reduction_total = _stack_reduction(reduction_total, game.troop_system._hero_buff_value(owner, "defesa"))
		# Nível 1 não tem redução nenhuma (ver TOWER_SUPPORT_STATS) — o "amount" 0 é o que…
		# ver docs/notas/towers__tower_support.md#reduction
		var reduction := int(own_stats.get("reduction", 0))
		if reduction_total > 0:
			badges.append({"icon": "armor", "amount": reduction, "value": "+%d%%" % reduction, "total": "+%d%%" % reduction_total, "label": "DEF Total"})
		return badges
	var damage_bonus := int(_weapon_buff_stats(cell, hero, level).get("damage_bonus", 0))
	var damage_total := 0
	for tower_cell in _buff_towers_of(owner, "melee_especial"):
		damage_total += int(_weapon_buff_stats(tower_cell, hero, core._tower_level(tower_cell)).get("damage_bonus", 0))
	# Célula de força (mesma lógica do reduction_total acima).
	damage_total += game.troop_system._hero_buff_value(owner, "forca")
	if damage_total > 0:
		badges.append({"icon": "dano", "amount": damage_bonus, "value": "+%d%%" % damage_bonus, "total": "+%d%%" % damage_total, "label": "Dano Total"})
	return badges

## As linhas do menu da torre (ver TowerSystem._add_tower_menu_badges): o total do…
## ver docs/notas/towers__tower_support.md#tower-buff-menu-rows
func _tower_buff_menu_rows(cell: Vector2i) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for badge in _tower_buff_badges(cell):
		if str(badge.get("value", "")) != str(badge.get("total", "")):
			rows.append({"icon": badge.get("icon", "dano"), "text": "%s Desta Torre" % str(badge.get("value", ""))})
		rows.append({"icon": badge.get("icon", "dano"), "text": "%s %s" % [str(badge.get("total", "")), str(badge.get("label", ""))]})
	return rows

## Todas as torres daquele dono naquele slot — a lista que os selos somam.
## ver docs/notas/towers__tower_support.md#buff-towers-of
func _buff_towers_of(owner: String, slot: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for tower_cell in game.towers:
		if str(game.towers[tower_cell]) != owner or game.captured_towers.has(tower_cell):
			continue
		if core._tower_slot(tower_cell) == slot:
			cells.append(tower_cell)
	return cells

## Irmã de _weapon_buff_stats pro lado da defesa.
## ver docs/notas/towers__tower_support.md#armor-buff-stats
func _armor_buff_stats(hero: String, level: int) -> Dictionary:
	return game.TOWER_SUPPORT_STATS.get("melee_base", {}).get(level, {})

## De qual tabela sai o bônus de força desta torre elite — cada herói que saiu do…
## ver docs/notas/towers__tower_support.md#weapon-buff-stats
func _weapon_buff_stats(cell: Vector2i, hero: String, level: int) -> Dictionary:
	if hero == "orc":
		return game.ORC_WEAPON_CHARGE_STATS.get(level, game.ORC_WEAPON_CHARGE_STATS[1])
	if hero == "vampire":
		return game.VAMPIRE_MIST_STATS.get(level, game.VAMPIRE_MIST_STATS[1])
	return game.TOWER_SUPPORT_STATS.get("melee_especial", {}).get(level, {})
