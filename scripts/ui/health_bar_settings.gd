extends Node
## health_bar_settings.gd — autoload (ver project.godot [autoload]).
## ver docs/notas/ui__health_bar_settings.md#cabecalho
const SETTINGS_PATH := "user://health_bar_settings.cfg"

var show_level1 := true
var show_level2 := true
## Números de dano subindo da tropa (ver scripts/troops/damage_numbers.gd),
## uma chave por QUEM BATEU (pedido 2026-09-17: DANO TROPAS / DANO TORRES).
## Nascem DESLIGADAS (pedido 2026-09-24): só as barras de vida ficam ligadas.
var show_damage_troops := false
var show_damage_towers := false
## Caixa "CUIDADO! ELE TEM CARGA" na plaquinha dele (foe_charge_notice.gd),
## em toda partida desde 2026-09-26. Nasce LIGADA.
var show_charge_hint := true

func set_show_charge_hint(value: bool) -> void:
	if value == show_charge_hint:
		return
	show_charge_hint = value
	_save_settings()

func _ready() -> void:
	_load_settings()

func set_show_level1(value: bool) -> void:
	if value == show_level1:
		return
	show_level1 = value
	_save_settings()

func set_show_level2(value: bool) -> void:
	if value == show_level2:
		return
	show_level2 = value
	_save_settings()

func set_show_damage_troops(value: bool) -> void:
	if value == show_damage_troops:
		return
	show_damage_troops = value
	_save_settings()

func set_show_damage_towers(value: bool) -> void:
	if value == show_damage_towers:
		return
	show_damage_towers = value
	_save_settings()

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("hp_bars", "show_level1", show_level1)
	config.set_value("hp_bars", "show_level2", show_level2)
	config.set_value("hp_bars", "show_damage_troops", show_damage_troops)
	config.set_value("hp_bars", "show_damage_towers", show_damage_towers)
	config.set_value("hints", "show_charge_hint", show_charge_hint)
	config.save(SETTINGS_PATH)

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	show_level1 = config.get_value("hp_bars", "show_level1", true)
	show_level2 = config.get_value("hp_bars", "show_level2", true)
	# A chave antiga (DANO NA TELA, uma só) vira o padrão das duas novas.
	var legacy: bool = config.get_value("hp_bars", "show_damage_numbers", false)
	show_damage_troops = config.get_value("hp_bars", "show_damage_troops", legacy)
	show_damage_towers = config.get_value("hp_bars", "show_damage_towers", legacy)
	show_charge_hint = config.get_value("hints", "show_charge_hint", true)
