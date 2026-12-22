extends RefCounted
class_name TroopHitVfx

## troop_hit_vfx.gd — a FAÍSCA DE TODO HIT (2026-09-18): marca de impacto a
## cada golpe corpo-a-corpo que acerta, não só nas skills. Só PORRADA (melee
## base) e ELITE; alcance e especial ficam de fora. A tropa escolhe pelo campo
## "hit_vfx" em troop_registry.gd, e o valor é uma CHAVE da tabela abaixo.
## ver docs/notas/troops__troop_hit_vfx.md#cabecalho
const EFFECT_SCENES := preload("res://scripts/data/effect_scenes.gd")

const HIT_EFFECT_SCENE_NAMES := {
	# Base do Orc (orc_grunt, níveis 1/2/3) — pancada de carne e poeira.
	"orc_base": &"ORC_BASE_HIT_EFFECT_SCENE",
	# Golpe NORMAL da elite do Orc (Gnoll): o mesmo corte em X da assinatura
	# dele, só que menor, mais rápido e com um emissor só.
	"x_slash_small": &"X_SLASH_HIT_EFFECT_SCENE",
	# Vampiro: gota que sobe (Zumbi, casa com o lifesteal) e três rasgos
	# translúcidos (Fantasma).
	"vamp_base": &"VAMPIRE_BASE_HIT_EFFECT_SCENE",
	"vamp_elite": &"VAMPIRE_ELITE_HIT_EFFECT_SCENE",
	# Infernal: lasca de osso + faísca (Ossos Amaldiçoados) e queimadura que
	# abre no lugar, sem voar (Demônio).
	"infernal_base": &"INFERNAL_BASE_HIT_EFFECT_SCENE",
	"infernal_elite": &"INFERNAL_ELITE_HIT_EFFECT_SCENE",
	# Slime: respingo que gruda com damping (Slime) e bolha estourando +
	# respingo miúdo (Slime Elite, casa com a Corrosão).
	"slime_base": &"SLIME_BASE_HIT_EFFECT_SCENE",
	"slime_elite": &"SLIME_ELITE_HIT_EFFECT_SCENE",
	# Religiosos: a MESMA faísca no soco do Monge e no golpe do Cultista —
	# cena escolhida pelo usuário (2026-09-22).
	"religiosos": &"RELIGIOSOS_HIT_EFFECT_SCENE",
}

var game: Node2D


func _init(match_node: Node2D) -> void:
	game = match_node


## Nome da faísca desta tropa ("" = não tem), já validado contra a tabela.
func hit_vfx_key(stats: Dictionary) -> String:
	var key := str(stats.get("hit_vfx", ""))
	return key if HIT_EFFECT_SCENE_NAMES.has(key) else ""


## Solta a faísca de `key` em cima de `world_position`. Chamada no mesmo
## instante em que o dano é aplicado.
func spawn(key: String, world_position: Vector2) -> void:
	var scene_name: StringName = HIT_EFFECT_SCENE_NAMES.get(key, &"")
	if scene_name.is_empty():
		return
	var scene: PackedScene = EFFECT_SCENES.scene(scene_name)
	if scene == null:
		return
	var effect := scene.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	# Mesmo cuidado do X grande (ver _spawn_x_slash_effect em
	# troop_combat_vfx.gd): os CPUParticles2D filhos já trazem o z_index
	# pensado pra ficar NA FRENTE do corpo, o root não desenha nada — isto
	# só tira do nó o z_index de edição que veio da cena.
	effect.z_index = 0
	game.add_child(effect)
