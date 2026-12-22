extends RefCounted
class_name TroopPullVisual

## Visual compartilhado pelas habilidades que puxam uma tropa até uma boca/
## núcleo: encolhimento progressivo durante a viagem e retorno ao sair.

const PULL_END_SCALE := 0.38

static func scale_factor(troop: Dictionary, animation_clock: float) -> float:
	var outro := str(troop.get("outro", ""))
	if outro == "rune_captured" or outro == "entering_cave":
		var duration := maxf(float(troop.get("outro_duration", 1.0)), 0.001)
		var progress := clampf(
			(animation_clock - float(troop.get("outro_started", animation_clock))) / duration,
			0.0,
			1.0,
		)
		return lerpf(1.0, PULL_END_SCALE, _smooth(progress))
	if outro == "rune_emerge":
		var emerge_duration := maxf(float(troop.get("outro_duration", 0.3)), 0.001)
		var emerge_progress := clampf(
			(animation_clock - float(troop.get("outro_started", animation_clock))) / emerge_duration,
			0.0,
			1.0,
		)
		return lerpf(PULL_END_SCALE, 1.0, _smooth(emerge_progress))
	return 1.0


static func _smooth(value: float) -> float:
	return value * value * (3.0 - 2.0 * value)
