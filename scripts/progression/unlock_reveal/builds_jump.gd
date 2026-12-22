extends RefCounted
class_name BuildsJump
## builds_jump.gd — o recado entre o VER BUILDS da janela de desbloqueio e a
## tela de escolha de herói: pra onde ir (herói, página, aba) atravessa a
## troca de cena aqui. HeroSelect lê com `take()` e o recado se apaga.

static var _pending := {}

## Primeiro desbloqueio que tem página no BUILDS; sem nenhum, um herói novo
## (abre a seleção nele). Vazio = nada pra mostrar lá.
static func target_for(ids: PackedStringArray) -> Dictionary:
	var hero_target := {}
	for id in ids:
		var parts := str(id).split(":")
		match str(parts[0]):
			ProgressionCatalog.KIND_VARIANT:
				if parts.size() >= 3:
					return {"hero": str(MatchConfig.player_hero), "category": "tropas", "slot": str(parts[1])}
			ProgressionCatalog.KIND_ULTIMATE:
				if parts.size() >= 3:
					return {"hero": str(parts[1]), "category": "ultimates"}
			ProgressionCatalog.KIND_ANTHEM:
				if parts.size() >= 3:
					return {"hero": str(parts[1]), "category": "hino"}
			ProgressionCatalog.KIND_EMOTE:
				return {"hero": str(MatchConfig.player_hero), "category": "emotes"}
			ProgressionCatalog.KIND_HERO:
				if parts.size() >= 2 and hero_target.is_empty():
					hero_target = {"hero": str(parts[1]), "category": ""}
	return hero_target

static func request(target: Dictionary) -> void:
	_pending = target.duplicate()

static func take() -> Dictionary:
	var out := _pending
	_pending = {}
	return out
