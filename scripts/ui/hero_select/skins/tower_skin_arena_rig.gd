extends RefCounted
class_name TowerSkinArenaRig
## tower_skin_arena_rig.gd — o que a vitrine (TowerSkinArena) precisa saber
## por herói/arquétipo pra disparar a torre IGUAL à partida: qual tuning de
## contato (o mesmo .tres que a torre usa em campo), de qual marcador o
## projétil nasce, como ele voa e qual tropa inimiga apanha.
##
## `kind`: "throw" = animação + quadro de contato + projétil (Orc, Vampiro,
## Slime); "lash" = ataque próprio da cena, o nó "AtaqueProprio" com strike()
## (o chicote da Infernal); "tub" = enche o "Medidor" e toca o "attack" (a
## Banheira do Vampiro, sem projétil). `flight`: "shield" = reto girando (o escudo do
## Orc, ver TowerSupport._fire_shield_projectile) ou "lively" = o voo com
## vida de TowerProjectileFlight.
## ver docs/notas/ui__hero_select__skins__tower_skin_arena_rig.md#cabecalho

const RIGS := {
	"orc": {"melee_base": {
		"kind": "throw", "tuning": "res://tuning/orc_totem_throw_tuning.tres",
		"marker": "Shield", "flight": "shield", "enemy": "zombie"}},
	"vampire": {"melee_base": {
		"kind": "throw", "tuning": "res://tuning/vampire_coffin_tuning.tres",
		"marker": "Tiro1", "flight": "lively", "enemy": "orc_grunt"},
		# A Banheira não atira: enche (nó "Medidor") e se joga dentro.
		"especial": {
		"kind": "tub", "tuning": "res://tuning/vampire_blood_tub_swing_tuning.tres",
		"marker": "Sangue", "flight": "lively", "enemy": "orc_grunt"}},
	"slime": {"melee_base": {
		"kind": "throw", "tuning": "res://tuning/slime_head_throw_tuning.tres",
		"marker": "Tiro1", "flight": "lively", "enemy": "orc_grunt"}},
	"infernal": {"melee_base": {
		"kind": "lash", "tuning": "", "marker": "Tiro1", "flight": "lively", "enemy": "zombie"}},
}

static func rig(hero_id: String, slot: String) -> Dictionary:
	var by_hero: Dictionary = RIGS.get(hero_id, RIGS["orc"])
	return by_hero.get(slot, by_hero.get("melee_base", {}))

## O tuning de contato: o da skin, se ela trouxe um (TowerSkinCatalog
## `tuning`), senão o do herói.
static func swing_tuning(hero_id: String, slot: String, skin_id: String) -> OrcBruteSwingTuning:
	var path := TowerSkinCatalog.tuning_path(hero_id, slot, skin_id)
	if path == "":
		path = str(rig(hero_id, slot).get("tuning", ""))
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as OrcBruteSwingTuning
