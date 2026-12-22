extends RefCounted
class_name HeroUnlocks
## hero_unlocks.gd — HERÓI TRANCADO NA SELEÇÃO. HISTÓRICO (2026-09-09 a
## 2026-09-22): a LUMALI só abria pra quem ENSINOU alguém. Liberada pra jogo
## normal em 2026-09-22 (pedido do usuário) — o mecanismo de porta continua
## aqui, só TAUGHT_GATE ficou vazio. Desde 2026-09-23 ela abre ao VENCER o
## TUTORIAL (TUTORIAL_GATE).
##
## Ensinar = entrar como VETERANO numa sala de PRIMEIRA VEZ e ficar até o fim
## (ver Progression.note_taught_match, chamada na tela de fim de partida).
##
## Regra de leitura: herói fora do mapa abaixo está SEMPRE liberado — o mapa é
## a exceção, não a lista de heróis.
## ver docs/notas/progression__hero_unlocks.md#cabecalho

const KIND := "heroi"

## herói -> quantas AULAS ele custa. Vazio = nenhum herói trancado.
const TAUGHT_GATE := {}
## Heróis que só abrem depois de VENCER o tutorial. Vazio desde 2026-09-28: o botão TUTORIAL saiu.
const TUTORIAL_GATE := []
## SÓ ADM (2026-09-26): herói em obra — aparece meio apagado na seleção, com
## nome e cara, mas só a conta GM (GmGift.GM_EMAILS) joga. Não conta como
## "desbloqueado" (fica fora de is_gated).
const ADMIN_GATE := ["natureza", "reino_humano"]
const GmGift := preload("res://scripts/ui/lobby/gm_gift.gd")

static func admin_only(hero_id: String) -> bool:
	return ADMIN_GATE.has(hero_id)


static func unlock_id(hero_id: String) -> String:
	return "%s:%s" % [KIND, hero_id]


## Este herói tem porta? (0 = não, é dos de sempre.)
static func taught_needed(hero_id: String) -> int:
	return int(TAUGHT_GATE.get(hero_id, 0))


static func needs_tutorial(hero_id: String) -> bool:
	return TUTORIAL_GATE.has(hero_id)


static func is_gated(hero_id: String) -> bool:
	return taught_needed(hero_id) > 0 or needs_tutorial(hero_id)


static func unlocked(hero_id: String, taught: int, tutorial_won: bool = false) -> bool:
	if GmGift.is_gm():
		return true
	if admin_only(hero_id):
		return false
	if needs_tutorial(hero_id) and not tutorial_won:
		return false
	var need: int = taught_needed(hero_id)
	return need <= 0 or taught >= need


## {have, need, text} — o MESMO contrato de variant_goal/ultimate_goal, pro
## codex e pra tela de herói não precisarem de caso especial.
## REGRA DE OURO: a frase é curta, cabe na plaquinha do celular.
static func goal(hero_id: String, taught: int, tutorial_won: bool = false) -> Dictionary:
	if GmGift.is_gm():
		return {"have": 0, "need": 0, "text": ""}
	if admin_only(hero_id):
		return {"have": 0, "need": 1, "text": "EM BREVE"}
	if needs_tutorial(hero_id) and not tutorial_won:
		return {"have": 0, "need": 1, "text": "VENÇA O TUTORIAL"}
	var need: int = taught_needed(hero_id)
	if need <= 0:
		return {"have": 0, "need": 0, "text": ""}
	return {
		"have": mini(taught, need),
		"need": need,
		"text": "Ensine %dx no PRIMEIRA VEZ" % need if need > 1 else "Ensine alguém a jogar",
	}
