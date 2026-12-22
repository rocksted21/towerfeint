extends RefCounted
## net_turn_gate.gd — TRAVA DA VIRADA no online (2026-09-24).
## O host só abre a virada seguinte quando o cliente confirmou (ACK do retrato)
## que já viu o fim do combate. Sem isto, com o cliente lento (iPhone no
## navegador, linha ruim), o host já estava decidindo enquanto o outro ainda
## via tropa andando. Teto em turn_gate_max_seconds: linha morta não trava o jogo.
## ver docs/notas/net__net_turn_gate.md#cabecalho

var _pacer: RefCounted
var _max_ms: int
var _gate_seq := -1
var _since_ms := -1
var holds: int = 0          ## viradas que precisaram esperar o cliente
var timeouts: int = 0       ## viradas soltas pelo teto (cliente não confirmou)

func _init(pacer: RefCounted, max_seconds: float) -> void:
	_pacer = pacer
	_max_ms = int(maxf(max_seconds, 0.0) * 1000.0)

## Chamada pelo MatchLoop a cada quadro em que a virada QUER começar.
## true = segura mais um quadro.
func holding(now_ms: int) -> bool:
	if _pacer == null or _max_ms <= 0:
		return false
	if _gate_seq < 0:
		# O PRÓXIMO retrato (host_stream roda depois, no mesmo quadro) já leva
		# o fim do combate; é o ACK dele que libera.
		_gate_seq = _pacer.last_sent_seq() + 1
		_since_ms = now_ms
	if _pacer.acked_seq() >= _gate_seq:
		if now_ms > _since_ms:
			holds += 1
		_gate_seq = -1
		return false
	if now_ms - _since_ms >= _max_ms:
		timeouts += 1
		_gate_seq = -1
		return false
	return true

func stats() -> String:
	return "trava %d/%d" % [holds, timeouts]
