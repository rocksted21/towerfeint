extends RefCounted
## assault_charge.gd — o ATAQUE CARREGADO (2026-09-29): o herói ERGUE a arma, SEGURA
## energizando e solta UMA pancada no fim. Só relógio e quadro; o dano é do tower_assault.
## Preload, não class_name. ver docs/notas/towers__assault_charge.md#cabecalho
const TUNING = preload("res://tuning/tower_assault_tuning.tres")
const SwingClock = preload("res://scripts/heroes/hero_swing_clock.gd")
const Art = preload("res://scripts/data/hero_avatar_art.gd")

## Pulso do brilho: começa devagar e acelera até a pancada (vezes por segundo).
const PULSE_HZ_START := 1.5
const PULSE_HZ_END := 7.0


## Ligado? `.get` porque o editor aberto com o recurso velho em cache lê null.
static func on() -> bool:
	return TUNING.get("charge_enabled") != false


## Quadro (base 0) em que o herói SEGURA a arma, na direção `facing` (down/up/side):
## o do .tres, o da folha (`charge_frames`) ou 2 antes do contato.
static func hold_frame(game: Node2D, hero_id: String, facing: String = "side") -> int:
	var last: int = SwingClock.frame_count(game, hero_id) - 1
	var custom: Variant = _pick(TUNING.get("charge_hold_frames"), hero_id, facing)
	if custom != null:
		return clampi(int(custom), 0, last)
	var sheet: Array = Art.charge_frames(hero_id, facing)
	if not sheet.is_empty():
		return clampi(int(sheet[0]), 0, last)
	return clampi(impact_frame(game, hero_id, facing) - 2, 0, last)


## Quadro (base 0) do CONTATO na direção: o da folha (`charge_frames`) ou o do ImpactFrames.
static func impact_frame(game: Node2D, hero_id: String, facing: String = "side") -> int:
	var sheet: Array = Art.charge_frames(hero_id, facing)
	if not sheet.is_empty():
		return clampi(int(sheet[1]), 0, SwingClock.frame_count(game, hero_id) - 1)
	return SwingClock.impact_index(game, hero_id)


## Valor do .tres pro herói: número (todas as direções) ou {down/up/side: número}. null = sem.
static func _pick(table: Variant, hero_id: String, facing: String) -> Variant:
	if not (table is Dictionary) or not table.has(hero_id):
		return null
	var entry: Variant = table[hero_id]
	return entry.get(facing, null) if entry is Dictionary else entry


## Tempos em segundos desde a chegada: erguer até `hold_at`, segurar até `release_at`,
## contato em `impact_at` (= attack_seconds), fim em `ends_at`. ver towers__assault_charge.md#linha-do-tempo
static func timeline(game: Node2D, hero_id: String, facing: String = "side") -> Dictionary:
	var fps: float = maxf(float(game.SPRITE_FPS), 0.1)
	var frames: int = SwingClock.frame_count(game, hero_id)
	var hold: int = hold_frame(game, hero_id, facing)
	var impact: int = maxi(impact_frame(game, hero_id, facing), hold + 1)
	var hold_at: float = float(hold) / fps
	var impact_at: float = maxf(float(TUNING.attack_seconds), hold_at + 0.1)
	# ONDA (09-29): o martelo bate no chão `wave` s ANTES e a onda corre até a torre; o dano
	# continua em `impact_at` (a hora que a defesa mira). ver towers__assault_charge.md#onda
	var wave: float = clampf(_num("charge_wave_seconds", 0.0), 0.0, maxf(impact_at - hold_at - 0.1, 0.0))
	var slam_at: float = impact_at - wave
	var release_at: float = maxf(slam_at - float(impact - hold - 1) / fps, hold_at)
	var stop: float = maxf(_num("charge_hit_stop", 0.0), 0.0)
	var ends_at: float = maxf(release_at + float(maxi(frames - hold - 1, 1)) / fps + stop, impact_at + 0.3)
	# FOLHAS PRÓPRIAS (erguer/segurar/soltar): mesma hora de impacto, tempos das folhas.
	var sheets: Dictionary = Art.charge_sheets(hero_id)
	if not sheets.is_empty():
		hold_at = minf(float(sheets.intro_n) / fps, impact_at - 0.2)
		release_at = maxf(slam_at - float(sheets.contact) / fps, hold_at)
		ends_at = maxf(release_at + float(sheets.release_n) / fps + stop, impact_at + 0.3)
		return {"stop": stop, "sheets": sheets, "fps": fps, "hold_at": hold_at,
			"release_at": release_at, "slam_at": slam_at, "impact_at": impact_at, "ends_at": ends_at}
	return {"stop": stop, "hold": hold, "frames": frames, "fps": fps, "hold_at": hold_at,
		"release_at": release_at, "slam_at": slam_at, "impact_at": impact_at, "ends_at": ends_at}


## Onda no chão: 0..1 do martelo até a torre, -1 fora dela (antes da batida ou depois de chegar).
static func wave_t(tl: Dictionary, elapsed: float) -> float:
	var slam: float = float(tl.get("slam_at", tl.impact_at))
	var span: float = float(tl.impact_at) - slam
	if span <= 0.0 or elapsed < slam or elapsed > float(tl.impact_at):
		return -1.0
	return (elapsed - slam) / span


static func _num(key: String, fallback: float) -> float:
	var v: Variant = TUNING.get(key)
	return float(v) if v != null else fallback


## A pose `elapsed` segundos depois da chegada: {frame, phase, charge 0..1, pulse 0..1, shake}.
## {} depois do fim. `charge` é a energia (cresce segurando, some rápido na pancada).
static func pose(tl: Dictionary, elapsed: float) -> Dictionary:
	if elapsed >= float(tl.ends_at):
		return {}
	if tl.has("sheets"):
		return _sheet_pose(tl, elapsed)
	var fps: float = float(tl.fps)
	var hold: int = int(tl.hold)
	if elapsed < float(tl.hold_at):
		return {"frame": clampi(int(elapsed * fps), 0, hold), "phase": "windup", "charge": 0.0, "pulse": 0.0, "shake": 0.0}
	if elapsed < float(tl.release_at):
		var span: float = maxf(float(tl.release_at) - float(tl.hold_at), 0.01)
		var held: float = elapsed - float(tl.hold_at)
		var charge: float = clampf(held / span, 0.0, 1.0)
		# Fase = integral da frequência (que sobe em linha reta): acelera sem soluço.
		var turns: float = PULSE_HZ_START * held + 0.5 * (PULSE_HZ_END - PULSE_HZ_START) * held * charge
		return {"frame": hold, "phase": "hold", "charge": charge,
			"pulse": 0.5 + 0.5 * sin(turns * TAU), "shake": sin(held * TAU * 9.0)}
	# HIT STOP: parado no quadro do contato por `stop` s, tremendo; depois a volta segue.
	var stop: float = float(tl.get("stop", 0.0))
	var impact_at: float = float(tl.get("slam_at", tl.impact_at))  # congela no martelo batendo
	if stop > 0.0 and elapsed >= impact_at:
		if elapsed < impact_at + stop:
			var frozen: int = clampi(hold + 1 + int((impact_at - float(tl.release_at)) * fps), 0, int(tl.frames) - 1)
			var k: float = 1.0 - (elapsed - impact_at) / stop
			return {"frame": frozen, "phase": "stop", "charge": 0.0, "pulse": 1.0, "shake": sin(elapsed * TAU * 22.0) * k}
		elapsed -= stop
	var after: float = elapsed - float(tl.release_at)
	return {"frame": clampi(hold + 1 + int(after * fps), 0, int(tl.frames) - 1), "phase": "release",
		"charge": clampf(1.0 - after * 6.0, 0.0, 1.0), "pulse": 1.0, "shake": 0.0}


## Pose com as FOLHAS PRÓPRIAS: {anim, frame, phase, charge, pulse, shake}. Mesmas fases e
## mesma energia da folha única; o quadro sai de cada folha. ver towers__assault_charge.md#folhas-proprias
static func _sheet_pose(tl: Dictionary, elapsed: float) -> Dictionary:
	var fps: float = float(tl.fps)
	var sh: Dictionary = tl.sheets
	if elapsed < float(tl.hold_at):
		return {"anim": "charge_intro", "frame": clampi(int(elapsed * fps), 0, int(sh.intro_n) - 1),
			"phase": "windup", "charge": 0.0, "pulse": 0.0, "shake": 0.0}
	if elapsed < float(tl.release_at):
		var span: float = maxf(float(tl.release_at) - float(tl.hold_at), 0.01)
		var held: float = elapsed - float(tl.hold_at)
		var charge: float = clampf(held / span, 0.0, 1.0)
		var turns: float = PULSE_HZ_START * held + 0.5 * (PULSE_HZ_END - PULSE_HZ_START) * held * charge
		var loop_n: int = maxi(int(sh.hold_n) - 1, 1)
		return {"anim": "charge_hold", "frame": 1 + int(held * fps) % loop_n, "phase": "hold", "charge": charge,
			"pulse": 0.5 + 0.5 * sin(turns * TAU), "shake": sin(held * TAU * 9.0)}
	var last: int = int(sh.release_n) - 1
	var stop: float = float(tl.get("stop", 0.0))
	var slam: float = float(tl.slam_at)
	if stop > 0.0 and elapsed >= slam:
		if elapsed < slam + stop:
			var k: float = 1.0 - (elapsed - slam) / stop
			return {"anim": "charge_release", "frame": clampi(int(sh.contact), 0, last), "phase": "stop",
				"charge": 0.0, "pulse": 1.0, "shake": sin(elapsed * TAU * 22.0) * k}
		elapsed -= stop
	var after: float = elapsed - float(tl.release_at)
	return {"anim": "charge_release", "frame": clampi(int(after * fps), 0, last), "phase": "release",
		"charge": clampf(1.0 - after * 6.0, 0.0, 1.0), "pulse": 1.0, "shake": 0.0}
