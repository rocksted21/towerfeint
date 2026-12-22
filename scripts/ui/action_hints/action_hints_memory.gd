extends RefCounted
## action_hints_memory.gd — quem já fez cada ação (defend/attack/capture/evolve).
## Arquivo próprio no aparelho, fora do progresso da conta (não entra no merge da nuvem).
const PATH := "user://action_hints.cfg"
const SECTION := "learned"

var _learned := {}
var _remember := true


func _init(remember: bool, forget: bool) -> void:
	_remember = remember
	if not remember:
		return
	var cfg := ConfigFile.new()
	if forget:
		cfg.save(PATH)
		return
	if cfg.load(PATH) != OK or not cfg.has_section(SECTION):
		return
	for key in cfg.get_section_keys(SECTION):
		if bool(cfg.get_value(SECTION, key, false)):
			_learned[key] = true


func knows(verb: String) -> bool:
	return _learned.has(verb)


func learn(verb: String) -> void:
	if _learned.has(verb):
		return
	_learned[verb] = true
	if not _remember:
		return
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value(SECTION, verb, true)
	cfg.save(PATH)
