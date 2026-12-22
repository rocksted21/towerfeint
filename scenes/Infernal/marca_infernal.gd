extends Node2D

## Marca da maldição do Infernal (status "amaldicoado", ver
## TroopCombat._damage_group e _infernal_altar_fire/_infernal_imp_fire/
## _vampire_beholder_fire em tower_system.gd). Fica grudada no corpo do
## inimigo marcado enquanto a maldição durar, pedido do usuário 2026-08-24:
## até aqui a maldição só aparecia como um iconezinho emprestado atrás da
## tropa (ver "amaldicoado" em visual_theme.gd), então ninguém via de longe
## quem estava marcado — e a mecânica inteira existe pra recompensar focar
## fogo no MESMO alvo.
##
## A ARTE é sua: arraste o sprite da marca pro campo Texture do nó "Marca"
## no Inspector. Enquanto não tiver textura, a cena roda normal e não
## desenha nada. Mexa também em position/scale do nó "Marca" pra ajustar
## onde ela fica em cima da unidade — nada disso mora no código.
##
## Mesmo molde do fogo (burning_effect.gd): NÃO se autodestrói por tempo,
## quem a pendurou chama extinguish() quando o status acaba (ver
## _sync_status_effect em troop_visuals.gd).

## Pulsação — a marca "respira" pra não virar um adesivo parado em cima do
## sprite. Escala e opacidade vão e voltam neste ritmo.
const PULSE_PERIOD := 1.1
const PULSE_SCALE := 0.12
const PULSE_ALPHA_MIN := 0.7
## Quanto tempo ela leva pra sumir quando a maldição acaba.
const FADE_OUT_DURATION := 0.2

@onready var marca: Sprite2D = $Marca

var _base_scale := Vector2.ONE
var _clock := 0.0
var _fading := false

func _ready() -> void:
	_base_scale = marca.scale

func _process(delta: float) -> void:
	if _fading:
		return
	_clock += delta
	# sin() de -1 a 1 remapeado pra 0..1: a marca cresce e encolhe em volta
	# do tamanho que VOCÊ deixou no Inspector, sem nunca ficar menor que ele.
	var wave := (sin(_clock / PULSE_PERIOD * TAU) + 1.0) / 2.0
	marca.scale = _base_scale * (1.0 + PULSE_SCALE * wave)
	marca.modulate.a = lerpf(PULSE_ALPHA_MIN, 1.0, wave)

## Some desbotando e se libera. Chamada quando o "amaldicoado" expira.
func extinguish() -> void:
	if _fading:
		return
	_fading = true
	var fade := create_tween()
	fade.tween_property(marca, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.parallel().tween_property(marca, "scale", _base_scale * 1.4, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)
