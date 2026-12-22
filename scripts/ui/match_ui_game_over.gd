extends RefCounted
class_name MatchUIGameOver
## match_ui_game_over.gd — a TELA DE FIM (quebra de MatchUI.gd, 2026-09-09).
## Monta o resultado da partida (vitória/derrota, herói no palco, hino) e os
## dois botões de saída: jogar de novo e voltar pro menu.
const SpectateMatch = preload("res://scripts/net/spectate_match.gd")
var game: Node2D
var core: MatchUI

func _init(match_node: Node2D, match_ui: MatchUI) -> void:
	game = match_node
	core = match_ui

## Tela de fim de partida (núcleo destruído, ver troop_movement._move_troops) — antes…
## ver docs/notas/ui__match_ui_game_over.md#show-game-over-screen
func _show_game_over_screen(blue_won: bool, is_draw: bool = false) -> void:
	if game.game_over_screen != null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 10
	game.add_child(layer)
	game.game_over_screen = layer

	# HINO DO VENCEDOR (ver victory_anthem.gd).
	# ver docs/notas/ui__match_ui_game_over.md#bloco-2
	core.VictoryAnthemScript.play(blue_won, is_draw, game._local_build_team())

	var veil := ColorRect.new()
	veil.color = Color(0.0, 0.0, 0.0, 0.72)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(veil)

	# CenterContainer centraliza sozinho, sem precisar esperar um frame de layout pra…
	# ver docs/notas/ui__match_ui_game_over.md#center
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.add_child(center)

	# PanelContainer (não Panel puro) se ajusta sozinho ao conteúdo do vbox —
	# só o content_margin do stylebox decide a folga interna.
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(280, 0)
	var result_color: Color = game.GOLD if is_draw else (game.BLUE if blue_won else game.RED)
	var style := core._panel_style(result_color, Color(0.035, 0.025, 0.085, 0.96))
	style.content_margin_left = 24.0
	style.content_margin_right = 24.0
	style.content_margin_top = 22.0
	style.content_margin_bottom = 22.0
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	# O CAMPEÃO comemorando, no topo do painel (2026-09-04, ver…
	# ver docs/notas/ui__match_ui_game_over.md#champion
	var champion := core.VictoryHeroStage.build(blue_won, is_draw)
	if champion != null:
		vbox.add_child(champion)
		# O retrato + o nome empurram o painel pra baixo; sem apertar o resto
		# os botões saem da tela (o painel de fim já era uma pilha comprida).
		vbox.add_theme_constant_override("separation", core.VictoryHeroStage.PANEL_SEPARATION_WITH_HERO)

	var title := Label.new()
	title = UIKit.pixel_label("EMPATE" if is_draw else ("VITÓRIA AZUL" if blue_won else "VITÓRIA VERMELHA"), 20, result_color, HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(title)

	var subtitle := UIKit.pixel_label("", 11, Color(0.85, 0.85, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	# O placar entra no subtítulo quando a partida acaba por TEMPO: sem ele o jogador lê…
	# ver docs/notas/ui__match_ui_game_over.md#surrender-line
	var surrender_line := core.NetSurrender.subtitle(game)
	if not surrender_line.is_empty():
		subtitle.text = surrender_line
	elif game.game_over and int(game.blue_core) > 0 and int(game.red_core) > 0:
		subtitle.text = "Tempo esgotado — %d x %d nos núcleos." % [int(game.blue_core), int(game.red_core)]
	else:
		subtitle.text = "Núcleo destruído."
	vbox.add_child(subtitle)

	# PLATEIA (2026-09-25): quem assistiu não ganha nem perde nada e volta pra
	# sala sozinho (ver scripts/net/spectate_match.gd).
	if SpectateMatch.watching():
		SpectateMatch.build_end(game, vbox)
		return

	# METAPROGRESSÃO (2026-09-02): este é o ÚNICO funil por onde toda partida passa — fim…
	# ver docs/notas/ui__match_ui_game_over.md#local-won
	var local_won: bool = not is_draw and ((game._local_build_team() == "blue") == blue_won)
	Progression.record_match_end(local_won, is_draw)
	# RANKING + placar contra este rival (só online de verdade; ver scripts/ranking/).
	Ranking.record_match_end(local_won, is_draw)
	Rivalry.record_match_end(local_won, is_draw)
	# ENSINOU: quem estava do lado do VETERANO numa sala de PRIMEIRA VEZ ganha a
	# aula no placar da conta — é ela que abre a LUMALI (ver
	# scripts/progression/hero_unlocks.gd). Só vale quando a partida terminou
	# normalmente: desistência, queda do adversário e timeout da aula não contam
	# como uma partida concluída. ANTES da janela de desbloqueio, pra a
	# LUMALI já sair nela.
	if MatchConfig.teaching_as_veteran() and _teaching_match_completed(is_draw):
		Progression.note_taught_match()
	# TUTORIAL (2026-09-23): VENCER a partida guiada solo abre a LUMALI (ver
	# HeroUnlocks.TUTORIAL_GATE). Perder não abre.
	if MatchConfig.first_match_coached and MatchConfig.mode == MatchConfig.Mode.AI \
			and local_won and _teaching_match_completed(is_draw):
		Progression.note_tutorial_won()
	var ranking_line := RankingResultLine.build()
	if ranking_line != null:
		vbox.add_child(ranking_line)
	var progress_block := ProgressionResultPanel.build(local_won, is_draw)
	if progress_block != null:
		vbox.add_child(progress_block)

	# O que DESBLOQUEOU vem ANTES, em janela própria; esta tela espera o OK (ver
	# scripts/progression/unlock_reveal/). No online sem VER BUILDS.
	var online_end: bool = MatchConfig.online_active and game.net_match != null and game.net_match.active()
	UnlockRevealWindow.open_if_pending(game, not online_end, layer)

	# ONLINE: os botões são outros e têm regra própria (revanche em comum acordo, troca…
	# ver docs/notas/ui__match_ui_game_over.md#bloco-7
	if online_end:
		game.net_endgame = core.NetEndgame.new(game)
		game.net_endgame.build_buttons(vbox, game.ARCANE_THEME)
		return

	# JOGAR NOVAMENTE é a ação principal: dourado cheio (regra de cor de 2026-09-25).
	var replay_button := SolidButton.pill("JOGAR NOVAMENTE", UIKit.TINT_GOLD, Vector2(0, 40), 12, _on_game_over_replay_pressed)
	vbox.add_child(replay_button)

	var menu_button := UIKit.pixel_pill_button("MENU PRINCIPAL", UIKit.TINT_IDLE, Vector2(0, 40), 12, _on_game_over_menu_pressed)
	vbox.add_child(menu_button)

## A recompensa da aula exige um resultado real. `surrender_reason` é vazio
## apenas nos encerramentos normais (núcleo destruído ou fim regulamentar com
## vencedor); "quit", "lost" e "tutorial_timeout" são abandonos/saídas.
func _teaching_match_completed(is_draw: bool) -> bool:
	return not is_draw and str(game.surrender_reason).is_empty()

## Repete a mesma partida com os mesmos dois heróis (MatchConfig.player_hero/
## ai_hero já ficam guardados de HeroSelect — não precisam ser tocados aqui):
## troca de cena pra cena2.tscn de novo, que monta tudo do zero.
func _on_game_over_replay_pressed() -> void:
	MatchLoad.abrir(game.get_tree())

func _on_game_over_menu_pressed() -> void:
	MatchLoad.sair(game.get_tree(), "res://scenes/ui/Title.tscn")
