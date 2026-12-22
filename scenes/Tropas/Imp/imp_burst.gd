extends Node2D
## imp_burst.gd — script comum dos efeitos rápidos ImpDeathBlast.tscn,
## ImpRecoilPuff.tscn e BurnExplosion.tscn. A cena escolhe suas próprias
## partículas; este script inicia as CPUParticles2D que ainda estiverem nela.
##
## Não tem lógica de jogo nenhuma aqui: o dano/fogo da explosão é resolvido
## em troop_abilities._resolve_imp_death_blast, isto é só a imagem. Dispara
## toda CPUParticles2D filha de uma vez e se autodestrói quando a partícula
## mais longa que restou termina.
##
## As partículas PRECISAM de textura: CPUParticles2D sem `texture` no Godot 4
## desenha um quad de 1x1 px (invisível nesta grade). Por isso as cenas usam
## o kenney_particle_pack (512px de lado) com scale_amount na casa de
## 0.02-0.08.

const FADE_OUT_DURATION := 0.18

func _ready() -> void:
	var longest := 0.0
	for child in get_children():
		var particles := child as CPUParticles2D
		if particles == null:
			continue
		particles.emitting = true
		longest = maxf(longest, particles.lifetime)
	get_tree().create_timer(longest + 0.1).timeout.connect(_fade_and_free)

## Sumico em alpha (2026-08-30) em vez de corte seco.
func _fade_and_free() -> void:
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)
