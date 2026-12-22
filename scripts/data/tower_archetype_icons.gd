extends Resource
class_name TowerArchetypeIcons
## tower_archetype_icons.gd — os 4 ícones de ARQUÉTIPO de torre (PORRADA /
## ELITE / DISTÂNCIA / ESPECIAL) num Resource editável pelo Inspector.
## ver docs/notas/data__tower_archetype_icons.md#cabecalho

## As chaves são os `slot` de TowerScenes.TOWER_SLOT_LABELS.
@export var melee_base: Texture2D       ## PORRADA
@export var melee_especial: Texture2D   ## ELITE
@export var alcance: Texture2D          ## DISTÂNCIA
@export var especial: Texture2D         ## ESPECIAL

func texture(slot: String) -> Texture2D:
	match slot:
		"melee_base": return melee_base
		"melee_especial": return melee_especial
		"alcance": return alcance
		"especial": return especial
	return null

## Caminho do arquivo, pra quem ainda trabalha com String (os botões do dock e
## os cartões do UIKit carregam por caminho). "" quando o campo está vazio.
func path(slot: String) -> String:
	var tex: Texture2D = texture(slot)
	return tex.resource_path if tex != null else ""
