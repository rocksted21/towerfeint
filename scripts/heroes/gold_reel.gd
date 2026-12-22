extends RefCounted
class_name GoldReel
## gold_reel.gd — o número de OURO da plaquinha do herói vira um CAÇA-NÍQUEL
## quando muda (2026-09-07).
## ver docs/notas/heroes__gold_reel.md#cabecalho

## Segundos de um giro inteiro. Subiu de 0.42 -> 0.9 em 2026-09-09 (pedido do
## usuário: o caça-níquel do ouro passava rápido demais pra ler, e a guia da
## primeira partida usa esse giro pra ENSINAR que aquele número é o ouro).
const SPIN_SECONDS := 0.9
## Quanto o número percorre na vertical, como fração da altura da fonte.
const TRAVEL_RATIO := 1.15
## Vermelho da perda. Não vem do time: perder é perder, e a cor tem que
## significar a mesma coisa nos dois lados da mesa.
const LOSS_COLOR := Color(1.0, 0.29, 0.29)

## Giro e curso deste rolo: a plaquinha usa os de cima; o painel de OURO lateral
## troca pelos do gold_flow_fx_tuning (2026-10-01).
var spin_seconds: float = SPIN_SECONDS
var travel_ratio: float = TRAVEL_RATIO

var _shown := 0
var _from := 0
var _started_ms := 0
var _losing := false
var _primed := false
## Última deixa sonora vista (game.gold_reel_cue[team]). O rolo compara e só
## toca quando ela ANDOU — ver o comentário em arcane_feint_match.cue_gold_reel.
var _cue_seen := 0

## Confere o valor de verdade e dispara o giro quando ele mudou.
## ver docs/notas/heroes__gold_reel.md#sync
func sync(actual: int, cue: int = 0) -> void:
	if not _primed:
		_primed = true
		_shown = actual
		_from = actual
		_cue_seen = cue
		return
	if actual == _shown:
		# A deixa pode chegar sem mudança nenhuma (ordem recusada, aposta de
		# zero): consome ela mesmo assim, senão fica pendurada e toca no
		# próximo salto qualquer — que é justamente o barulho fora de hora.
		_cue_seen = cue
		return
	var loud: bool = cue != _cue_seen
	_cue_seen = cue
	# Giro novo por cima de um giro em andamento: o ponto de partida vira o que
	# está NA TELA agora, não o valor antigo — senão dois saltos seguidos
	# (pagar a caução e recebê-la de volta) fazem o número voltar no tempo.
	_from = _shown if spinning() else _shown
	_losing = actual < _shown
	_shown = actual
	_started_ms = Time.get_ticks_msec()
	# O TILINTAR (UI/Moeda e UI/MoedaPerda no AudioManager) — SÓ no blefe.
	# ver docs/notas/heroes__gold_reel.md#bloco-3
	if loud:
		AudioManager.play_ui_local("MoedaPerda" if _losing else "Moeda")

## Assenta o rolo num valor SEM girar e SEM som — pro caso em que o número muda em…
## ver docs/notas/heroes__gold_reel.md#settle
func settle(actual: int, cue: int = 0) -> void:
	_primed = true
	_from = actual
	_shown = actual
	_started_ms = 0
	_losing = false
	_cue_seen = cue


func spinning() -> bool:
	return _started_ms > 0 and _progress() < 1.0

func value() -> int:
	return _shown

## 0 -> 1 no giro atual, em tempo de parede.
func _progress() -> float:
	if _started_ms <= 0:
		return 1.0
	return clampf(float(Time.get_ticks_msec() - _started_ms) / 1000.0 / maxf(spin_seconds, 0.01), 0.0, 1.0)


## Desenha o número (girando ou parado) e devolve a COR que o resto da linha do ouro…
## ver docs/notas/heroes__gold_reel.md#draw
func draw(origin: Vector2, size_px: int, base_color: Color, draw_text: Callable) -> Color:
	var t: float = _progress()
	if t >= 1.0:
		draw_text.call(str(_shown), origin, base_color)
		return base_color
	# Suavização de saída: a roleta chega desacelerando, que é o que faz o
	# número "assentar" em vez de simplesmente parar.
	var e: float = 1.0 - pow(1.0 - t, 3.0)
	var travel: float = float(size_px) * travel_ratio
	# Ganhando o rolo desce (novo entra por cima); perdendo, sobe.
	var dir: float = -1.0 if _losing else 1.0
	var tint: Color = base_color
	if _losing:
		# Vai ao vermelho e volta: o pico no meio do giro, o dourado no fim.
		tint = base_color.lerp(LOSS_COLOR, sin(t * PI))
	var old_color: Color = tint
	old_color.a *= (1.0 - e)
	var new_color: Color = tint
	new_color.a *= e
	draw_text.call(str(_from), origin + Vector2(0.0, travel * e * dir), old_color)
	draw_text.call(str(_shown), origin + Vector2(0.0, travel * (e - 1.0) * dir), new_color)
	return tint
