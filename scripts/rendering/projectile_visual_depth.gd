extends Node
class_name ProjectileVisualDepth

## Projéteis, impactos e resíduos ficam acima do chão e abaixo de tropas/heróis.
## O corpo das tropas fica em z efetivo -1; projéteis e descendentes ocupam -3 e -2.
const PROJECTILE_Z_INDEX := -2
const MIN_PROJECTILE_Z_INDEX := -3
const MAX_PROJECTILE_Z_INDEX := PROJECTILE_Z_INDEX
const ADDITIONAL_PROJECTILE_SCENE_PATHS := {
	"res://scenes/Tropas/Lich/FirePillarEffect.tscn": true,
	"res://scenes/Tropas/Lich/FirePillarWaveEffect.tscn": true,
	"res://scenes/Tropas/Beholder/FireballBurst.tscn": true,
	"res://scenes/Tropas/Imp/ImpDeathBlast.tscn": true,
	"res://scenes/Tropas/Imp/ImpPierceBurst.tscn": true,
	"res://scenes/effects/OrcWeaponImpact.tscn": true,
}
## Mora em scenes/Projectiles/ por histórico, mas não VIAJA feito projétil —
## nasce em cima do alvo e precisa ficar NA FRENTE do corpo dele (a marca do X
## some atrás da tropa se cair na faixa -3..-2 comum). Scratch0/Scratch90 já
## têm z_index próprio pensado pra isso; a faixa comum sobrescrevia sem dó.
## As FAÍSCAS DE TODO HIT (2026-09-18, ver troop_hit_vfx.gd) entram aqui pelo
## mesmo motivo do X grande: nascem em cima do alvo e sumiriam atrás do corpo
## dele se caíssem na faixa -3..-2 de projétil.
const EXEMPT_SCENE_PATHS := {
	"res://scenes/Projectiles/XSlashEffect.tscn": true,
	"res://scenes/Projectiles/XSlashEffect_hit.tscn": true,
	"res://scenes/Projectiles/Orc_hit1.tscn": true,
	# A explosão da PÓLVORA nasce sobre a tropa e usa z=3 global; não pode
	# ser rebaixada para a faixa de projéteis (-2), atrás dos corpos.
	"res://scenes/effects/PolvoraBurst.tscn": true,
}

func _ready() -> void:
	var match_node := get_parent()
	if match_node != null:
		match_node.child_entered_tree.connect(_on_match_child_entered_tree)

func _on_match_child_entered_tree(child: Node) -> void:
	if not child is CanvasItem:
		return
	if not handles_scene_path(child.scene_file_path):
		return
	# Aplica depois do _ready da cena e das configurações do código que acabou
	# de instanciá-la, para também neutralizar z_index locais herdados da cena.
	call_deferred("_apply_below_actors", child)

static func handles_scene_path(scene_path: String) -> bool:
	if EXEMPT_SCENE_PATHS.has(scene_path):
		return false
	return scene_path.begins_with("res://scenes/Projectiles/") or ADDITIONAL_PROJECTILE_SCENE_PATHS.has(scene_path)

## Cena com metadata/above_actors (a pomba do Relicário) fica no z da própria cena.
## ver docs/notas/towers__tower_projectile_flight.md#above-actors
static func set_below_actors(item: CanvasItem) -> void:
	if item == null or item.has_meta("above_actors"):
		return
	item.z_as_relative = false
	item.z_index = PROJECTILE_Z_INDEX
	_set_descendant_depth(item, PROJECTILE_Z_INDEX)

static func _set_descendant_depth(parent: Node, parent_z: int) -> void:
	for child in parent.get_children():
		if child is CanvasItem:
			var item := child as CanvasItem
			var desired_z := parent_z + item.z_index if item.z_as_relative else item.z_index
			var resolved_z := clampi(desired_z, MIN_PROJECTILE_Z_INDEX, MAX_PROJECTILE_Z_INDEX)
			item.z_as_relative = false
			item.z_index = resolved_z
			_set_descendant_depth(item, resolved_z)
		else:
			_set_descendant_depth(child, parent_z)

func _apply_below_actors(child: Node) -> void:
	if is_instance_valid(child) and child is CanvasItem:
		set_below_actors(child)
