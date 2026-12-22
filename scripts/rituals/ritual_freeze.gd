extends RefCounted
class_name RitualFreeze
## ritual_freeze.gd — pedaço de ritual_system.gd (quebra de 2026-09-08): o
## congelamento dramático (INTERROMPER, RELÍQUIA, LEILÃO), os cacos da barra
## cancelada e o descongelamento. Acessado via game.ritual_system.<método> —
## os métodos aqui continuam expostos como wrappers em ritual_system.gd pra
## ninguém de fora precisar saber que o código foi dividido.
## ver docs/notas/rituals__ritual_freeze.md#cabecalho
var game: Node2D

func _init(match_node: Node2D) -> void:
	game = match_node

const AUCTION_TUNING: AuctionPayoutTuning = preload("res://tuning/auction_payout_tuning.tres")

## Para o jogo inteiro por game.INTERRUPT_FREEZE_SECONDS (ou `seconds`, se vier).
## ver docs/notas/rituals__ritual_freeze.md#begin-dramatic-freeze
func begin_dramatic_freeze(target: Vector2i, bluff: bool = false, bluff_hero: String = "", seconds: float = -1.0, kind: String = "cancel", interrupter_hero: String = "") -> void:
	if game.freeze_until_ms > 0:
		return
	game.freeze_seq += 1
	game.freeze_bluff = bluff
	game.freeze_bluff_hero = bluff_hero
	game.freeze_interrupter_hero = interrupter_hero
	game.freeze_focus = target
	game.freeze_kind = kind
	game.freeze_started_ms = Time.get_ticks_msec()
	var duration: float = game.INTERRUPT_FREEZE_SECONDS if seconds < 0.0 else seconds
	game.freeze_until_ms = game.freeze_started_ms + int(duration * 1000.0)
	# TEM QUE SER AQUI, depois de freeze_until_ms/started_ms/kind/focus escritos — senão…
	# ver docs/notas/rituals__ritual_freeze.md#bloco-3
	game.begin_net_freeze_grace()
	game.freeze_cue = 1
	# O "puxão" é o som do TEMPO PARANDO. Na investida do INTERROMPER quem
	# para o tempo é o clique (kind "dash"); a cena de cancelamento que começa
	# ~0,4s depois no mesmo gesto NÃO toca de novo (ver InterruptDash.just_landed).
	if kind == "dash" or (kind == "cancel" and not interrupt_dash().just_landed()):
		AudioManager.play_ui("CancelarPuxao")
	# Revelação, apresentação do combate e ULTIMATE ficam de fora do duck: os
	# dois primeiros acontecem com frequência, e o último é a estrela do momento.
	if kind not in ["reveal", "combat_intro", "ultimate"]:
		MusicManager.duck_music()
	update_freeze()

func interrupt_dash() -> InterruptDash:
	return game.ritual_system.interrupt_dash

## CENA DE PAGAMENTO DO LEILÃO (Rising Sun): o vencedor paga o próprio lance e ele vai…
## ver docs/notas/rituals__ritual_freeze.md#begin-auction-payout
func begin_auction_payout(winner: String, loser: String, amount: int, cell: Vector2i) -> void:
	if game.freeze_until_ms > 0:
		return
	game.auction_payout = {"winner": winner, "loser": loser, "amount": amount, "mode": "river"}
	begin_dramatic_freeze(cell, false, "", AUCTION_TUNING.freeze_seconds, "auction")

## EMPATE no leilão: pausa curta, as moedas dos dois lances caindo pra fora
## das placas — sem rio.
func begin_auction_burn(cell: Vector2i) -> void:
	if game.freeze_until_ms > 0:
		return
	game.auction_payout = {"winner": "", "loser": "", "amount": 0, "mode": "burn"}
	begin_dramatic_freeze(cell, false, "", AUCTION_TUNING.burn_freeze_seconds, "auction")

## Guarda a barra de cast do ritual cancelado como cacos. Chamar ANTES do
## ritual ser apagado — a proporção vem do próprio projeto, e é a mesma que
## estava na tela naquele frame (ver ritual_system._project_progress_ratio).
func mark_cancelled_ritual(project: Dictionary, team: String, live: bool, payer: String = "", payer_cell: Vector2i = Vector2i(-1, -1)) -> void:
	if project.is_empty():
		return
	var bluff := str(project.get("type", "")).begins_with("feint")
	if team == "red" and game.ai_brain != null:
		game.ai_brain.note_own_ritual_interrupted(project.target)
	var reveal_text := ""
	if bluff:
		reveal_text = game._pick_taunt(game.BLUFF_CANCEL_TAUNTS, game.last_bluff_cancel_taunt)
		game.last_bluff_cancel_taunt = reveal_text
	var ratio: float = game.ritual_system._project_progress_ratio(project, live)
	var fill := 36.0 * ratio
	var shard_width := 36.0 / float(game.BAR_SHARD_COUNT)
	# De que lado da torre a barra estava quando quebrou — carimbado AQUI
	# porque o CastRing vivo é liberado no mesmo frame; a cena do cancelamento
	# não tem mais quem perguntar quando vai desenhar.
	var block_below: bool = game.ritual_system._ritual_block_below(team, project)
	var shard_y: float = CancelScene.bar_top(block_below) + CancelScene.BAR_HEIGHT * 0.5
	var shards: Array = []
	for i in range(game.BAR_SHARD_COUNT):
		var offset_x := -18.0 + shard_width * (float(i) + 0.5)
		var filled: bool = (offset_x + 18.0) < fill
		shards.append({
			"offset": Vector2(offset_x, shard_y),
			"velocity": Vector2(randf_range(-30.0, 30.0), randf_range(-78.0, -34.0)),
			"spin": randf_range(-7.0, 7.0),
			"width": shard_width,
			"filled": filled,
			"phase": randf_range(0.0, TAU),
		})
	var mark := {
		"target": project.target,
		"team": team,
		"ratio": ratio,
		"block_below": block_below,
		"bluff": bluff,
		# `word` é a palavra viva na tela ("Capturando"); `label` é a caixa
		# preta antiga, mantida só pra marcas vindas de um host mais velho.
		"word": game.ritual_system._project_action_word(project),
		"label": game.ritual_system._project_cast_label(project),
		"reveal_text": reveal_text,
		"started_ms": Time.get_ticks_msec(),
		"shards": shards,
		"live": live,
		"payer": payer,
		"payer_cell": payer_cell,
		# Onde a cena inteira é desenhada — o MEIO do footprint da torre
		# (project.target é a borda numa torre de 2-3 células), carimbado aqui
		# porque quem sabia calcular isso já foi apagado quando a cena desenha.
		"origin": game.ritual_system._project_footprint_center(project),
		# OBRA ("largo"/"estreito"): a cena derruba o andaime no lugar da barra.
		"obra": ObraAndaime.cancel_kind(game, project, live),
	}
	# SELO (evoluir/capturar/vender): a cena racha o selo no lugar da barra.
	mark.merge(CancelGlyphBreak.mark_fields(game, project, live))
	game.cancel_marks.append(mark)

func update_cancel_marks() -> void:
	if game.cancel_marks.is_empty():
		return
	var now := Time.get_ticks_msec()
	var lifetime: float = game.CANCEL_WINDUP_SECONDS + maxf(game.CANCEL_LABEL_SECONDS, game.BAR_SHATTER_SECONDS)
	var kept_marks: Array[Dictionary] = []
	kept_marks.assign(game.cancel_marks.filter(
		func(entry): return float(now - int(entry.started_ms)) / 1000.0 < lifetime
	))
	game.cancel_marks = kept_marks

func update_freeze() -> void:
	if game.freeze_until_ms == 0:
		return
	if Time.get_ticks_msec() >= game.freeze_until_ms:
		# A INVESTIDA acabou: o herói pousou. `_thaw` limpa game.interrupt_dash
		# junto com o resto do congelamento, então a cópia sai antes — é dela
		# que finish() tira pra onde ir e o que resolver.
		var landing: Dictionary = game.interrupt_dash.duplicate() if game.freeze_kind == "dash" else {}
		# A comemoração de conquista de evento não passa mais por aqui: ela
		# virou estado do herói até o fim da virada (ver EventGrab.begin).
		thaw()
		if not landing.is_empty():
			interrupt_dash().finish(landing)
		return
	# JANELA DE DECISÃO SEM PAUSA (2026-09-17, pedido do usuário): "reveal" virou
	# só o PRAZO da janela — o mundo continua rodando. O spawn já só acontece no
	# commit_orders, então não há tropa nascendo enquanto o jogador decide.
	if game.freeze_kind == "reveal":
		Engine.time_scale = game.speed_multiplier
		return
	# CARÊNCIA DE REDE: enquanto ela vale, NÃO se toca em Engine.time_scale — nem no zero…
	# ver docs/notas/rituals__ritual_freeze.md#bloco-5
	if game.net_freeze_held():
		return
	# INVESTIDA e TORRE SURGINDO: parada SECA, sem rampa — trava o mundo no
	# mesmo frame (a torre sozinha continua "viva" porque o sprite dela
	# anima em relógio de PAREDE, não em delta escalado — ver tower.gd).
	if game.freeze_kind in ["dash", "tower_rise", "tower_level_up"]:
		Engine.time_scale = 0.0
		return
	# Rampa da câmera lenta: (1-t)² desaba rápido e depois se arrasta até
	# parar. Passada a rampa o time_scale fica em 0 puro.
	var elapsed := float(Time.get_ticks_msec() - game.freeze_started_ms) / 1000.0
	update_freeze_audio(elapsed)
	if elapsed >= game.CANCEL_SLOWMO_SECONDS:
		# PARADO — mas não MUDO.
		# ver docs/notas/rituals__ritual_freeze.md#bloco-6
		Engine.time_scale = game.net_freeze_pulse.frozen_time_scale()
		return
	# A rampa conta do FIM da carência de rede, não do começo do congelamento
	# — senão ela "pularia" pro meio do caminho no frame em que a carência
	# vence. Fora do online isso não muda nada (grace sempre no passado).
	var ramp_start_ms: int = maxi(int(game.freeze_started_ms), int(game.net_freeze_grace_until_ms))
	var ramp_elapsed := float(Time.get_ticks_msec() - ramp_start_ms) / 1000.0
	var ramp: float = 1.0 - clampf(ramp_elapsed / game.CANCEL_SLOWMO_SECONDS, 0.0, 1.0)
	Engine.time_scale = maxf(ramp * ramp, 0.0)

## As quatro deixas de som da cena de cancelamento. O áudio é a única coisa
## que NÃO congela junto com o mundo — roda em velocidade normal por cima do
## quadro parado. Cada slot pode estar vazio no Inspector.
func update_freeze_audio(elapsed: float) -> void:
	# Congelamento da RELÍQUIA usa a mesma pausa mas não é esta cena: sai
	# daqui antes de tocar qualquer deixa de cancelamento.
	if game.freeze_kind != "cancel":
		return
	if game.freeze_cue < 2 and elapsed >= game.CANCEL_WINDUP_DELAY:
		game.freeze_cue = 2
		game.freeze_drone = AudioManager.play_ui("CancelarZumbido")
	if game.freeze_cue < 3 and elapsed >= game.CANCEL_WINDUP_SECONDS - game.CANCEL_SILENCE_BEFORE_IMPACT:
		game.freeze_cue = 3
		if is_instance_valid(game.freeze_drone):
			game.freeze_drone.stop()
		game.freeze_drone = null
	if game.freeze_cue < 4 and elapsed >= game.CANCEL_WINDUP_SECONDS:
		game.freeze_cue = 4
		AudioManager.play_ui("CancelarEstalo")
	# Fala do herói que EXECUTOU o INTERROMPER, numa deixa própria (senão
	# colava com "CancelarEstalo" e virava um borrão sonoro só). Se era um
	# FEINT, não houve interrupção de verdade: quem fala é só o herói que
	# blefou, na deixa abaixo, depois que o golpe revela a isca.
	if game.freeze_cue < 5 and elapsed >= game.CANCEL_WINDUP_SECONDS + game.CANCEL_VOICE_DELAY:
		game.freeze_cue = 5
		if not game.freeze_bluff:
			AudioManager.play_fala(game.freeze_interrupter_hero, "Cancelar")
	if game.freeze_cue < 6 and game.freeze_bluff and elapsed >= game.CANCEL_WINDUP_SECONDS + game.BLUFF_LAUGH_SOUND_DELAY:
		# Só quando era blefe: o adversário rindo de quem mordeu a isca. A fala
		# do interruptor foi suprimida acima; esta é a única voz da cena.
		game.freeze_cue = 6
		if AudioManager.has_fala(game.freeze_bluff_hero, "Feint"):
			AudioManager.play_fala(game.freeze_bluff_hero, "Feint")
		else:
			AudioManager.play_hero_taunt(game.freeze_bluff_hero)

## Descongela e devolve o time_scale. Chamada também no fim de jogo e ao sair
## da cena: time_scale é global do motor, e sair no meio de um congelamento
## deixaria o jogo inteiro (menu incluso) parado pra sempre.
func thaw() -> void:
	if game.freeze_until_ms == 0:
		return
	if game.freeze_kind == "reveal":
		# O prazo do congelamento e o da janela são o MESMO instante, e este
		# thaw roda antes de TurnPhase.tick — é aqui que a janela vencida fecha
		# de verdade. O banco de tempo cobra quem não entregou ANTES de zerar
		# (ver DecisionBank.on_window_closed; achado na bancada, 2026-09-16).
		if game.decision_bank != null:
			game.decision_bank.on_window_closed()
		game.reveal_until_ms = 0
		# .clear(), não `= []`: game.reveal_entries é Array[Dictionary] tipado.
		game.reveal_entries.clear()
	if game.freeze_kind == "combat_intro":
		game.combat_intro_entries.clear()
	# O rio de moedas do leilão morre com o congelamento que o segurava.
	if game.freeze_kind == "auction":
		game.auction_payout = {}
	# A duração deste congelamento foi calculada pra bater com a animação
	# "pernas surgindo" (ver TowerMarch.launch_leaving) — quando ele vence,
	# ela já acabou de verdade: vira sombra e sai andando neste mesmo quadro.
	if game.freeze_kind == "tower_rise":
		game.tower_march.finish_rising()
	game.freeze_until_ms = 0
	game.freeze_started_ms = 0
	if game.net_freeze_pulse != null:
		game.net_freeze_pulse.reset()
	game.freeze_focus = Vector2i(-1, -1)
	game.freeze_cue = 0
	game.freeze_bluff = false
	game.freeze_bluff_hero = ""
	game.freeze_interrupter_hero = ""
	var was_dash: bool = game.freeze_kind == "dash"
	var ended_kind: String = game.freeze_kind
	game.interrupt_dash = {}
	# game.event_grab NÃO é limpo aqui: a comemoração de evento dura até o fim
	# da virada, não só o tempo de um congelamento.
	game.freeze_kind = "cancel"
	if not game.floating_alerts.is_empty():
		var kept: Array[Dictionary] = []
		kept.assign(game.floating_alerts.filter(func(a): return not bool(a.get("expire_with_freeze", false))))
		game.floating_alerts = kept
	# A INVESTIDA não desfaz o duck: a cena de cancelamento começa no frame
	# seguinte e ducka de novo. Quem desfaz nesse caminho é InterruptDash.finish().
	if not was_dash:
		MusicManager.unduck_music()
	if is_instance_valid(game.freeze_drone):
		game.freeze_drone.stop()
	game.freeze_drone = null
	# game.speed_multiplier, não 1.0 fixo: senão o botão de 3x "descolava"
	# toda vez que o INTERROMPER descongelasse o jogo.
	Engine.time_scale = game.speed_multiplier
	# BAÚ SURPRESA: fim da revelação entrega o prêmio; fim das moedas do leilão
	# abre a revelação (ver UltChest.on_thaw). Por último: pode congelar de novo.
	if game.ult_chest != null:
		game.ult_chest.on_thaw(ended_kind)
