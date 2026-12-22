extends Node2D

## Flash de impacto do feixe da 2ª skill do Lich (ver
## _apply_lich_fire_beam_hit em troop_abilities.gd) — nasce em cima de
## CADA alvo no instante em que o feixe passa por ele. Era o pilar em
## área da Nova de Gelo/Pilares de Fogo antigos (usuário tirou o node
## "Pillar" da cena 2026-08-27, "vira só o flash" — o `$Pillar` só entra
## se você adicionar o node de volta, ver `has_node` abaixo): faíscas
## (CPUParticles2D) + o anel de fogo crescendo (ver ExplosaoFogo.tscn/
## explosao_fogo.gd, recolorido de gelo pra fogo). Se autodestrói sozinha.

const EXPANDING_RING_SCENE := preload("res://scenes/Projectiles/ExplosaoFogo.tscn")
const LIFETIME := 0.5
const FREE_DELAY := 0.5
const FADE_OUT_DURATION := 0.18

func _ready() -> void:
	var sparks := $Sparks as CPUParticles2D
	sparks.lifetime = LIFETIME
	sparks.emitting = true
	# Opcional — só toca se o node "Pillar" existir na cena (o usuário
	# tirou ele 2026-08-27, mas deixa aqui pra quem quiser voltar sem
	# mexer no script).
	if has_node("Pillar"):
		(get_node("Pillar") as AnimatedSprite2D).play("default")
	var ring := EXPANDING_RING_SCENE.instantiate() as Node2D
	if ring != null:
		add_child(ring)
	await get_tree().create_timer(LIFETIME + FREE_DELAY).timeout
	# Sumico em alpha (2026-08-30) em vez de corte seco.
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)
