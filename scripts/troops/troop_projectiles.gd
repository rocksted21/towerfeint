extends Node
## troop_projectiles.gd — projétil de cada tropa à DISTÂNCIA, editável
## direto no Inspector (2026-08-21, pedido do usuário: "quero escolher
## pelo editor a cena do projétil"). Autoload TroopProjectiles (ver
## project.godot) via TroopProjectiles.tscn — instancia UMA vez pro jogo
## inteiro, é só um Node sem visual, nunca aparece na tela.
## ver docs/notas/troops__troop_projectiles.md#cabecalho

@export_group("Orc (time azul)")
@export var orc_hunter: PackedScene

@export_group("Vampiro / Mortos-Vivos (time vermelho)")
@export var vampire: PackedScene
@export var lich: PackedScene
@export var beholder_vampire: PackedScene

@export_group("Beholder")
@export var beholder: PackedScene
@export var arcane_beholder: PackedScene

@export_group("Natureza / Pântano")
@export var plant: PackedScene
@export var mushroom: PackedScene

@export_group("Infernal / Amaldiçoado")
@export var imp: PackedScene

@export_group("Slime")
@export var slime_ranged: PackedScene
@export var slime_boss: PackedScene

@export_group("Reino Humano")
@export var rat: PackedScene
@export var swordsman_7_9: PackedScene

# These scenes used to be assigned as PackedScene ext_resources in the
# autoload scene.  That made Godot load all projectile dependencies at boot,
# even when no ranged troop existed yet.  Keep the editor-facing fields for
# compatibility, but resolve the defaults only on first use.
const LAZY_PATHS := {
	"orc_hunter": "res://scenes/Projectiles/Projectile_spear1.tscn",
	"imp": "res://scenes/Projectiles/Projectile_Imp_Rojao.tscn",
	"vampire": "res://scenes/Projectiles/Projectile_Vampire_Alcance.tscn",
	"slime_ranged": "res://scenes/Projectiles/Projectile_Slime_Tropa.tscn",
	"slime_boss": "res://scenes/Projectiles/Projectile_Slime_Chefe.tscn",
}
var _lazy_cache: Dictionary = {}

## Devolve a cena escolhida no editor pra esse tipo, ou null se o campo
## ainda tá vazio (troop_system.gd cai no fallback de sempre nesse caso).
func get_projectile_scene(troop_type: String) -> PackedScene:
	if not (troop_type in self):
		return null
	var configured := get(troop_type) as PackedScene
	if configured != null:
		return configured
	if _lazy_cache.has(troop_type):
		return _lazy_cache[troop_type] as PackedScene
	var path: String = str(LAZY_PATHS.get(troop_type, ""))
	if path.is_empty():
		return null
	var loaded := load(path) as PackedScene
	if loaded != null:
		_lazy_cache[troop_type] = loaded
	return loaded
