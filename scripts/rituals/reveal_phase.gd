extends RefCounted
class_name RevealPhase
## reveal_phase.gd — bloco da FASE DE REVELAÇÃO tirado do arcane_feint_match.gd
## (2026-08-31, refactor de lógica — bloco 2/4 do plano em REFACTOR_NOTES.md).
## ver docs/notas/rituals__reveal_phase.md#cabecalho
var game: Node2D

## Mesma instância que MatchRenderer._draw_order_reveal lê — o corte do anúncio
## (véu + placas, e agora a deixa de som) mora toda em announce_seconds.
const TURN_PHASE_TUNING: TurnPhaseTuning = preload("res://tuning/turn_phase_tuning.tres")


func _init(match_node: Node2D) -> void:
	game = match_node


func reveal_active() -> bool:
	return game.reveal_until_ms > 0


## Uma pausa só, do primeiro ao último turno, e agora também UM TAMANHO só.
## ver docs/notas/rituals__reveal_phase.md#reveal-seconds-for-beat
func _reveal_seconds_for_beat() -> float:
	return game.turn_phase.decision_seconds()



## Monta as entradas e liga a pausa.
## ver docs/notas/rituals__reveal_phase.md#begin-order-reveal
func _begin_order_reveal() -> bool:
	game.reveal_entries.clear()
	game.reveal_cue = 0
	game.reveal_until_ms = 0
	if not game.reveal_enabled or game.game_over:
		return false
	# A PREPARAÇÃO DO TURNO ZERO já foi a janela desta virada — ver
	# game.skip_next_decision_window. Consome a marca aqui: vale uma vez só.
	if game.skip_next_decision_window:
		game.skip_next_decision_window = false
		# Carimba a virada como "já teve janela" — senão a válvula de segurança de…
		# ver docs/notas/rituals__reveal_phase.md#bloco-4
		game.turn_phase.note_window_skipped()
		return false
	# CLIENTE online não simula nada (o retrato vem do host, ver
	# net_match.client_process) — não há virada local pra pausar.
	if game.net_match != null and game.net_match.is_client():
		return false
	# Leilão aberto já tem a pausa dele (Engine.time_scale = 0 no popup).
	if not game.capture_contest.is_empty():
		return false
	# Já existe cena congelada (INTERROMPER de chegada, RELÍQUIA acendendo):
	# ela é mais importante que a revelação e não pode ser empilhada.
	if game.freeze_until_ms > 0:
		return false
	# Modal de confirmação dupla aberto (1ª relíquia/célula de atributo, ver…
	# ver docs/notas/rituals__reveal_phase.md#bloco-5
	if not game.dual_confirm_kind.is_empty():
		return false
	# CHEGADA DE EVENTO ainda no ar (cartaz TURNO/EVENTO, antes da janela de aviso…
	# ver docs/notas/rituals__reveal_phase.md#bloco-6
	if game.event_stage != null and game.event_stage.holding_time():
		return false
	# `fresh` (havia ordem NOVA nesta janela) saiu daqui em 2026-09-06: a duração deixou…
	# ver docs/notas/rituals__reveal_phase.md#bloco-7
	for team in ["blue", "red"]:
		var entry := _reveal_entry(team)
		if entry.is_empty():
			continue
		game.reveal_entries.append(entry)
	# VIRADA SILENCIOSA (nenhum herói com nada a mostrar): antes era motivo pra não abrir…
	# ver docs/notas/rituals__reveal_phase.md#bloco-8
	if game.reveal_entries.is_empty() and not game.turn_phase.should_open_empty():
		return false
	var seconds: float = _reveal_seconds_for_beat()
	game.reveal_started_ms = Time.get_ticks_msec()
	game.reveal_until_ms = game.reveal_started_ms + int(seconds * 1000.0)
	# BANCO DE TEMPO (ver scripts/match/decision_bank.gd): carimba com quanto
	# cada lado entrou nesta janela — é isso que define o prazo pessoal.
	if game.decision_bank != null:
		game.decision_bank.on_window_opened()
	# freeze_focus = herói azul só pra não deixar a célula inválida; o desenho
	# da revelação não usa esse campo (ele lê reveal_entries), e o véu P&B/zoom
	# da relíquia não liga com kind="reveal" (ver MatchUI._update_event_dim_and_zoom).
	game.ritual_system._begin_dramatic_freeze(game._hero_cell("blue"), false, "", seconds, "reveal")
	if game.freeze_until_ms == 0:
		game.reveal_until_ms = 0
		game.reveal_entries.clear()
		return false
	return true


## O que este herói tem pra mostrar nesta virada.
## ver docs/notas/rituals__reveal_phase.md#reveal-entry
func _reveal_entry(team: String) -> Dictionary:
	var revealed: Dictionary = game.blue_revealed if team == "blue" else game.red_revealed
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	var project: Dictionary = game.ritual_system._project(team)
	var order: Dictionary = revealed
	if order.is_empty():
		order = active
	if order.is_empty():
		order = project
	if order.is_empty():
		return {}
	# SEM "aviso de progresso" (caso 3) QUANDO JÁ HÁ A PRÓXIMA ORDEM SELADA NESTA MESMA…
	# ver docs/notas/rituals__reveal_phase.md#bloco-10
	if team == "blue" and revealed.is_empty() and active.is_empty() and not project.is_empty() \
			and game.order_sealed and not game.queued_order.is_empty() \
			and game.queued_order.get("target", Vector2i(-1, -1)) == project.get("target", Vector2i(-2, -2)):
		return {}
	var kind := str(order.get("type", ""))
	var entry := {
		"team": team,
		"fresh": not revealed.is_empty(),
		"type": kind,
		"verb": str(game.REVEAL_VERBS.get(kind, "AGIR")),
		"hero": game._hero_cell(team),
		"path": (game.blue_path if team == "blue" else game.red_path).duplicate(),
		"cells": [],
		"bluff": false,
		"progress": -1,
	}
	if kind == "wave":
		entry["lane"] = int(order.get("lane", game.troop_lanes[0]))
		entry["where"] = "ROTA %s" % game._lane_name(int(entry["lane"]))
	elif kind == "hero_ultimate" or kind == "prepare":
		# Ultimate de herói não mira célula nenhuma — sem alvo, sem footprint piscando.
		# ver docs/notas/rituals__reveal_phase.md#bloco-11
		entry["where"] = ""
	else:
		var target: Vector2i = order.get("target", Vector2i(-1, -1))
		# EVENTO DE MAPA (relíquia / célula de atributo): mandar o herói buscar o prêmio é…
		# ver docs/notas/rituals__reveal_phase.md#bloco-12
		if kind == "move" and not game.map_event.is_empty() and target == game.map_event.get("cell", Vector2i(-1, -1)):
			var prize: Dictionary = game.map_event.get("prize", {})
			var prize_label := str(prize.get("label", ""))
			if BlackoutShield.is_shield(prize):
				# O gerador do apagão não se "busca", se liga — e a placa é o
				# único lugar onde o rival lê a intenção a tempo de responder.
				entry["verb"] = "RELIGAR GERADOR"
			elif not prize_label.is_empty():
				entry["verb"] = "BUSCAR %s" % prize_label
		entry["target"] = target
		# "where" agora carrega SÓ o TIPO da torre (pedido do usuário 2026-08-30): a…
		# ver docs/notas/rituals__reveal_phase.md#slot
		var slot := str(order.get("slot", ""))
		if slot.is_empty() and kind in [
			"upgrade", "feint_upgrade", "capture", "feint_capture", "profane", "feint_profane",
			"sell", "feint_sell", "send", "feint_send"
		]:
			slot = game.tower_system._tower_slot(target)
		if not slot.is_empty() and kind != "move":
			entry["where"] = game.tower_system._tower_slot_label(slot)
		else:
			entry["where"] = ""
		# As células que devem PISCAR: o footprint inteiro da torre alvo…
		# ver docs/notas/rituals__reveal_phase.md#bloco-14
		entry["cells"] = game.ritual_system._order_footprint_cells(order)
	# Progresso só quando é um ritual JÁ em andamento (caso 3 acima): numa
	# ordem nova ele seria sempre 0/2 e vira número decorativo.
	if revealed.is_empty() and not project.is_empty() and project.get("type", "") == kind:
		entry["progress"] = int(project.get("progress", 0))
		# ÚLTIMA VIRADA DO RITUAL (2026-09-06, bug reportado pelo usuário com print…
		# ver docs/notas/rituals__reveal_phase.md#ticks-needed
		var ticks_needed: int = game.hero_anthem_system.hold_beats() if kind == "hero_anthem" else game.PROJECT_TICKS
		entry["closing"] = int(project.get("progress", 0)) + 1 >= ticks_needed
	# JÁ CONCLUÍDO? (2026-09-06) Desde que a janela passou a abrir DEPOIS da conclusão e…
	# ver docs/notas/rituals__reveal_phase.md#bloco-16
	entry["done"] = not revealed.is_empty() and project.is_empty() and active.is_empty()
	# Blefe do próprio jogador aparece marcado; o do inimigo, jamais (ver
	# REVEAL_VERBS). "blue" é sempre o lado local — o cliente online nem chega
	# aqui (ver _begin_order_reveal).
	if team == "blue" and kind.begins_with("feint"):
		entry["bluff"] = true
	return entry


## Pausa curta depois que as ordens já estão definidas, antes de heróis e tropas
## começarem a executá-las. Só entra em mapas com rotas paralelas: é onde a
## leitura simultânea das duas ações mais ajuda.
func begin_combat_intro() -> bool:
	if game.game_over or not game.reveal_enabled or game.wide_central_lane:
		return false
	if not game.footer_lane_active and not game.top_lane_active:
		return false
	if TURN_PHASE_TUNING.combat_intro_seconds <= 0.0:
		return false
	if game.freeze_until_ms > 0 or not game.capture_contest.is_empty() \
			or not game.dual_confirm_kind.is_empty():
		return false
	if game.event_stage != null and game.event_stage.holding_time():
		return false

	game.combat_intro_entries.clear()
	for team in ["blue", "red"]:
		var entry := _reveal_entry(team)
		if entry.is_empty():
			entry = {
				"team": team,
				"fresh": false,
				"type": "idle",
				"verb": "AGUARDAR",
				"hero": game._hero_cell(team),
				"target": game._hero_cell(team),
				"path": [],
				"cells": [],
				"where": "",
				"lane": game._nearest_lane(game._hero_cell(team).y),
				"bluff": false,
				"progress": -1,
			}
		else:
			var focus: Vector2i = entry.get("target", entry.get("hero", game._hero_cell(team)))
			entry["lane"] = int(entry.get("lane", game._nearest_lane(focus.y)))
		entry["combat_intro"] = true
		game.combat_intro_entries.append(entry)

	game.ritual_system._begin_dramatic_freeze(
		game._hero_cell("blue"), false, "", TURN_PHASE_TUNING.combat_intro_seconds,
		"combat_intro"
	)
	if game.freeze_until_ms == 0:
		game.combat_intro_entries.clear()
		return false
	return true


## Deixas de som da revelação, uma por herói acendendo.
## ver docs/notas/rituals__reveal_phase.md#update-reveal-cues
func _update_reveal_cues() -> void:
	if not reveal_active():
		return
	# ANÚNCIO DESLIGADO (TurnPhaseTuning.announce_seconds <= 0): sem véu e sem placas na…
	# ver docs/notas/rituals__reveal_phase.md#bloco-18
	if TURN_PHASE_TUNING.announce_seconds <= 0.0:
		return
	var elapsed := float(Time.get_ticks_msec() - game.reveal_started_ms) / 1000.0
	while game.reveal_cue < game.reveal_entries.size():
		if elapsed < game.REVEAL_FIRST_DELAY + game.REVEAL_STAGGER * float(game.reveal_cue):
			return
		game.reveal_cue += 1
		AudioManager.play_ui("RevelarOrdem")


## Corta a pausa na hora (ver order_planning._unhandled_input: ESPAÇO/ENTER).
## ver docs/notas/rituals__reveal_phase.md#end-reveal-early
func _end_reveal_early() -> void:
	if not reveal_active():
		return
	# PISO DE LEITURA (2026-09-06, ver TurnPhaseTuning.early_end_min_seconds): com a…
	# ver docs/notas/rituals__reveal_phase.md#bloco-20
	if not game.turn_phase.can_end_early():
		return
	# DAQUI PRA FRENTE QUEM MANDA É A FASE (2026-09-06, 2ª passada).
	# ver docs/notas/rituals__reveal_phase.md#bloco-21
	game.turn_phase.end_window_now()


## Ponto do tabuleiro pra onde a câmera se inclina durante a pausa (ver
## MatchUI._update_reveal_camera): o meio do que está sendo revelado.
func reveal_focus_world() -> Vector2:
	if game.reveal_entries.is_empty():
		return game.camera_base_position
	var sum := Vector2.ZERO
	for entry in game.reveal_entries:
		var cell: Vector2i = entry.get("target", entry.get("hero", Vector2i.ZERO))
		sum += game._cell_to_pos(cell)
	return sum / float(game.reveal_entries.size())
