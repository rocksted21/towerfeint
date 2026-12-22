extends RefCounted
class_name OptionsPages
## options_pages.gd — o CONTEÚDO de cada sub-tela das Opções. Cada página é
## uma coluna de linhas grandes (OptionSlider / OptionToggle) ligada direto na
## fonte da verdade (MusicManager, DisplaySettings, HealthBarSettings,
## MemProbe) — o dono da janela (options_layout.gd) só decide qual mostrar.
##
## Uma coisa por página é o ponto: com 2-4 linhas por tela sobra espaço pra
## fonte 22 e alvo de 64px, que é o que o celular pede.

const LangOptionsPage := preload("res://scripts/ui/lang/lang_options_page.gd")
const GmGift := preload("res://scripts/ui/lobby/gm_gift.gd")

## id -> {"label": rótulo da trilha, "icon": ícone do pack}. A ordem é a da tela.
## DEBUG só entra em build de obra — ver pages().
const ALL_PAGES := [
	{"id": "som", "label": "SOM", "icon": "Bulls.png"},
	{"id": "vida", "label": "VIDA", "icon": "Heart.png"},
	{"id": "visual", "label": "VISUAL", "icon": "Tune.png"},
	{"id": "idioma", "label": "IDIOMA", "icon": "Planet.png"},
	{"id": "debug", "label": "DEBUG", "icon": "Tune.png"},
	{"id": "gm", "label": "GM", "icon": "Hammer.png"},
]

## A lista que a tela mostra DE VERDADE.
##
## O BLOCO DEBUG NÃO EXISTE NO JOGO EXPORTADO (2026-09-12, pedido do usuário:
## "quando exportar o jogo não quero esse botão de debug lá, e sempre com o
## debug desligado"). OS.is_debug_build() é false em qualquer export de
## RELEASE, então a página some sozinha — e as chaves que ela liga já vêm
## forçadas em desligado do outro lado (ver MatchDebug._load). Nada de
## esconder só o botão: a chave também não vale mais nada lá.
static func pages() -> Array:
	return ALL_PAGES.filter(func(entry): return _shows(str(entry.get("id", ""))))


## DEBUG só em build de obra; GM só com a conta GM logada, em QUALQUER build
## (as regras dele valem no celular — ver MatchDebug.refresh_gm).
static func _shows(id: String) -> bool:
	match id:
		"debug":
			return OS.is_debug_build()
		"gm":
			return GmGift.is_gm()
	return true

static func build(id: String) -> Control:
	match id:
		"som": return _sound()
		"vida": return _health()
		"visual": return _visual()
		"idioma": return LangOptionsPage.build(_column())
		"debug": return _debug()
		"gm": return _gm()
	return _column()

static func _column() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12)
	return col

## VOLUMES + o mudo geral. O SOM aqui é o mute do bus Master: desliga tudo sem
## mexer nos três sliders acima (ver MusicManager.set_sound_enabled).
static func _sound() -> Control:
	var col := _column()
	col.add_child(OptionSlider.build("MÚSICA", MusicManager.get_music_volume(), MusicManager.set_music_volume))
	col.add_child(OptionSlider.build("EFEITOS", MusicManager.get_sfx_volume(), MusicManager.set_sfx_volume))
	col.add_child(OptionSlider.build("VOZES", MusicManager.get_voice_volume(), MusicManager.set_voice_volume))
	col.add_child(OptionToggle.build("SOM", MusicManager.is_sound_enabled(), MusicManager.set_sound_enabled))
	return col

## CELULAR FRACO (2026-09-12) — saiu do MENU pra página VISUAL em 2026-09-17
## (pedido do usuário: limpar o menu). O que ela faz está em
## DisplaySettings.set_low_fps: metade dos quadros desenhados, simulação
## intacta. O rótulo fala do APARELHO e não de "fps" de propósito — quem tem
## celular velho sabe qual é o dele, e ninguém lê explicação (REGRA DE OURO).
static func low_fps_row() -> Control:
	var toggle := OptionToggle.build("CELULAR FRACO", DisplaySettings.is_low_fps(), DisplaySettings.set_low_fps)
	DisplaySettings.low_fps_changed.connect(toggle.set_on)
	return toggle

## TELA CHEIA mora no MENU, não numa sub-tela (pedido do usuário 2026-09-09:
## "não precisa de submenu, é um item só") — a mesma preferência do atalho
## ALT+ENTER (display_settings.gd). O sinal de volta existe pra chave não
## mentir se o jogador usar o atalho com esta janela aberta; a conexão morre
## junto com o nó.
static func fullscreen_row() -> Control:
	var toggle := OptionToggle.build("TELA CHEIA", DisplaySettings.is_fullscreen(), DisplaySettings.set_fullscreen)
	DisplaySettings.fullscreen_changed.connect(toggle.set_on)
	return toggle

## BARRAS DE VIDA de tropa nv1/nv2 (health_bar_settings.gd). Nv3 e especial
## mostram sempre, sem chave.
static func _health() -> Control:
	var col := _column()
	col.add_child(OptionToggle.build("BARRA NV.1", HealthBarSettings.show_level1, HealthBarSettings.set_show_level1))
	col.add_child(OptionToggle.build("BARRA NV.2", HealthBarSettings.show_level2, HealthBarSettings.set_show_level2))
	col.add_child(OptionToggle.build("DANO TROPAS", HealthBarSettings.show_damage_troops, HealthBarSettings.set_show_damage_troops))
	col.add_child(OptionToggle.build("DANO TORRES", HealthBarSettings.show_damage_towers, HealthBarSettings.set_show_damage_towers))
	col.add_child(_note("Nv.3 e especial mostram sempre."))
	return col


## Ajuste disponível também em build exportada, para priorizar desempenho em
## aparelhos fracos sem desligar animações nem a simulação.
static func _visual() -> Control:
	var col := _column()
	col.add_child(low_fps_row())
	var particles_toggle := OptionToggle.build("PARTÍCULAS", PerformanceGovernor.is_particles_enabled(), PerformanceGovernor.set_particles_enabled)
	PerformanceGovernor.particles_enabled_changed.connect(particles_toggle.set_on)
	col.add_child(particles_toggle)
	col.add_child(OptionToggle.build("AVISO DE CARGA", HealthBarSettings.show_charge_hint, HealthBarSettings.set_show_charge_hint))
	col.add_child(_note("Desligue para reduzir o custo dos efeitos visuais."))
	return col

## Ferramenta de obra — só alcançável em build de obra (ver pages()). As chaves
## de cenário MUDAM a partida (ver MatchDebug); as sondas só MEDEM. O laboratório de fps que morava aqui — 11 chaves de esconder
## HUD — foi apagado em 2026-09-11 junto com o autoload dele.
## Os quatro botões de ultimate de loja saíram em 2026-09-21: com os itens
## liberados na janela SKINS (ver UltimateSkinCatalog.FREE_UNLOCK), equipar
## pela loja virou o caminho de teste. As chaves seguem em MatchDebug, sem UI.
static func _debug() -> Control:
	var col := _column()
	col.add_child(OptionToggle.build("OURO 300", MatchDebug.rich_gold, MatchDebug.set_rich_gold))
	col.add_child(OptionToggle.build("IA NÃO CANCELA", MatchDebug.ai_never_interrupts, MatchDebug.set_ai_never_interrupts))
	col.add_child(OptionToggle.build("MANA CHEIA", MatchDebug.full_mana, MatchDebug.set_full_mana))
	col.add_child(OptionToggle.build("IA 1 TORRE + ATAQUE/DEFESA", MatchDebug.ai_attack_defense_only, MatchDebug.set_ai_attack_defense_only))
	col.add_child(OptionToggle.build("ROTEIRO GRAVAÇÃO", MatchDebug.recording_script, MatchDebug.set_recording_script))
	col.add_child(OptionToggle.build("RELÓGIO", MatchDebug.show_clock, MatchDebug.set_show_clock))
	col.add_child(OptionToggle.build("PAREAMENTO", not MatchDebug.pairing_off, MatchDebug.set_pairing_on))
	col.add_child(OptionToggle.build("MAPA ILHA", MatchDebug.island_map, MatchDebug.set_island_map))
	col.add_child(OptionToggle.build("LINHA DE DUELO", not MatchDebug.duel_lines_off, MatchDebug.set_duel_lines_on))
	col.add_child(OptionToggle.build("VELARA × GORLAS", MatchDebug.elite_vs_porrada_test, MatchDebug.set_elite_vs_porrada_test))
	col.add_child(_note("Uma PORRADA para Gorlas. Diagnóstico da ELITE no Output."))
	if MatchConfig.FIRST_MATCH_COACH_ENABLED:
		col.add_child(OptionToggle.build("PRIMEIRA PARTIDA", MatchConfig.debug_first_match_coached, _set_first_match_debug))
	col.add_child(OptionToggle.build("SONDA DE MEMÓRIA", MemProbe.is_enabled(), MemProbe.set_enabled))
	col.add_child(_note("OURO, MANA, IA e PAREAMENTO só valem contra a IA."))
	return col

## REGRAS DO GM (2026-10-01): cada chave volta UMA peça do esquema do K.O. pra
## regra antiga, pra comparar jogando. ver docs/notas/ui__debug__match_debug.md#regras-do-gm
static func _gm() -> Control:
	var col := _column()
	col.add_child(OptionToggle.build("ARRANCADA", not MatchDebug.gm_rush_off, MatchDebug.set_gm_rush_on))
	col.add_child(OptionToggle.build("DESVIO RÁPIDO", not MatchDebug.gm_dodge_slow, MatchDebug.set_gm_dodge_fast))
	col.add_child(OptionToggle.build("MIRA EM QUEM ANDA", MatchDebug.gm_aim_marching, MatchDebug.set_gm_aim_marching))
	col.add_child(_note("Vale contra a IA e no online quando você é o host."))
	return col

static func _set_first_match_debug(enabled: bool) -> void:
	MatchConfig.set_debug_first_match_coached(enabled)
	var tree := Engine.get_main_loop() as SceneTree
	var scene := tree.current_scene if tree != null else null
	if scene != null and scene.has_method("_refresh_debug_first_match_button"):
		scene.call("_refresh_debug_first_match_button")

static func _note(text: String) -> Control:
	var label := UIKit.label(text, 17, Color(0.74, 0.72, 0.84))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
