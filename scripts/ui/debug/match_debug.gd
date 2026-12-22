extends Node
## match_debug.gd — chaves de OBRA que mudam a partida e sondas de saída.
## ver docs/notas/ui__debug__match_debug.md#cabecalho
##
## Chaves que mexem no JOGO de verdade, pra poder testar uma construção sem
## esperar ouro e sem a IA derrubar o ritual. A sonda de memória (MemProbe)
## fica ao lado delas nas Opções, mas só MEDE — não muda regra nenhuma.
## Só valem contra a IA — o online não lê nenhuma das duas.

const SETTINGS_PATH := "user://debug_settings.cfg"
const GmGift := preload("res://scripts/ui/lobby/gm_gift.gd")

## Ouro de bolso pra testar construção sem esperar as viradas.
const RICH_GOLD := 300

## Começar a partida com RICH_GOLD em vez do ouro inicial da tabela.
var rich_gold := false
## A IA continua construindo, evoluindo e blefando — só não INTERROMPE o
## ritual do jogador. É a chave que deixa medir uma construção até o fim.
var ai_never_interrupts := false
## Volta a vaga de briga pra regra antiga (decidida só no contato), pra comparar
## com o PAREAMENTO. Só contra a IA. Desligada = pareamento valendo.
var pairing_off := false
## Esconde a LINHA DE DUELO. Só visual, vale em qualquer modo.
var duel_lines_off := false
## Todo ultimate entra como MAESTRO (ver scripts/heroes/hero_maestro.gd), sem
## precisar comprar na loja — e pros DOIS lados, que é o único jeito de ver o
## contra-jogo. Só contra a IA.
var maestro_always := false
## Idem pro ATIRADOR (scripts/heroes/hero_gunner.gd). Ligado junto com o
## MAESTRO, o maestro ganha — é a ordem de HeroUltimateMode.
var gunner_always := false
## Idem pro SAQUE (scripts/heroes/hero_looter.gd).
var looter_always := false
## Abre a partida no mapa ILHA (scenes/cena_ilha.tscn) em vez da cena2: torres
## no meio do tabuleiro, marcha nas bordas. Não é vantagem nenhuma — é OUTRO
## mapa —, então fica fora de any_active(). Só contra a IA: no online os dois
## lados leriam a própria chave e abririam mapas diferentes (ver MatchLoad).
## ver docs/notas/match__map_island.md#cabecalho
var island_map := false
## Cenário temporário Velara x Gorlas: uma PORRADA vermelha, sem outras
## torres, e diagnóstico da mira da ELITE. Só existe em build de obra.
var elite_vs_porrada_test := false
## ROTEIRO DE GRAVAÇÃO (scripts/rituals/recording_script.gd): a IA só cancela a
## partir da virada marcada no .tres e não blefa. Ensaio no Mac do vídeo.
var recording_script := false
## RELÓGIO da partida no meio do topo (09-29): saiu da tela ("não tem espaço"), só em debug.
var show_clock := false
## MANA CHEIA (09-29): os DOIS lados começam com a barra cheia — testar ATAQUE/DEFESA já na abertura.
var full_mana := false
## IA SÓ ATAQUE E DEFESA (09-29): uma única torre construída, sem upgrades;
## a IA continua usando ATAQUE e DEFESA, mas não SKILL nem ULTIMATE.
var ai_attack_defense_only := false
## REGRAS DO GM (2026-10-01): voltam peças do esquema do K.O. pra regra antiga.
## Valem em qualquer build, só com a conta GM logada, onde ESTE aparelho simula.
## ver docs/notas/ui__debug__match_debug.md#regras-do-gm
var gm_rush_off := false
var gm_dodge_slow := false
var gm_aim_marching := false
## GM logado? Relido no começo da partida e a cada toque (nunca por quadro).
var _gm := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()


func set_rich_gold(value: bool) -> void:
	rich_gold = value
	_save()


func set_ai_never_interrupts(value: bool) -> void:
	ai_never_interrupts = value
	_save()


func set_pairing_on(value: bool) -> void:
	pairing_off = not value
	_save()


func set_duel_lines_on(value: bool) -> void:
	duel_lines_off = not value
	_save()


func set_maestro_always(value: bool) -> void:
	maestro_always = value
	_save()


func set_gunner_always(value: bool) -> void:
	gunner_always = value
	_save()


func set_looter_always(value: bool) -> void:
	looter_always = value
	_save()


func set_island_map(value: bool) -> void:
	island_map = value
	_save()


func set_recording_script(value: bool) -> void:
	recording_script = value
	_save()


func set_show_clock(value: bool) -> void:
	show_clock = value
	_save()


func set_full_mana(value: bool) -> void:
	full_mana = value
	_save()


func set_ai_attack_defense_only(value: bool) -> void:
	ai_attack_defense_only = value
	_save()


func set_elite_vs_porrada_test(value: bool) -> void:
	elite_vs_porrada_test = value and OS.is_debug_build()
	_save()


func set_gm_rush_on(value: bool) -> void:
	gm_rush_off = not value
	_save()
	refresh_gm()


func set_gm_dodge_fast(value: bool) -> void:
	gm_dodge_slow = not value
	_save()
	refresh_gm()


func set_gm_aim_marching(value: bool) -> void:
	gm_aim_marching = value
	_save()
	refresh_gm()


## Relê se a conta GM está logada. MatchBootstrap chama no começo da partida.
func refresh_gm() -> void:
	_gm = GmGift.is_gm()


## Leituras O(1) pro caminho quente (marcha e mira rodam por quadro).
func rush_off() -> bool:
	return _gm and gm_rush_off


func dodge_slow() -> bool:
	return _gm and gm_dodge_slow


func aim_marching() -> bool:
	return _gm and gm_aim_marching


## Alguma chave de obra ligada? A HUD usa isto pra avisar que a partida não
## está valendo (uma vitória com 300 de ouro não é uma vitória).
func any_active() -> bool:
	return rich_gold or ai_never_interrupts or full_mana or ai_attack_defense_only or maestro_always or gunner_always or looter_always or elite_vs_porrada_test


func _save() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)  # preserva a seção da sonda
	config.set_value("match_debug", "rich_gold", rich_gold)
	config.set_value("match_debug", "ai_never_interrupts", ai_never_interrupts)
	config.set_value("match_debug", "pairing_off", pairing_off)
	config.set_value("match_debug", "duel_lines_off", duel_lines_off)
	config.set_value("match_debug", "maestro_always", maestro_always)
	config.set_value("match_debug", "gunner_always", gunner_always)
	config.set_value("match_debug", "looter_always", looter_always)
	config.set_value("match_debug", "island_map", island_map)
	config.set_value("match_debug", "elite_vs_porrada_test", elite_vs_porrada_test)
	config.set_value("match_debug", "recording_script", recording_script)
	config.set_value("match_debug", "show_clock", show_clock)
	config.set_value("match_debug", "full_mana", full_mana)
	config.set_value("match_debug", "ai_attack_defense_only", ai_attack_defense_only)
	config.set_value("gm_rules", "rush_off", gm_rush_off)
	config.set_value("gm_rules", "dodge_slow", gm_dodge_slow)
	config.set_value("gm_rules", "aim_marching", gm_aim_marching)
	config.save(SETTINGS_PATH)


## DESLIGADO NO JOGO EXPORTADO (2026-09-12, pedido do usuário: "sempre com o
## debug desligado quando exportar"). Não basta esconder o botão (ver
## OptionsPages.pages): o .cfg vive em user:// e viaja com o aparelho — quem
## testou com OURO 300 ligado e exportou depois levaria a chave junto, sem
## nenhuma tela pra desligar. Em release nem lê o arquivo.
func _load() -> void:
	_load_gm()
	if not OS.is_debug_build():
		rich_gold = false
		ai_never_interrupts = false
		pairing_off = false
		duel_lines_off = false
		maestro_always = false
		gunner_always = false
		looter_always = false
		island_map = false
		elite_vs_porrada_test = false
		recording_script = false
		show_clock = false
		full_mana = false
		ai_attack_defense_only = false
		return
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	rich_gold = config.get_value("match_debug", "rich_gold", false)
	ai_never_interrupts = config.get_value("match_debug", "ai_never_interrupts", false)
	pairing_off = config.get_value("match_debug", "pairing_off", false)
	duel_lines_off = config.get_value("match_debug", "duel_lines_off", false)
	maestro_always = config.get_value("match_debug", "maestro_always", false)
	gunner_always = config.get_value("match_debug", "gunner_always", false)
	looter_always = config.get_value("match_debug", "looter_always", false)
	island_map = config.get_value("match_debug", "island_map", false)
	elite_vs_porrada_test = config.get_value("match_debug", "elite_vs_porrada_test", false)
	recording_script = config.get_value("match_debug", "recording_script", false)
	show_clock = config.get_value("match_debug", "show_clock", false)
	full_mana = config.get_value("match_debug", "full_mana", false)
	ai_attack_defense_only = config.get_value("match_debug", "ai_attack_defense_only", false)


## As REGRAS DO GM são lidas em QUALQUER build: a trava é a conta (refresh_gm), não o build.
func _load_gm() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	gm_rush_off = config.get_value("gm_rules", "rush_off", false)
	gm_dodge_slow = config.get_value("gm_rules", "dodge_slow", false)
	gm_aim_marching = config.get_value("gm_rules", "aim_marching", false)
