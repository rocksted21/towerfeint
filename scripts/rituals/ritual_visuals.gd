extends RefCounted
class_name RitualVisuals
## ritual_visuals.gd — pedaço de ritual_system.gd (quebra de 2026-09-08): os
## nós que acompanham um ritual vivo — o loop de áudio de "castando", o anel
## + barra (CastRing), a prévia da torre crescendo, e o marcador de rota.
## Todos seguem o mesmo molde: um nó por time, instanciado enquanto o estado
## existir, liberado quando some.
## ver docs/notas/rituals__ritual_visuals.md#cabecalho
var game: Node2D

func _init(match_node: Node2D) -> void:
	game = match_node

## Medidas do bloco palavra+barra. preload do .tres e não const solta: valor
## de tuning mora em Resource editável pelo Inspector.
const BADGE_TUNING: TowerBadgeTuning = preload("res://tuning/tower_badge_tuning.tres")

func sync_cast_loop_audio() -> void:
	sync_cast_loop_audio_team("blue")
	sync_cast_loop_audio_team("red")

func sync_cast_loop_audio_team(team: String) -> void:
	if game.ritual_system._project(team).is_empty():
		AudioManager.stop_cast_loop(team)
	else:
		AudioManager.start_cast_loop(team)

## Anel + barra do ritual VIVO (ver game.CAST_RING_SCENE, cast_ring.gd). O
## `_draw_project` do renderer ainda desenha isso na mão pro ritual PAUSADO
## (live=false), que é raro e fica esmaecido.
func sync_cast_rings() -> void:
	sync_cast_ring_team("blue")
	sync_cast_ring_team("red")

func sync_cast_ring_team(team: String) -> void:
	var rs: RitualSystem = game.ritual_system
	var project := rs._project(team)
	var ring: Node2D = game.cast_ring_blue if team == "blue" else game.cast_ring_red
	if project.is_empty():
		if ring != null:
			ring.queue_free()
			if team == "blue":
				game.cast_ring_blue = null
			else:
				game.cast_ring_red = null
		return
	if ring == null:
		ring = game.CAST_RING_SCENE.instantiate() as Node2D
		ring.z_index = 0
		game.add_child(ring)
		if team == "blue":
			game.cast_ring_blue = ring
		else:
			game.cast_ring_red = ring
	ring.position = project_footprint_center(project)
	ring.place_block(ritual_block_below(team, project), BADGE_TUNING.ritual_block_below_y)
	var color: Color = game.BLUE if team == "blue" else game.RED
	if project.type == "interrupt":
		color = game.GOLD
	ring.apply(color, rs._project_progress_ratio(project, true), project.type == "interrupt")

## De que lado da torre o bloco palavra+barra mora.
## ver docs/notas/rituals__ritual_visuals.md#ritual-block-below
func ritual_block_below(team: String, project: Dictionary) -> bool:
	var target: Vector2i = project.get("target", Vector2i(-1, -1))
	if target == Vector2i(-1, -1):
		return false
	if not BADGE_TUNING.ritual_block_always_below:
		return game._hero_cell(team).y < target.y
	return game.ritual_system.RitualColumn.block_below(game, target)

## Centro visual do bloco reservado da torre.
## ver docs/notas/rituals__ritual_visuals.md#project-footprint-center
func project_footprint_center(project: Dictionary) -> Vector2:
	return footprint_center_pos(project.target, str(project.get("slot", "")))

## Centro em pixels do footprint ancorado em `target` (usa `slot` pra torre
## nova ainda não registrada). Compartilhado pelo CastRing (ritual vivo) e
## pelo RouteMarker (fase de planejamento).
func footprint_center_pos(target: Vector2i, slot: String) -> Vector2:
	var cells: Array[Vector2i] = game.ritual_system._footprint_cells_for_target(target, slot)
	if cells.is_empty():
		return game._cell_to_pos(target)
	var sum := Vector2.ZERO
	for cell in cells:
		sum += game._cell_to_pos(cell)
	return sum / float(cells.size())

## Prévia da torre crescendo junto com a barra do ritual: 0% escala quase zero -> 100%…
## ver docs/notas/rituals__ritual_visuals.md#sync-tower-grow-previews
func sync_tower_grow_previews() -> void:
	sync_tower_grow_preview_team("blue")
	sync_tower_grow_preview_team("red")

func sync_tower_grow_preview_team(team: String) -> void:
	if ObraAndaime.TUNING.enabled:
		# O ANDAIME no lugar da torre crescendo (2026-09-16, ver obra_andaime.gd).
		ObraAndaime.sync_team(game, team)
		return
	var rs: RitualSystem = game.ritual_system
	var project := rs._project(team)
	var preview: Node2D = game.tower_grow_preview_blue if team == "blue" else game.tower_grow_preview_red
	var slot := str(project.get("slot", ""))
	var is_build_type: bool = (project.get("type", "") == "tower" or project.get("type", "") == "feint") and not slot.is_empty()
	if project.is_empty() or not is_build_type:
		if preview != null:
			preview.queue_free()
			if team == "blue":
				game.tower_grow_preview_blue = null
				game.tower_grow_slot_blue = ""
			else:
				game.tower_grow_preview_red = null
				game.tower_grow_slot_red = ""
		return
	var current_slot: String = game.tower_grow_slot_blue if team == "blue" else game.tower_grow_slot_red
	if preview == null or current_slot != slot:
		if preview != null:
			preview.queue_free()
		var scene: PackedScene = game.tower_system.build._tower_scene_for_team(team, slot)
		if scene == null:
			scene = game.fallback_blue_tower_scene() if team == "blue" else game.fallback_red_tower_scene()
		if scene == null:
			push_warning("RitualVisuals: cena de prévia não carregou para %s / %s" % [team, slot])
			return
		preview = scene.instantiate() as Node2D
		preview.name = "TowerGrowPreview"
		game.tower_system.build._apply_team_skin(preview, team, slot)
		# Avental de chão (nó "terreno"): só deve aparecer com a torre
		# PRONTA, senão cresce junto com a prévia — um retângulo de terra
		# brotando do nada. Genérico — só mexe em quem tem nós "terreno*".
		for child in preview.get_children():
			if child is CanvasItem and str(child.name).begins_with("terreno"):
				(child as CanvasItem).visible = false
		# Mesma camada da torre de verdade (1): quando o projeto conclui e a
		# torre real nasce ali no tamanho final, a troca não dá nem um pisca.
		preview.z_index = 1
		# process_mode DISABLED, não set_process(false): aquele só desliga o nó RAIZ, não…
		# ver docs/notas/rituals__ritual_visuals.md#bloco-5
		preview.process_mode = Node.PROCESS_MODE_DISABLED
		game.add_child(preview)
		if team == "blue":
			game.tower_grow_preview_blue = preview
			game.tower_grow_slot_blue = slot
		else:
			game.tower_grow_preview_red = preview
			game.tower_grow_slot_red = slot
	preview.position = game.tower_system._tower_visual_position(project.target, slot, 1, game._hero_id_for_team(team))
	# Chão achatado (não zero — escala 0 quebra alguns shaders/AABB) até o
	# tamanho normal, seguindo o mesmo ratio 0..1 que enche a barra do
	# CastRing — os dois terminam juntos.
	var ratio := rs._project_progress_ratio(project, true)
	preview.scale = Vector2.ONE.lerp(Vector2(0.05, 0.05), 1.0 - ratio)
	preview.modulate = Color(1, 1, 1, lerpf(0.35, 1.0, ratio))

## Marcador de fim de rota do herói (ver game.ROUTE_MARKER_SCENE). Mesmo
## molde de sync_cast_rings: um nó por herói, vivo enquanto o herói tem uma
## ordem com destino no mapa.
func sync_route_markers() -> void:
	sync_route_marker_team("blue")
	sync_route_marker_team("red")

func sync_route_marker_team(team: String) -> void:
	var target := route_marker_target(team)
	var marker: Node2D = game.route_marker_blue if team == "blue" else game.route_marker_red
	if not bool(target.get("has", false)):
		if marker != null:
			marker.queue_free()
			if team == "blue":
				game.route_marker_blue = null
			else:
				game.route_marker_red = null
		return
	if marker == null:
		marker = game.ROUTE_MARKER_SCENE.instantiate() as Node2D
		marker.z_index = 0
		game.add_child(marker)
		if team == "blue":
			game.route_marker_blue = marker
		else:
			game.route_marker_red = marker
	# MESMO centro que o CastRing vai usar quando o ritual começar: numa
	# torre especial de 2-3 células a âncora fica na borda esquerda — pousar
	# cru nela fazia o anel "pular" pro meio só quando o cast começava.
	marker.position = footprint_center_pos(target["cell"], str(target.get("slot", "")))
	# MESMA cor do CastRing: cor do time, ou dourado num interromper.
	var color: Color = game.BLUE if team == "blue" else game.RED
	if str(target.get("type", "")) == "interrupt":
		color = game.GOLD
	marker.apply(color)

## De qual célula o marcador deve pousar neste frame (ou {"has": false}).
## ver docs/notas/rituals__ritual_visuals.md#route-marker-target
func route_marker_target(team: String) -> Dictionary:
	var local_team: String = game._local_build_team()
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if team == local_team:
		if game.game_over:
			return {"has": false}
		if game.order_sealed and active.is_empty() \
				and str(game.queued_order.get("type", "")) != "wave" and game.queued_order.has("target"):
			return {"has": true, "cell": game.queued_order["target"], "type": str(game.queued_order.get("type", "")), "slot": str(game.queued_order.get("slot", ""))}
	if not active.is_empty() and str(active.get("type", "")) != "wave" \
			and active.has("target"):
		return {"has": true, "cell": active["target"], "type": str(active.get("type", "")), "slot": str(active.get("slot", ""))}
	return {"has": false}
