extends RefCounted
class_name RitualLabels
## ritual_labels.gd — pedaço de ritual_system.gd (quebra de 2026-09-08):
## texto de ordem/rótulo, e a matemática do progresso de um ritual (a barra
## que enche, o pico que ela já mostrou, a palavra que pisca em cima dela).
var game: Node2D

func _init(match_node: Node2D) -> void:
	game = match_node

func _public_project_name(project: Dictionary) -> String:
	return "evolução da torre" if project.type == "upgrade" or project.type == "feint_upgrade" else "ritual de construção" if project.type == "tower" or project.type == "feint" else "ritual de captura" if project.type == "capture" or project.type == "feint_capture" else "ritual de profanação" if project.type == "profane" or project.type == "feint_profane" else "a venda da torre" if project.type == "sell" or project.type == "feint_sell" else "o envio da torre" if project.type == "send" or project.type == "feint_send" else "o hino" if project.type == "hero_anthem" else "interrupção"

## `team`: DE QUEM é esta ordem — só importa pro caso "hero_ultimate", já
## que o vermelho também pode ter um golpe rolando. Default "blue" porque a
## maioria dos chamadores descreve uma ordem do time local fora de online.
func _order_label(order: Dictionary, team: String = "blue") -> String:
	if order.is_empty():
		return "—"
	match order.type:
		"tower":
			var slot := str(order.get("slot", ""))
			if slot.is_empty():
				return "TORRE %s" % game._cell_name(order.target)
			return "TORRE %s%s %s" % [game.tower_system._tower_slot_label(slot), _variant_suffix(slot, str(order.get("variant", ""))), game._cell_name(order.target)]
		"upgrade": return "EVOLUIR %s%s" % [game._cell_name(order.target), _variant_suffix(str(game.tower_system._tower_slot(order.target)), str(order.get("variant", "")))]
		"wave": return "WAVE %s" % game._lane_name(int(order.lane))
		"capture": return "CAPTURAR %s" % game._cell_name(order.target)
		"profane": return "PROFANAR %s" % game._cell_name(order.target)
		"sell": return "VENDER %s" % game._cell_name(order.target)
		"send": return "ENVIAR %s" % game._cell_name(order.target)
		"feint": return "%s %s" % [FeintVocabulary.VERB, game._cell_name(order.target)]
		"feint_capture": return "%s %s" % [FeintVocabulary.action("CAPTURAR"), game._cell_name(order.target)]
		"feint_profane": return "%s %s" % [FeintVocabulary.action("PROFANAR"), game._cell_name(order.target)]
		"feint_upgrade": return "%s %s" % [FeintVocabulary.action("EVOLUIR"), game._cell_name(order.target)]
		"feint_sell": return "%s %s" % [FeintVocabulary.action("VENDER"), game._cell_name(order.target)]
		"feint_send": return "%s %s" % [FeintVocabulary.action("ENVIAR"), game._cell_name(order.target)]
		"interrupt": return "INTERROMPER %s" % game._cell_name(order.target)
		"assault": return "%s %s" % ["SABOTAR" if bool(order.get("sabotage", false)) else "ATACAR", game._cell_name(order.target)]
		"hero_ultimate": return game.hero_ultimate_system.button_label(team)
		# A base: o rótulo não diz O QUÊ (o rival lê isto na revelação).
		"prepare": return "PREPARAR"

		# HINO continua só do AZUL (jogador), fora da feature de ultimate pro
		# vermelho — o nome já vem pronto ("HINO DE ZARAK"), sem prefixo
		# duplicado aqui.
		"hero_anthem": return HeroAnthems.name_for(str(MatchConfig.player_hero), MatchConfig.player_anthem_index)
		_: return "MOVER %s" % game._cell_name(order.target)

## " · ESCUDO" / " · CORRIDA"… pra colar no rótulo da ação. "" se o
## arquétipo não tem variantes ou a variante não veio.
func _variant_suffix(slot: String, variant_key: String) -> String:
	if variant_key == "" or not game.TOWER_VARIANTS.get(slot, {}).has(variant_key):
		return ""
	return " · %s" % str(game.TOWER_VARIANTS[slot][variant_key].get("label", variant_key))

func _order_target_name(order: Dictionary) -> String:
	if order.is_empty():
		return "o destino"
	if order.type == "wave":
		return "a rota %s" % game._lane_name(int(order.lane))
	if order.type == "prepare":
		return "a base"
	return game._cell_name(order.target)

## A conta é `progress` (ticks FECHADOS) + `beat_fraction` (o pedaço da batida em…
## ver docs/notas/rituals__ritual_labels.md#project-progress-ratio
func _project_progress_ratio(project: Dictionary, live: bool) -> float:
	var progress := float(project.get("progress", 0))
	# OBRA COM TEMPO: o progresso já é contínuo, não soma o pedaço da virada.
	var timed: bool = game.cast_timer != null and game.cast_timer.owns(project)
	if live and not timed:
		# Quanto da virada já passou — com o COMBATE SEM RELÓGIO é a barra de
		# cast de CombatPhase (enche em cast_bar_seconds e o respiro final puxa
		# até o fim); fora dele é a conta antiga sobre BEAT_LENGTH.
		var beat_fraction: float = game.combat_phase.beat_progress()
		progress += beat_fraction
	var ratio := clampf(progress / float(game.PROJECT_TICKS), 0.0, 1.0)
	if not live:
		return ratio
	ratio = maxf(ratio, float(project.get("_peak_ratio", 0.0)))
	project["_peak_ratio"] = ratio
	return ratio

## Único jeito de BAIXAR o progresso de um ritual. Apaga o pico junto — sem
## isso a barra ficaria travada no valor antigo.
func _rewind_project_progress(project: Dictionary, value: float) -> void:
	project.progress = value
	project.erase("_peak_ratio")

## O blefe de CONSTRUÇÃO (type "feint" com slot) diz "CASTANDO TORRE" igual à obra…
## ver docs/notas/rituals__ritual_labels.md#project-action-word
func _project_action_word(project: Dictionary) -> String:
	match str(project.get("type", "")):
		"interrupt": return "Cancelando"
		"upgrade", "feint_upgrade": return "Evoluindo"
		"tower", "feint": return "Construindo"
		"capture", "feint_capture": return "Capturando"
		"profane", "feint_profane": return "Profanando"
		"sell", "feint_sell": return "Vendendo"
		"send", "feint_send": return "Enviando"
		"hero_anthem": return "Cantando"
	return "Castando"

func _project_cast_label(project: Dictionary) -> String:
	return "CANCELANDO" if project.type == "interrupt" else "EVOLUINDO TORRE" if project.type == "upgrade" or project.type == "feint_upgrade" else "CASTANDO TORRE" if project.type == "tower" or project.type == "feint" else "CAPTURANDO TORRE" if project.type == "capture" or project.type == "feint_capture" else "PROFANANDO TORRE" if project.type == "profane" or project.type == "feint_profane" else "VENDENDO TORRE" if project.type == "sell" or project.type == "feint_sell" else "ENVIANDO TORRE" if project.type == "send" or project.type == "feint_send" else "CANTANDO HINO" if project.type == "hero_anthem" else "CASTANDO RITUAL"
