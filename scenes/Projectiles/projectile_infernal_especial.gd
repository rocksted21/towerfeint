extends Node2D
## projectile_infernal_especial.gd — ataque voador do Diabrete nível 3 (ver
## "imp_flying" em troop_combat.gd, pedido do usuário 2026-08-25: "eu quero
## que ele use o Projectile_Infernal_alcance_lvl3.tscn"). Este script é o
## comportamento do projétil voador do Diabrete; o arquivo homônimo antigo da
## especial foi reservado para o projétil do Núcleo de Runas. Quem move a raiz é o tween em
## troop_abilities._launch_beholder_projectile (ou tower_system._fire_tower_projectile,
## se algum dia essa torre voltar a usar isto) — este script só pendura um
## rastro de "olhos fantasma" (GhostEye, desenhado via _draw, sem sprite)
## atrás da vinha ao longo do voo.
##
## play_impact() é o gancho opcional que quem dispara chama em vez do
## queue_free direto (ver has_method("play_impact")): estoura um punhado de
## olhos extra no ponto de impacto ANTES de sumir — e agora (2026-08-25,
## "colocar zona de explosão no impacto do projétil do nível 3") também a
## explosão de fogo do Diabrete (ImpDeathBlast, mesma do golpe cheio e da
## morte dele) + o som dedicado do rojão. O dano da zona já saiu na hora do
## disparo (ver TroopCombat._resolve_imp_impact_zone); isto é só a imagem e
## o som, sincronizados com a CHEGADA de verdade do projétil.

const GHOST_EYE_SCENE := preload("res://scenes/Projectiles/GhostEye.tscn")
const IMP_DEATH_BLAST_SCENE := preload("res://scenes/Tropas/Imp/ImpDeathBlast.tscn")
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")

const TRAIL_INTERVAL := 0.045
const IMPACT_BURST_COUNT := 4
const IMPACT_BURST_SPREAD := 6.0

const CORE_SCALE := 1.4

var _trail_elapsed := 0.0

func _ready() -> void:
	var core := GHOST_EYE_SCENE.instantiate() as Node2D
	core.set("trailing", false)
	core.scale = Vector2.ONE * CORE_SCALE
	add_child(core)

func _process(delta: float) -> void:
	_trail_elapsed += delta
	if _trail_elapsed >= TRAIL_INTERVAL:
		_trail_elapsed = 0.0
		_spawn_ghost_eye(global_position)

func _spawn_ghost_eye(at_position: Vector2) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var ghost := GHOST_EYE_SCENE.instantiate() as Node2D
	parent.add_child(ghost)
	ghost.global_position = at_position

func play_impact() -> void:
	set_process(false)
	for i in range(IMPACT_BURST_COUNT):
		var offset := Vector2(randf_range(-IMPACT_BURST_SPREAD, IMPACT_BURST_SPREAD), randf_range(-IMPACT_BURST_SPREAD, IMPACT_BURST_SPREAD))
		_spawn_ghost_eye(global_position + offset)
	AudioManager.play_imp_rojao_impact()
	var blast := IMP_DEATH_BLAST_SCENE.instantiate() as Node2D
	if blast != null:
		var parent := get_parent()
		if parent != null:
			# Mesmo bug do _land() em projectile_imp_rojao.gd (achado pelo
			# usuário 2026-08-25): posição ANTES do add_child, não depois —
			# Fogo/Brasas (partículas em coordenada global) capturam a
			# posição no _ready(), que o Godot já dispara DURANTE o
			# add_child.
			blast.position = global_position
			PROJECTILE_VISUAL_DEPTH.set_below_actors(blast)
			parent.add_child(blast)
	queue_free()
