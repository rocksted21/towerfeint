extends RefCounted
## hero_ultimate_gift.gd — ULT GRÁTIS DO NÍVEL 4 (2026-10-01, "pra fechar logo o jogo"): o herói
## que chega no nível `free_ult_level` ganha `free_ults` ULTIMATE sem mana. A carta acende com
## GRÁTIS no lugar dos pips e o LEVEL UP avisa; gastou, volta a custar mana. Quem pergunta e
## cobra é o HeroUltimateSystem (`free_now`). Preload, não class_name.
## ver docs/notas/heroes__hero_ultimate_gift.md
const XP_TUNING = preload("res://tuning/hero_xp_tuning.tres")

var game: Node2D
## time -> ULTs grátis já gastos. O que sobra sai do nível, que os dois lados já sabem.
var _spent := {"blue": 0, "red": 0}


func _init(match_node: Node2D) -> void:
	game = match_node


## Quantos ULTs grátis `team` ainda tem (0 abaixo do nível do presente).
func left(team: String) -> int:
	var total := _total()
	if total <= 0 or game.hero_xp == null or game.hero_xp.level(team) < _level():
		return 0
	return maxi(total - int(_spent.get(team, 0)), 0)


func ready(team: String) -> bool:
	return left(team) > 0


## HOST (HeroUltimateSystem._begin): o ULT saiu sem cobrar mana.
func spend(team: String) -> void:
	_spent[team] = int(_spent.get(team, 0)) + 1


## Linha extra do LEVEL UP no nível do presente ("" nos outros). Sem acento: a fonte pixel não tem Á.
func unlock_text(level: int) -> String:
	if _total() <= 0 or level != _level():
		return ""
	var text: Variant = _tuning().get("free_ult_text")
	return UIKit.fold_accents(Lang.t(str(text))) if text != null else ""


func _tuning() -> Resource:
	return game.hero_xp.tuning if game.hero_xp != null else XP_TUNING


## `.get` com rede: editor aberto com o recurso velho em cache lê null.
func _total() -> int:
	var value: Variant = _tuning().get("free_ults")
	return int(value) if value != null else 1


func _level() -> int:
	var value: Variant = _tuning().get("free_ult_level")
	return int(value) if value != null else 4


func net_state() -> Dictionary:
	return {"ulf_b": int(_spent["blue"]), "ulf_r": int(_spent["red"])}


func load_net_state(snap: Dictionary) -> void:
	_spent["blue"] = int(snap.get("ulf_b", _spent["blue"]))
	_spent["red"] = int(snap.get("ulf_r", _spent["red"]))
