extends RefCounted
class_name TroopHitJolt
## troop_hit_jolt.gd — o TRANCO de quem leva projétil de torre (2026-09-17): o
## corpo recua uns px pra longe da torre, volta e treme um tico. Só visual.
## ver docs/notas/troops__troop_hit_jolt.md#cabecalho

const TUNING: HitJoltTuning = preload("res://tuning/hit_jolt_tuning.tres")

## Marca o tranco em `troop`, empurrando pra longe de `from_pos` (mundo).
static func kick(troop: Dictionary, clock: float, from_pos: Vector2, troop_pos: Vector2) -> void:
	if not TUNING.enabled:
		return
	# Rajada: não reinicia enquanto o empurrão atual ainda está indo.
	var started := float(troop.get("hit_jolt_started", -1.0))
	if started >= 0.0 and clock - started < TUNING.push_seconds:
		return
	var dir := troop_pos - from_pos
	troop["hit_jolt_started"] = clock
	troop["hit_jolt_dir"] = dir.normalized() if not dir.is_zero_approx() else Vector2.RIGHT


## Deslocamento do sprite agora (Vector2.ZERO fora do tranco).
static func offset(troop: Dictionary, clock: float) -> Vector2:
	var started := float(troop.get("hit_jolt_started", -1.0))
	if started < 0.0:
		return Vector2.ZERO
	var elapsed := clock - started
	if elapsed < 0.0 or elapsed >= TUNING.duration:
		return Vector2.ZERO
	var dir: Vector2 = troop.get("hit_jolt_dir", Vector2.RIGHT)
	var push: float
	if elapsed < TUNING.push_seconds:
		push = elapsed / TUNING.push_seconds
	else:
		var back := (elapsed - TUNING.push_seconds) / maxf(TUNING.duration - TUNING.push_seconds, 0.001)
		push = pow(1.0 - back, 2.0)
	var fade := 1.0 - elapsed / TUNING.duration
	var shake := sin(elapsed * TAU * TUNING.shake_hz) * TUNING.shake_px * fade
	return dir * TUNING.knockback_px * push + dir.orthogonal() * shake
