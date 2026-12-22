extends RefCounted
class_name InfernalRangeHandAnimator
## Anima as duas mãos da torre de alcance e volta ao idle após cada disparo.
## Desde 2026-09-16 a velocidade é CALCULADA pra o frame de soltura cair no
## mesmo instante em que o sopro nasce — antes os dois relógios corriam soltos.
## ver docs/notas/towers__infernal_range_hand_animator.md#cabecalho

const TUNING: InfernalHandChargeTuning = preload("res://tuning/infernal_hand_charge_tuning.tres")

## Toca o ataque nas duas mãos. `charge_delay` é quanto falta pro sopro sair
## (converge + flash); passar 0 mantém a velocidade original da animação.
func play_attack(tower_node: Node2D, level: int, charge_delay: float = 0.0, game: Node2D = null, cell: Vector2i = Vector2i(-1, -1)) -> void:
	if tower_node == null or not is_instance_valid(tower_node):
		return
	var level_node := tower_node.get_node_or_null("torre1/Nivel%d" % clampi(level, 1, 3)) as Node2D
	if level_node == null:
		return
	for path in ["esquerda/t1", "Direita/t1"]:
		var sprite := level_node.get_node_or_null(path) as AnimatedSprite2D
		if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation("attack"):
			continue
		if not sprite.has_meta("infernal_range_attack_hooked"):
			sprite.set_meta("infernal_range_attack_hooked", true)
			sprite.animation_finished.connect(_on_animation_finished.bind(sprite))
		sprite.speed_scale = _release_speed_scale(sprite, charge_delay)
		sprite.play("attack")
		sprite.frame = 0
		if game != null and game.tower_system != null and cell != Vector2i(-1, -1):
			game.tower_system._record_tower_attack_animation(cell, sprite, "attack", "idle", sprite.speed_scale)

## O frame de soltura tem que chegar em `charge_delay` segundos. Ele chega em
## frame/fps segundos na velocidade 1, então basta dividir um pelo outro.
## Sem charge_delay (ou sem frames suficientes) devolve 1.0 e nada muda.
func _release_speed_scale(sprite: AnimatedSprite2D, charge_delay: float) -> float:
	if charge_delay <= 0.0:
		return 1.0
	var frames := sprite.sprite_frames.get_frame_count("attack")
	if frames < 2:
		return 1.0
	var release := clampi(TUNING.hand_release_frame, 1, frames - 1)
	var fps := sprite.sprite_frames.get_animation_speed("attack")
	if fps <= 0.0:
		return 1.0
	var escala := float(release) / (fps * charge_delay)
	var limites := TUNING.hand_speed_scale_range
	return clampf(escala, limites.x, limites.y)

func _on_animation_finished(sprite: AnimatedSprite2D) -> void:
	if sprite == null or not is_instance_valid(sprite) or sprite.sprite_frames == null:
		return
	if sprite.animation == "attack" and sprite.sprite_frames.has_animation("idle"):
		sprite.speed_scale = 1.0
		sprite.play("idle")
