extends RefCounted
class_name TroopCoreApproach
## troop_core_approach.gd — a CAMINHADA ATÉ O NÚCLEO (2026-09-16, pedido do
## usuário: "quando uma tropa chega pra pontuar eu quero que ela caminhe
## literalmente para o núcleo — temos até um Area2D nas cenas do núcleo que é
## exatamente pra isso").
##
## Antes a linha de chegada era só a COLUNA da borda do HitBox (ver
## CoreHitbox.near_edge_column): a tropa pontuava na altura da faixa em que
## nasceu, longe da arte. O afunilamento vertical (_core_funnel_offset) existia
## mas ninguém chamava. Agora, nas últimas células, a tropa sai do trilho da
## faixa, anda em diagonal até o centro do HitBox e só pontua quando o corpo
## dela TOCA o retângulo do Area2D.
## ver docs/notas/troops__troop_core_approach.md#cabecalho
const TUNING: Resource = preload("res://tuning/troop_core_approach_tuning.tres")
const CoreHitbox = preload("res://scripts/match/core_hitbox.gd")


static func _foe(troop: Dictionary) -> String:
	return "red" if str(troop.get("team", "")) == "blue" else "blue"


## Esta tropa está na reta final e deve caminhar pro núcleo em vez de seguir
## o trilho da faixa? Só quem marcha no campo largo, sem briga em andamento e
## com o HitBox já nascido (ver CoreHitbox — sem ele, a marcha antiga vale).
static func approaching(game: Node2D, ts, troop: Dictionary) -> bool:
	if not TUNING.enabled or not bool(game.wide_central_lane):
		return false
	if int(troop.get("lane", -1)) != int(game.FIELD_LANE):
		return false
	if TroopRunnerRoute.is_runner(troop):
		return false
	if str(troop.get("outro", "")) != "" or str(troop.get("intro", "")) != "":
		return false
	if ts != null and ts._is_engaged(troop):
		return false
	var box: Rect2 = CoreHitbox.rect(game, _foe(troop))
	if box.size == Vector2.ZERO:
		return false
	var blue: bool = str(troop.get("team", "")) == "blue"
	var edge_col: float = CoreHitbox.near_edge_column(game, _foe(troop), blue, INF)
	var dist: float = (edge_col - float(troop.x)) if blue else (float(troop.x) - edge_col)
	return dist <= TUNING.approach_cells


## Um passo vertical rumo ao centro do HitBox. A coleira da faixa NÃO vale
## aqui: o núcleo é um só e a tropa das duas faixas termina nele.
static func steer(game: Node2D, troop: Dictionary, delta: float) -> void:
	var lane: int = int(troop.get("lane", 0))
	var span: float = maxf(float(game._lane_row_span(lane)), 1.0)
	var center_row: float = CoreHitbox.center_row(game, _foe(troop), float(lane) + 0.5 * span)
	var target_off: float = clampf((center_row - float(lane)) / span, 0.0, 1.0)
	var step: float = TUNING.rows_per_sec * delta / span
	troop["wide_offset"] = move_toward(float(troop.get("wide_offset", 0.5)), target_off, step)


## Coluna onde a marcha PARA de avançar enquanto ainda não tocou: a borda do
## HitBox. Sem isso a tropa atravessaria o núcleo procurando a altura certa.
static func hold_x(game: Node2D, troop: Dictionary) -> void:
	var blue: bool = str(troop.get("team", "")) == "blue"
	var edge_col: float = CoreHitbox.near_edge_column(game, _foe(troop), blue, INF)
	if edge_col == INF:
		return
	if blue:
		troop.x = minf(float(troop.x), edge_col)
	else:
		troop.x = maxf(float(troop.x), edge_col)


## O corpo desta tropa está encostado no Area2D do núcleo inimigo?
static func touching(game: Node2D, ts, troop: Dictionary) -> bool:
	var box: Rect2 = CoreHitbox.rect(game, _foe(troop))
	if box.size == Vector2.ZERO:
		return false
	# O recuo por nível e slot só separa os sprites no desenho; não pode
	# deslocar a posição lógica de contato. Uma elite nv. 2, por exemplo,
	# fica 13 px para trás e parava na borda sem alcançar o HitBox.
	var formation_offset: Vector2 = ts._group_formation_offset(troop)
	var contact_position: Vector2 = ts._troop_world_position(troop) - formation_offset
	return box.grow(TUNING.touch_margin_pixels).has_point(contact_position)
