extends RefCounted
## mana_charge_fx.gd — HERÓI ENERGIZANDO A MANA (2026-09-30): com o herói descansando em
## casa, a barra BATE (pip que enche clareia, halo na fileira, fio claro na frente do
## enchimento) e cada pip que FECHA dá um clarão. Mesmo efeito no painel e na barra da
## casa. Só desenho, relógio de parede. ver docs/notas/ui__mana_charge_fx.md
const TUNING = preload("res://tuning/mana_charge_fx_tuning.tres")

## time -> pips cheios na última olhada.
var _last := {}
## time -> {"pip": índice, "at": relógio} do último pip que fechou.
var _flash := {}


## Retângulo do pip `i` numa fileira de `slots` (a MESMA conta do SideHud.draw_mana_row).
static func mana_cell(row: Rect2, slots: int, i: int) -> Rect2:
	var gap := 3.0
	var w: float = (row.size.x - gap * float(slots - 1)) / float(slots)
	return Rect2(row.position.x + float(i) * (w + gap), row.position.y, w, row.size.y)


static func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


## Olhar a mana (no portão de 20 Hz de quem desenha): pip novo cheio = clarão.
func watch(team: String, mana: float) -> void:
	var full: int = int(floor(mana + 0.0001))
	if _last.has(team) and full > int(_last[team]):
		_flash[team] = {"pip": full - 1, "at": _now()}
	_last[team] = full


func flashing(team: String) -> bool:
	return TUNING.enabled and _flash.has(team) and _now() - float(_flash[team].at) < float(TUNING.flash_seconds)


## Por cima da fileira já desenhada por SideHud.draw_mana_row.
func draw(canvas: CanvasItem, team: String, row: Rect2, mana: float, slots: int, charging: bool) -> void:
	if not TUNING.enabled or slots <= 0:
		return
	var s: float = maxf(row.size.y / 10.0, 0.5)
	var col: Color = TUNING.glow_color
	var filling: int = int(floor(mana + 0.0001))
	if charging and filling < slots:
		var beat: float = pow(1.0 - fposmod(_now() / maxf(float(TUNING.beat_seconds), 0.1), 1.0), 3.0)
		for k in 2:
			var a: float = float(TUNING.halo_alpha) * (0.3 + 0.7 * beat) * (1.0 - 0.5 * float(k))
			canvas.draw_rect(row.grow(float(TUNING.halo_px) * s * float(k + 1) * 0.5), Color(col, a), false, maxf(s, 1.0))
		var cell: Rect2 = mana_cell(row, slots, filling)
		var fill_w: float = roundf(cell.size.x * clampf(mana - float(filling), 0.0, 1.0))
		canvas.draw_rect(cell, Color(col, 0.35 + 0.5 * beat), false, maxf(s, 1.0))
		if fill_w > 0.0:
			canvas.draw_rect(Rect2(cell.position, Vector2(fill_w, cell.size.y)), Color(Color.WHITE, float(TUNING.beat_whiten) * beat))
			var fw: float = maxf(roundf(float(TUNING.front_px) * s), 1.0)
			canvas.draw_rect(Rect2(cell.position.x + fill_w - fw, cell.position.y, fw, cell.size.y), Color(Color.WHITE, 0.6 + 0.4 * beat))
	if flashing(team):
		var k: float = (_now() - float(_flash[team].at)) / maxf(float(TUNING.flash_seconds), 0.05)
		var cell: Rect2 = mana_cell(row, slots, mini(int(_flash[team].pip), slots - 1))
		canvas.draw_rect(cell, Color(Color.WHITE, pow(1.0 - k, 2.0)))
		canvas.draw_rect(cell.grow(float(TUNING.flash_grow_px) * s * k), Color(col, 1.0 - k), false, maxf(s, 1.0))
