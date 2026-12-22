extends RefCounted
## tower_hit_preview.gd — O GOLPE NA BARRA (2026-10-01). Enquanto o herói rival CARREGA a pancada,
## o pedaço da vida que ela vai tirar (ATAQUE × nível do herói) pisca na própria barra da torre
## (`draw_chunk`, chamado pela tower_health_layer); se ela derruba, caveirinhas por cima
## (tower_hit_skulls.gd). Escudo visível cancela o aviso; DEFENDER secreto só cancela para o dono.
## Só leitura: host e cliente desenham igual. Preload, não class_name.
## ver docs/notas/rendering__tower_hit_preview.md
const TUNING = preload("res://tuning/tower_assault_tuning.tres")
const NONE := Vector2i(-1, -1)


## `.get` com rede: editor aberto com o recurso velho em cache lê null.
static func on() -> bool:
	return TUNING.get("hit_preview_enabled") != false


## {} = nada a mostrar; senão {"after": vida que sobra depois da pancada (0..1), "lethal": derruba}.
static func of(game: Node2D, cell: Vector2i) -> Dictionary:
	var ta = game.tower_assault
	var health = game.tower_health
	if not on() or ta == null or health == null or not health.can_be_hit(cell):
		return {}
	var owner := str(game.towers.get(cell, ""))
	var foe := "red" if owner == "blue" else "blue"
	# SABOTAGEM (10-03) não tira vida: nada pisca na barra (o X aparece quando ela acerta).
	if not ta.charging_on(foe, cell) or ta.sabotaging(foe):
		return {}
	# Escudo é público. A decisão de DEFENDER não pode denunciar o dono ao atacante.
	var own_defense: bool = owner == game._local_build_team() and health.guard != null and health.guard.defends(owner, cell)
	if health.shielded(cell) or own_defense:
		return {}
	# A mesma conta do dano de verdade (TowerHealth.damage com TowerAssault._damage).
	var after: float = health.life(cell) - ta._damage(foe) / health.level_life(cell)
	return {"after": maxf(after, 0.0), "lethal": after <= 0.0001}


## Torres em que a pancada carregando agora DERRUBA (no máximo duas: um herói por time).
static func lethal_cells(game: Node2D) -> Array:
	var out: Array = []
	if not on() or game.tower_assault == null:
		return out
	for team in ["blue", "red"]:
		var cell: Vector2i = game.tower_assault.target(team)
		if cell != NONE and bool(of(game, cell).get("lethal", false)):
			out.append(cell)
	return out


## 0..1 do pisca, quase liga/desliga. Relógio de PAREDE: a pausa dramática não congela o aviso.
static func blink() -> float:
	var hz: Variant = TUNING.get("hit_preview_hz")
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	var wave: float = 0.5 + 0.5 * sin(t * TAU * (float(hz) if hz != null else 2.5))
	return smoothstep(0.15, 0.85, wave)


## O pedaço que vai sair, por cima do enchimento: pisca entre a cor e o trilho vazio, com um
## corte escuro onde a vida vai parar. `origin`/`w`/`h` = o retângulo do enchimento da barra.
static func draw_chunk(canvas: CanvasItem, origin: Vector2, w: float, h: float, life: float, preview: Dictionary) -> void:
	var right: float = roundf(w * clampf(life, 0.0, 1.0))
	if right < 1.0:
		return
	var left: float = clampf(roundf(w * clampf(float(preview.get("after", life)), 0.0, 1.0)), 0.0, right - 1.0)
	var tone: Variant = TUNING.get("hit_preview_color")
	var bright: Color = tone if tone is Color else Color("ffe58a")
	var empty := Color(TUNING.bar_track_color, 1.0)
	canvas.draw_rect(Rect2(origin + Vector2(left, 0.0), Vector2(right - left, h)), empty.lerp(bright, blink()), true)
	if left >= 1.0:
		canvas.draw_rect(Rect2(origin + Vector2(left - 1.0, 0.0), Vector2(1.0, h)), TUNING.bar_border_color, true)
