extends Node2D

## Fogo do golpe do Demônio no instante em que a estocada CONECTA (ver
## "hit_flame" "heavy" em troop_registry.gd, _spawn_demon_hit_flame em
## troop_combat.gd) — pedido do usuário 2026-08-27: "o golpe do elite é uma
## estocada, de trás pra frente, reta", não giro/explosão radial (a 1ª
## versão usava spread 180 nas 3 camadas, corrigido aqui pra um jato
## estreito). Mesmo molde de direction_x de demon_fire_effect.gd/
## vomit_splash_effect.gd: +1.0 = time azul (estoca pra direita), -1.0 =
## time vermelho (estoca pra esquerda).
##
## Nasce EM CIMA DO ALVO (ao contrário do fogo do tridente, que nasce no
## atacante) — o jato de fogo continua na mesma direção da estocada,
## atravessando o alvo pra frente, e as fagulhas voam pra TRÁS (o "respingo"
## do impacto, sentido contrário ao avanço da lança). Se autodestrói
## sozinha.

var direction_x := 1.0
const FADE_OUT_DURATION := 0.18

@onready var flash: CPUParticles2D = $Flash
@onready var jato: CPUParticles2D = $Jato
@onready var respingo: CPUParticles2D = $Respingo

func _ready() -> void:
	jato.direction = Vector2(direction_x, 0.0)
	respingo.direction = Vector2(-direction_x, 0.0)
	flash.emitting = true
	jato.emitting = true
	respingo.emitting = true
	var longest := maxf(flash.lifetime, maxf(jato.lifetime, respingo.lifetime))
	await get_tree().create_timer(longest + 0.05).timeout
	# Sumico em alpha (2026-08-30) em vez de corte seco.
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)
