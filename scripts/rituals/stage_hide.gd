extends RefCounted
class_name StageHide
## stage_hide.gd — "sai da frente": um valor 0..1 que sobe enquanto uma cena
## dramática está no ar e desce quando ela sai, andando por RELÓGIO DE PAREDE.
## ver docs/notas/rituals__stage_hide.md#cabecalho

var value := 0.0
var _last_ms := -1

## `seconds` é quanto leva pra sumir por completo (e pra voltar).
func tick(active: bool, seconds: float) -> float:
	var now := Time.get_ticks_msec()
	# Capado: o primeiro frame (e qualquer engasgo de carregamento) traria um
	# delta gigante, que faria a camada sumir/voltar num piscar — justamente o
	# que este arquivo existe pra evitar.
	var real_delta: float = 0.0 if _last_ms < 0 else minf(float(now - _last_ms) / 1000.0, 0.1)
	_last_ms = now
	value = move_toward(value, 1.0 if active else 0.0, real_delta / maxf(seconds, 0.001))
	return value
