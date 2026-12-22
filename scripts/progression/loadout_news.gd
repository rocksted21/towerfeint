extends RefCounted
class_name LoadoutNews
## loadout_news.gd — quem responde "tem coisa NOVA aqui dentro?" pra janela de
## BUILDS (2026-09-10, pedido do usuário: "queria que aparecesse a palavra NOVO
## toda vez que algo é liberado pela primeira vez... assim o jogador vai ver
## que liberou algo que às vezes nem sabia que liberou").
##
## Não repete NENHUMA regra de desbloqueio: a lista de tudo que já abriu vem
## pronta de Progression.unlocked_ids() (só entra ali o que UM DIA esteve
## travado — o que nasce liberado nunca vira "NOVO", senão conta nova abriria
## a janela com selo em tudo). Aqui só se peneira por categoria da trilha e
## por herói, e se marca como visto.
##
## O "visto" daqui é um contador SEPARADO do "DESBLOQUEADO" da tela de fim de
## partida (ver Progression.mark_unlocks_seen): lá o jogo AVISA, aqui o
## jogador foi CONFERIR. Apagar um não pode apagar o outro.

## Categoria da trilha (ver LoadoutRail.CATEGORIES) -> tipo de id.
## "torres" fica de fora: a página ainda é o cartão EM BREVE.
const CATEGORY_KIND := {
	"tropas": ProgressionCatalog.KIND_VARIANT,
	"ultimates": ProgressionCatalog.KIND_ULTIMATE,
	"hino": ProgressionCatalog.KIND_ANTHEM,
	"emotes": ProgressionCatalog.KIND_EMOTE,
}
## Tipos cujo id carrega o herói no meio ("hino:orc:1"): a página só mostra os
## do herói aberto. Variante de torre e provocação valem pra todos.
const PER_HERO_KINDS := [ProgressionCatalog.KIND_ULTIMATE, ProgressionCatalog.KIND_ANTHEM]

## Os ids que aquela página deve marcar com "NOVO" agora.
static func new_ids(category: String, hero_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	var kind := str(CATEGORY_KIND.get(category, ""))
	if kind == "":
		return out
	for id in Progression.unlocked_ids():
		var text := str(id)
		if ProgressionCatalog.kind_of(text) != kind:
			continue
		if PER_HERO_KINDS.has(kind) and text.get_slice(":", 1) != hero_id:
			continue
		if Progression.is_new_in_builds(text):
			out.append(text)
	return out

## TROPAS é a única página com um segundo nível (a fita de arquétipos): o
## cartão de uma variante só aparece com a aba dela aberta, então a novidade
## também é contada por ARQUÉTIPO — é o que acende o pontinho da aba.
static func new_ids_of_slot(hero_id: String, slot: String) -> PackedStringArray:
	var out := PackedStringArray()
	for id in new_ids("tropas", hero_id):
		if str(id).get_slice(":", 1) == slot:
			out.append(str(id))
	return out

static func mark_slot_seen(hero_id: String, slot: String) -> void:
	Progression.mark_builds_seen(new_ids_of_slot(hero_id, slot))

## O jogador TOCOU no cartão: aquilo deixou de ser novidade na hora ("quando
## eu clico no botão que tem NOVO, o NOVO sai"). Devolve a lista da página
## sem o id tocado — os OUTROS cartões continuam com selo nesta visita.
static func drop(ids: PackedStringArray, unlock_id: String) -> PackedStringArray:
	Progression.mark_builds_seen(PackedStringArray([unlock_id]))
	var out := PackedStringArray()
	for id in ids:
		if str(id) != unlock_id:
			out.append(str(id))
	return out

static func has_new(category: String, hero_id: String) -> bool:
	return not new_ids(category, hero_id).is_empty()

## Tem novidade em QUALQUER página daquele herói — é o que acende o pontinho
## no botão BUILDS da tela de escolha, antes de a janela abrir.
static func has_new_for_hero(hero_id: String) -> bool:
	for category in CATEGORY_KIND:
		if has_new(str(category), hero_id):
			return true
	return false

## Chamada quando a página FICA VISÍVEL (ver LoadoutModal._show_category). O
## selo já desenhado continua na tela nesta visita — some da próxima vez.
static func mark_seen(category: String, hero_id: String) -> void:
	Progression.mark_builds_seen(new_ids(category, hero_id))
