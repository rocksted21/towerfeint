extends RefCounted
class_name TowerSkinCatalog
## Catálogo das skins de TORRE (janela SKINS > TORRES). Por herói + arquétipo;
## PORRADA (melee_base) nos 4 e a especial do Vampiro (banheira). Uma skin = a pasta fechada
## `scenes/torres/skins/<herói>/<tipo>/<skin>/` (ver o README de lá) — o
## catálogo só aponta a pasta, a arte e o projétil saem dela.
##
## Campos: id, label (curto, vai na fonte pixel), price (cristais; 0 = grátis),
## color (a cor do cartão), folder (a pasta da skin) e, opcional, `base_scene`
## (skin que reaproveita a cena principal). `tuning` é o OrcBruteSwingTuning
## da skin (quadro de contato), quando ele difere do padrão do herói (ver
## tower_skin_arena_rig.gd).
## ver docs/notas/data__tower_skin_catalog.md#cabecalho

const SLOT_ORDER := ["melee_base", "melee_especial", "alcance", "especial"]
const SKIN_ROOT := "res://scenes/torres/skins/"
const DEFAULT_ID := "padrao"
const DEFAULT_COLOR := Color("c9a8ff")

const HERO_SKINS := {
	"orc": {"melee_base": [
		# O Totem era a torre base antes da Porrada. Continua sendo a
		# aparência inicial, mas agora entra pelo mesmo caminho de skin que
		# qualquer outro visual.
		{"id": "padrao", "label": "TOTEM", "price": 0, "color": Color("d89b62"), "folder": "orc/base/totem"},
		# A Porrada é a arte que estava na cena principal até 2026-09-19.
		# Ela permanece como a cena de gameplay e só fica disponível depois
		# da compra, evitando duplicar os atlas no pacote.
		{"id": "porrada", "label": "PORRADA", "price": 450, "color": DEFAULT_COLOR,
		 "folder": "", "base_scene": "res://scenes/torres/Torre_Orc_MeleeBase.tscn"},
	]},
	"vampire": {"melee_base": [
		{"id": "padrao", "label": "PADRÃO", "price": 0, "color": DEFAULT_COLOR, "folder": ""},
		{"id": "caixao_b", "label": "MADEIRA", "price": 450, "color": Color("e0b16a"), "folder": "vampire/base/caixao_b"},
	], "especial": [
		{"id": "padrao", "label": "PADRÃO", "price": 0, "color": DEFAULT_COLOR, "folder": ""},
		# Jacuzzi de champanhe: a mesma vampira, espuma dourada no lugar do
		# sangue (PixelLab "Banheira SKIN Champanhe B"). Só N1 por enquanto.
		{"id": "champanhe", "label": "CHAMPANHE", "price": 700, "color": Color("f2d16b"), "folder": "vampire/especial/champanhe"},
		# Piscininha de plástico com patinhos no sangue ("Banheira SKIN Piscininha C").
		{"id": "piscininha", "label": "PISCININHA", "price": 450, "color": Color("6fc8ff"), "folder": "vampire/especial/piscininha"},
	]},
	"infernal": {"melee_base": [
		{"id": "padrao", "label": "PADRÃO", "price": 0, "color": DEFAULT_COLOR, "folder": ""},
		{"id": "braseiro", "label": "BRASEIRO", "price": 450, "color": Color("ff765b"), "folder": "infernal/base/braseiro"},
		{"id": "lanterna", "label": "LANTERNA", "price": 700, "color": Color("ffb04a"), "folder": "infernal/base/lanterna"},
	]},
	"slime": {"melee_base": [
		{"id": "padrao", "label": "PADRÃO", "price": 0, "color": DEFAULT_COLOR, "folder": ""},
		{"id": "pote_b", "label": "POTE B", "price": 450, "color": Color("7ee4b5"), "folder": "slime/base/pote_b",
		 "tuning": "res://tuning/skins/slime_base_pote_b_throw_tuning.tres"},
		{"id": "tonel_b", "label": "TONEL", "price": 700, "color": Color("63c9ff"), "folder": "slime/base/tonel_b",
		 "tuning": "res://tuning/skins/slime_base_tonel_b_throw_tuning.tres"},
	]},
}

static func slots() -> PackedStringArray:
	var out := PackedStringArray()
	for slot in SLOT_ORDER:
		out.append(str(slot))
	return out

## Só os arquétipos que TÊM skin além da padrão — é o que a janela mostra.
static func slots_with_skins(hero_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for slot in SLOT_ORDER:
		if entries(hero_id, str(slot)).size() > 1:
			out.append(str(slot))
	return out

static func entries(hero_id: String, slot: String) -> Array:
	var hero_data: Dictionary = HERO_SKINS.get(hero_id, {})
	return hero_data.get(slot, [])

static func data(hero_id: String, slot: String, skin_id: String) -> Dictionary:
	for entry in entries(hero_id, slot):
		if str(entry.get("id", "")) == skin_id:
			return entry
	return {}

static func label(hero_id: String, slot: String, skin_id: String) -> String:
	return str(data(hero_id, slot, skin_id).get("label", skin_id.to_upper()))

static func price(hero_id: String, slot: String, skin_id: String) -> int:
	return int(data(hero_id, slot, skin_id).get("price", 0))

static func skin_key(hero_id: String, slot: String, skin_id: String) -> String:
	return "%s:%s:%s" % [hero_id, slot, skin_id]

## O tuning de contato da skin, ou "" pra usar o do herói.
static func tuning_path(hero_id: String, slot: String, skin_id: String) -> String:
	return str(data(hero_id, slot, skin_id).get("tuning", ""))

## Cena principal usada por uma skin que reaproveita a arte já montada da
## torre. A cena é a raiz de gameplay; os arquivos *_NivelN.tscn ao lado dela
## fornecem os níveis 2 e 3 para TowerLevelArt.
static func base_scene_path(hero_id: String, slot: String, skin_id: String) -> String:
	return str(data(hero_id, slot, skin_id).get("base_scene", ""))

static func level_scene_path(hero_id: String, slot: String, skin_id: String, level: int) -> String:
	var folder := str(data(hero_id, slot, skin_id).get("folder", ""))
	if folder != "":
		return SKIN_ROOT + folder + "/Nivel%d.tscn" % clampi(level, 1, 3)
	var base_scene := base_scene_path(hero_id, slot, skin_id)
	# O nível 1 já está dentro da cena principal e não deve ser instanciado
	# como se fosse uma cena de nível independente.
	if base_scene == "" or level <= 1:
		return ""
	return base_scene.trim_suffix(".tscn") + "_Nivel%d.tscn" % clampi(level, 1, 3)

## Projétil da skin naquele nível; "" quando a skin não traz o seu (a torre
## padrão continua usando o dela — o chicote da Infernal é código, sem cena).
static func projectile_scene_path(hero_id: String, slot: String, skin_id: String, level: int) -> String:
	var folder := str(data(hero_id, slot, skin_id).get("folder", ""))
	return "" if folder == "" else SKIN_ROOT + folder + "/Projetil_Nivel%d.tscn" % clampi(level, 1, 3)
