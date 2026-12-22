extends RefCounted
class_name UltimateSkinCatalog
## Catálogo das skins de ULTIMATE (janela SKINS > ULTIMATE): a roupa visual
## do golpe (efeito/cor/projétil), sem mexer na regra. Hoje só a padrão de
## cada golpe; uma skin nova entra na lista do golpe dela.
##
## Chave de posse/escolha: kind = "ultimate<índice>" por herói (ver
## ProgressionCosmetics), porque cada golpe do herói tem a própria lista.
## PENDENTE quando a primeira skin existir: a receita do golpe ler
## Progression.selected_cosmetic(kind(index), hero) na hora de disparar.
## ver docs/notas/data__ultimate_skin_catalog.md#cabecalho

const DEFAULT_ID := "padrao"
const DEFAULT_COLOR := Color("c9a8ff")

## O MAESTRO (2026-09-21) é a primeira entrada de verdade — e ela MUDA A
## REGRA, não só a roupa: o herói desce, para na faixa e rege uma torre dela
## em vez de marchar (ver scripts/heroes/hero_maestro.gd). Está aqui e não
## numa tela nova porque a janela SKINS já é a loja, e o eixo "qual ultimate
## eu levo" é o mesmo eixo de escolha.
## Preço em cristais (placeholder de teste — ver project_janela_skins_loja).
const MAESTRO_ID := "maestro"
const MAESTRO_PRICE := 1200
const MAESTRO_COLOR := Color("7fd8ff")

## O ATIRADOR (2026-09-21, ideia do usuário): o herói entra como ALCANCE do
## próprio exército em vez de porrada — apoia a virada inteira de longe e não
## cobra no núcleo. Ver scripts/heroes/hero_gunner.gd.
const GUNNER_ID := "atirador"
const GUNNER_PRICE := 1200
const GUNNER_COLOR := Color("ffd36b")

## O SAQUE (2026-09-21): atravessa sem brigar, rouba ouro no núcleo inimigo e
## volta com o baú. Ver scripts/heroes/hero_looter.gd.
const LOOTER_ID := "saque"
const LOOTER_PRICE := 1200
const LOOTER_COLOR := Color("f2b23c")

## A lista de entradas, igual pros quatro heróis. ATIRADOR vem logo depois do
## GUERREIRO (pedido do usuário 2026-09-26): os dois são o herói em campo, e o
## texto conta a troca entre eles — um pontua, o outro não.
## ver docs/notas/data__ultimate_skin_catalog.md#textos
const ENTRIES := [
	{"id": DEFAULT_ID, "label": "GUERREIRO", "price": 0, "color": DEFAULT_COLOR,
	 "tag": "Herói em campo! Lidera as tropas e marca 5 pontos no núcleo."},
	{"id": GUNNER_ID, "label": "ATIRADOR", "price": GUNNER_PRICE, "color": GUNNER_COLOR,
	 "tag": "Atira de longe. Não pontua no núcleo!"},
	{"id": MAESTRO_ID, "label": "MAESTRO", "price": MAESTRO_PRICE, "color": MAESTRO_COLOR,
	 "tag": "Toma 3 torres inimigas e faz elas atirarem por você."},
	{"id": LOOTER_ID, "label": "SAQUE", "price": LOOTER_PRICE, "color": LOOTER_COLOR,
	 "tag": "ROUBA ATÉ 30 DE GOLD"},
]

## hero_id -> índice do golpe -> lista de skins. Golpe sem lista = só a padrão.
const SKINS := {
	"orc": {0: ENTRIES},
	"infernal": {0: ENTRIES},
	"vampire": {0: ENTRIES},
	"slime": {0: ENTRIES},
}

## LIBERADOS DE GRAÇA (2026-09-21, pedido do usuário: "libera pra mim os
## ultimates todos como se eu tivesse comprado"). Enquanto isto for `true`,
## todo ultimate desta lista aparece COMPRADO na janela SKINS, sem gastar
## cristal — o preço continua escrito em cada entrada e volta a valer no dia
## em que isto virar `false`. Quem lê é ProgressionCosmetics.owned.
## ver docs/notas/data__ultimate_skin_catalog.md#liberados
const FREE_UNLOCK := true


## Este cosmético está liberado de graça? Só vale pros ultimates (o `kind`
## deles é "ultimate<índice>", ver kind()).
static func free_unlock(cosmetic_kind: String, id: String) -> bool:
	if not FREE_UNLOCK or not cosmetic_kind.begins_with("ultimate"):
		return false
	return id in [MAESTRO_ID, GUNNER_ID, LOOTER_ID]


static func kind(index: int) -> String:
	return "ultimate%d" % index

static func entries(hero_id: String, index: int) -> Array:
	var by_hero: Dictionary = SKINS.get(hero_id, {})
	var list: Array = by_hero.get(index, [])
	if list.is_empty():
		return [{"id": DEFAULT_ID, "label": "GUERREIRO", "price": 0, "color": DEFAULT_COLOR}]
	return list

static func data(hero_id: String, index: int, skin_id: String) -> Dictionary:
	for entry in entries(hero_id, index):
		if str(entry.get("id", "")) == skin_id:
			return entry
	return {}

static func price(hero_id: String, index: int, skin_id: String) -> int:
	return int(data(hero_id, index, skin_id).get("price", 0))
