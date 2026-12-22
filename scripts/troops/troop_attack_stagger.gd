extends RefCounted
class_name TroopAttackStagger
## troop_attack_stagger.gd — ESPAÇA OS GOLPES DAS TROPAS no tempo, pra eles
## pararem de sair todos no mesmo quadro (2026-09-07; o porquê, com os números
## do playtest, está em attack_stagger_tuning.gd, que é onde se ajusta).
## ver docs/notas/troops__troop_attack_stagger.md#cabecalho

const TUNING: AttackStaggerTuning = preload("res://tuning/attack_stagger_tuning.tres")

## Fase relativa própria para cada busca; evita que todas as consultas 10 Hz
## de uma mesma tropa caiam juntas. Valores em fração do intervalo, estáveis
## entre execuções e iguais nos peers.
const SCAN_PHASES := {
	"target": 0.00,
	"target_empty": 0.35,
	"ranged_exists": 0.10,
	"movement_blocked": 0.20,
	"dodge": 0.30,
	"engaged": 0.40,
	"wide_separation": 0.50,
	"ranged_blocked": 0.60,
	"blocked_visual": 0.80,
	"movement_post": 0.90,
}

## Quantos golpes ainda cabem NESTE quadro. Recarregado por begin_frame().
var _swings_left := 0



## Chamado uma vez por quadro, no topo de TroopCombat._troops_fight.
func begin_frame() -> void:
	_swings_left = TUNING.max_swings_per_frame if (TUNING.enabled and TUNING.max_swings_per_frame > 0) else -1


## true = pode começar um golpe agora (e consome uma vaga do quadro). false =
## o teto do quadro estourou; quem chamou tem que SEGURAR o relógio no limiar
## e tentar de novo no quadro seguinte, sem perder o golpe.
func allow_swing() -> bool:
	if _swings_left < 0:
		return true
	if _swings_left == 0:
		return false
	_swings_left -= 1
	return true


## Deslocamento de fase DESTA tropa, em segundos, a descontar do relógio na hora de…
## ver docs/notas/troops__troop_attack_stagger.md#phase-offset
func phase_offset(troop: Dictionary, cycle: float) -> float:
	if not TUNING.enabled or TUNING.phase_jitter <= 0.0:
		return 0.0
	var phase := clampf(float(troop.get("attack_phase", 0.0)), 0.0, 1.0)
	return minf(phase * cycle * TUNING.phase_jitter, TUNING.phase_jitter_max_seconds)


## Delta de JOGO do quadro atual, gravado no topo de TroopCombat._troops_fight.
## ver docs/notas/troops__attack_stagger_tuning.md#min-frames-between-scans
static var frame_delta := 0.0


## Intervalo de busca com o piso de quadros aplicado (FPS baixo = busca espaçada).
static func scan_interval(interval: float) -> float:
	return maxf(interval, frame_delta * TUNING.min_frames_between_scans)


## Próxima janela de uma busca da tropa. A fase-base já é sorteada uma vez no
## nascimento; o canal desloca cada tipo de consulta sem randomizar a simulação.
static func next_scan_at(now: float, troop: Dictionary, interval: float, channel: String) -> float:
	if interval <= 0.0:
		return now
	interval = scan_interval(interval)
	var base_phase: float = fposmod(float(troop.get("attack_phase", 0.0)), 1.0)
	var channel_phase: float = float(SCAN_PHASES.get(channel, 0.0))
	var phase: float = fposmod(base_phase + channel_phase, 1.0) * interval
	var next_cycle: int = floori((now - phase) / interval) + 1
	return phase + next_cycle * interval
