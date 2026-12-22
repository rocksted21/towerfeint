extends RefCounted
class_name AIInterruptWatch
## ai_interrupt_watch.gd — o INTERROMPER da IA dentro do COMBATE (2026-09-06).
## ver docs/notas/rituals__ai_interrupt_watch.md#cabecalho

const TUNING: AIInterruptTuning = preload("res://tuning/ai_interrupt_tuning.tres")
const RecordingScript := preload("res://scripts/rituals/recording_script.gd")

var game: Node2D

## Virada em que o relógio de reação atual foi sorteado. -1 = nenhuma ainda.
var _beat := -1

## Segundos que ainda faltam pra ela terminar de LER o ritual do jogador. Só
## corre enquanto existe um ritual pra ler (ver tick).
var _think_left := 0.0

## Já decidiu nesta virada? Uma decisão por virada, igual ao jogador — que tem
## uma janela e um combate por virada. Recusar também É decidir: uma IA que
## reavalia a cada quadro acabaria cancelando por sorteio de ruído.
var _decided := false
var _forced_debug_beat := -1
var _was_forced_tutorial := false

## Já armou o relógio da mordida da aula nesta virada? (ver tutorial_bite_delay_seconds)
var _bite_delay_armed := false
## Roteiro de gravação do vídeo (criado na 1ª virada em que estiver ligado).
var _recording = null


func _init(match_node: Node2D) -> void:
	game = match_node


## Quando o blefe azul apareceu pra mordida da aula (relógio de parede). -1 = não.
var _forced_seen_ms := -1


## A MORDIDA DA AULA NÃO PODE FALHAR (2026-09-26, "tutorial travou"): passado
## o prazo, cancela o blefe direto, sem depender do herói dela achar caminho.
func _forced_bite_fallback() -> bool:
	var project: Dictionary = game.ritual_system._project("blue")
	if project.is_empty() or not str(project.get("type", "")).begins_with("feint"):
		_forced_seen_ms = -1
		return false
	var now := Time.get_ticks_msec()
	if _forced_seen_ms < 0:
		_forced_seen_ms = now
		return false
	var wait: float = TUNING.tutorial_bite_delay_seconds + TUNING.tutorial_bite_fallback_seconds
	if float(now - _forced_seen_ms) / 1000.0 < wait:
		return false
	var ammo = game.interrupt_charges
	if ammo != null and not ammo.can_spend("red"):
		ammo._grant("red", 1)
	var order := {"type": "interrupt", "target": project.get("target", Vector2i(-1, -1)), "cost": 0}
	if not game.ritual_progress._try_resolve_interrupt("red", order, true):
		return false
	game.ritual_system._set_pending_interrupt("red", {})
	if str(game.red_active.get("type", "")) == "interrupt":
		game.red_active = {}
	_forced_seen_ms = -1
	_decided = true
	return true


func tick(delta: float) -> void:
	# HERÓI EM CAMPO: o INTERROMPER dorme, a IA também não morde (ver hero_field.gd).
	if game.hero_field_on():
		return
	# A dança do HINO suspende INTERROMPER para os dois lados, inclusive a IA.
	if game.hero_anthem_system != null and game.hero_anthem_system.dance_band_active():
		return
	# ROTEIRO DE GRAVAÇÃO: quem decide a mordida é o roteiro, não o cérebro.
	if RecordingScript.active():
		if _recording == null:
			_recording = RecordingScript.new(game)
		_recording.tick(delta)
		return
	# A aula do MENTIR é uma regra do tutorial, não uma decisão da dificuldade da
	# IA. Em especial, o jogador pode ter escolhido "Fácil" e ainda assim precisa
	# ver a mordida para aprender o resultado do blefe.
	var forced_tutorial: bool = game.first_match_coach != null and game.first_match_coach.force_ai_interrupt()
	# A guia pode transformar a etapa em MENTIR no meio da mesma virada, depois
	# de a IA já ter decidido que não havia nada para interromper. Reabre a
	# decisão exclusivamente para a mordida didática e inicia o relógio limpo.
	if forced_tutorial and not _was_forced_tutorial:
		_decided = false
		_bite_delay_armed = false
		_think_left = 0.0
	_was_forced_tutorial = forced_tutorial
	# Chave de obra (Opções → DEBUG): a IA segue construindo, só não derruba
	# o ritual do jogador.
	if not forced_tutorial and (MatchDebug.ai_never_interrupts or not TUNING.enabled):
		return
	# Só a IA DIFÍCIL tem cérebro (ver ritual_system._choose_enemy_order); na
	# fácil quem decide é a cadeia de prioridade, que nunca teve INTERROMPER.
	# EXCEÇÃO: a mordida obrigatória do tutorial não depende do cérebro nem da
	# dificuldade selecionada.
	if (game.ai_brain == null and not forced_tutorial) or (not MatchConfig.ai_is_hard() and not forced_tutorial):
		return
	# ONLINE: o "red" é o outro celular, não a IA. Vale pro host e pro cliente.
	# EXCEÇÃO — PARTIDA DE ENSINO (2026-09-09, relato do usuário: "na hora do
	# mentir do novato, o p2 não está mordendo a isca"): ali o vermelho É a IA
	# (dock trancado, ver teaching_puppet.gd), e era ESTE early-return que
	# matava a mordida. No SOLO a mordida do blefe sempre saiu por aqui — o
	# INTERROMPER REATIVO, dentro do combate, que é quando o ritual azul está
	# aceso pra ler — e não pela escolha de ordem da virada. Desligar o watch no
	# online desligava a lição junto.
	if game.net_match != null and game.net_match.active() and not TeachingPuppet.active(game) and not forced_tutorial:
		return
	# LEILÃO aberto congela os dois lados (mesma regra de _commit_orders).
	if not game.capture_contest.is_empty():
		return
	# CANCELAR É VERBO DE BATALHA, dos dois lados: com o mundo parado e a
	# intenção do rival exposta na tela, cancelar seria de graça (ver
	# TurnPhase.can_interrupt pro argumento inteiro, que vale igual pra ela).
	if game.turn_phase != null and game.turn_phase.deciding():
		return
	if forced_tutorial and _forced_bite_fallback():
		return
	if game.beat != _beat:
		_beat = int(game.beat)
		_decided = false
		_bite_delay_armed = false
		_think_left = randf_range(TUNING.think_seconds_min, TUNING.think_seconds_max)
		if forced_tutorial and _forced_debug_beat != int(game.beat):
			_forced_debug_beat = int(game.beat)
	if _decided:
		return
	# O relógio de reação só anda quando há ritual aceso pra ler — antes disso não há…
	# ver docs/notas/rituals__ai_interrupt_watch.md#bloco-2
	if not forced_tutorial and game.hero_stun != null and game.hero_stun.stunned("red"):
		return
	if not forced_tutorial and game.ritual_system.interrupt_default_target("red") == Vector2i(-1, -1):
		return
	# A aula tinha tempo de reação ZERO: no instante em que o Feint virava um
	# projeto visível, a mordida saía no MESMO frame. Agora deixa o blefe ser
	# visto por quatro segundos (ver tutorial_bite_delay_seconds) — só arma o
	# relógio na primeira vez que o projeto aparece, pra não empurrar o prazo
	# a cada quadro.
	if forced_tutorial and not game.ritual_system._project("blue").is_empty() and not _bite_delay_armed:
		_think_left = TUNING.tutorial_bite_delay_seconds
		_bite_delay_armed = true
	_think_left -= delta
	if _think_left > 0.0:
		return
	# A MORDIDA OBRIGATÓRIA DA AULA passa por cima das duas recusas abaixo. O
	# `expected` do INTERROMPER é a conta de aposta da IA e fica NEGATIVO quando
	# ela desconfia de blefe (é o certo — o blefe está funcionando!); numa aula
	# isso é justamente o que não pode acontecer. Ver
	# FirstMatchCoach.force_ai_interrupt.
	var forced: bool = forced_tutorial
	var option: Dictionary = {}
	# No tutorial, a mordida montada à mão tem prioridade absoluta. Antes ela só
	# era usada quando reactive_interrupt_option() voltava vazio; se o cérebro
	# devolvesse qualquer outra leitura, a ordem obrigatória podia ser perdida.
	if forced:
		var bite: Dictionary = TeachingPuppet.forced_bite(game)
		if not bite.is_empty():
			option = {"order": bite, "expected": 0.0, "cost": int(bite.get("cost", 0))}
	# Fora da mordida forçada (ou enquanto ela ainda não tem um projeto azul para
	# morder), a IA continua usando exatamente o seletor reativo normal.
	if option.is_empty() and game.ai_brain != null:
		option = game.ai_brain.reactive_interrupt_option()
	if option.is_empty() or (not forced and float(option.get("expected", 0.0)) < TUNING.min_expected_value):
		# UMA decisão por virada é a regra — mas a mordida da aula não pode
		# "decidir que não" só porque o ritual azul ainda não acendeu neste
		# quadro. Sem carimbar `_decided`, ela volta a tentar no quadro
		# seguinte, dentro da MESMA virada, e morde assim que houver o que
		# cancelar.
		_decided = not forced
		return
	# O relógio sorteado nunca pode fazer a IA chegar depois da última tropa:
	# o movimento pode ter encerrado o campo neste mesmo quadro, antes deste tick.
	# A mordida obrigatória da aula conserva seu fluxo próprio.
	if not forced and (game.combat_phase == null or not game.combat_phase.running() or game.combat_phase.field_clear()):
		_decided = true
		return
	# DECIDIU SIM, mas o herói dela ainda está a caminho de cumprir a ordem desta virada.
	# ver docs/notas/rituals__ai_interrupt_watch.md#bloco-3
	# ...e o herói ocupado também não segura a mordida da aula: largar a obra é
	# EXATAMENTE o preço que ele paga por ter acreditado no blefe.
	if not game.red_active.is_empty() and not forced:
		_think_left = TUNING.retry_seconds
		return
	_decided = true
	var order: Dictionary = option["order"]
	game.red_active = order
	if not game.ritual_system._begin_order(order, "red"):
		# Sem espaço pra encostar agora (o tabuleiro andou entre a decisão e
		# aqui). _begin_order já escreveu o "SEM ESPAÇO" em game.status; só
		# desfazemos a ordem pra ela não ficar com um herói apontado pro nada.
		game.red_active = {}
