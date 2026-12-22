extends Node2D
## hero_nameplate_layer.gd — a PLACA DE NOME do herói, um nó por time, filho da
## HeroLayer (ver hero_layer.gd) desenhando em cima da cabeça dele.
## ver docs/notas/heroes__hero_nameplate_layer.md#cabecalho

const TUNING: HeroNameplateTuning = preload("res://tuning/hero_nameplate_tuning.tres")
## O OURO e a VIDA embaixo do nome (2026-09-04) — arquivo próprio porque é informação…
## ver docs/notas/heroes__hero_nameplate_layer.md#statuspip
const StatusPip = preload("res://scripts/heroes/hero_status_pip.gd")
## A RÉGUA DA PLACA (2026-09-07) — quanto ela ocupa acima da cabeça.
## ver docs/notas/heroes__hero_nameplate_layer.md#platemetrics
const PlateMetrics = preload("res://scripts/heroes/hero_plate_metrics.gd")
## A COLUNA DO RITUAL — usada aqui só pra placa não nascer cortada na borda de
## cima da tela (ver _head_top / RitualColumn.plate_pull).
const RitualColumn = preload("res://scripts/rituals/ritual_column.gd")
## A fonte do TÍTULO do jogo escrevendo na placa (2026-09-04) — preload e não
## class_name pelo motivo de sempre: arquivo novo só entra no cache de classes
## globais depois de uma varredura do editor.
const NameplateText = preload("res://scripts/ui/nameplate_text.gd")
## O NOME SE RECOLHENDO enquanto o herói age (2026-09-04) — arquivo próprio
## pelo mesmo motivo do StatusPip: aqui mora o estado da placa, lá mora a
## matemática do efeito. Ver hero_nameplate_fold.gd.
const NameplateFold = preload("res://scripts/heroes/hero_nameplate_fold.gd")
## A FAIXA de ouro/cargas embaixo dos pés (2026-09-08) — ver
## hero_status_strip.gd.
const StatusStrip = preload("res://scripts/heroes/hero_status_strip.gd")
## O mesmo recuo vertical que match_renderer._draw_hero aplica no sprite (o
## herói estacionado na fileira 7 desce um pouco pra não encostar na arte da
## torre da zona sul). A placa segue a CABEÇA, então precisa do mesmo recuo.
const HOME_DROP := PlateMetrics.HOME_DROP
## _draw_hero desenha o herói centrado em pos + (0, -12): a placa parte do
## mesmo centro, senão ela flutuaria fora da cabeça.
const HERO_CENTER_Y := PlateMetrics.HERO_CENTER_Y
var match_node: Node2D = null
var team := "blue"

## "Calor" da placa: 0 parada, 1 no auge. Sobe/desce sozinho a cada frame (ver
## _process) em vez de ser um tween disparado por evento — o hino pode trocar
## de dono no meio da animação, e perseguir um alvo é imune a isso.
var _heat := 0.0
## Modo lido no frame anterior e a VIRADA em que ele começou — o prazo da
## ignição é contado em viradas (ver TUNING.ignite_beats), não em segundos.
var _mode := ""
var _mode_beat := -1
var _clock := 0.0
## CAÇA-NÍQUEL do número de ouro (ver scripts/heroes/gold_reel.gd). Um por
## placa, porque o giro é estado entre quadros e cada time tem o seu.
var _gold_reel := GoldReel.new()
## 0..1 de "a cena do INTERROMPER está no ar" — some o nome, mantém a linha de
## ouro. Ver _update_stage_hide.
var _stage_hidden := 0.0
## RECOLHIMENTO: 0 nome inteiro, 1 nome guardado (só a plaquinha de ouro/vida fica).
## ver docs/notas/heroes__hero_nameplate_layer.md#fold
var _fold := 0.0
## 0..1 de "o botão de PULAR está ocupando a faixa do nome" (2026-09-07, ver…
## ver docs/notas/heroes__hero_nameplate_layer.md#skip-button-cover
var skip_button_cover := 0.0
## SAIR DA FRENTE DA CENA DE CANCELAMENTO (2026-09-05, pedido do usuário sobre os…
## ver docs/notas/heroes__hero_nameplate_layer.md#stage-hide
var _stage_hide := StageHide.new()

## Portão de cadência do redesenho (ver ui_refresh.gd).
var _refresh := UiRefresh.new()

func _process(delta: float) -> void:
	if match_node == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var started_usec: int = profiler.now() if profiler != null else 0
	_update_stage_hide()
	_clock += delta
	var mode := _current_mode()
	if mode != _mode:
		_mode = mode
		_mode_beat = int(match_node.beat)
	var target := _target_heat(mode)
	var speed: float = TUNING.heat_attack if target > _heat else TUNING.heat_release
	_heat = move_toward(_heat, target, speed * delta)
	var fold_target := _target_fold()
	var fold_speed: float = TUNING.fold_attack if fold_target > _fold else TUNING.fold_release
	_fold = move_toward(_fold, fold_target, fold_speed * delta)
	# REDESENHO EM CADÊNCIA (2026-09-17, ver UiRefresh): no LG a placa custava
	# 3,9 ms/quadro só de texto por glifo + faixa + pinos, redesenhada 60x/s.
	if _refresh.due():
		queue_redraw()
	if profiler != null:
		profiler.add("layer:hero_nameplate_process", started_usec)

## "O herói está fazendo alguma coisa": construindo, upgradando, blefando, capturando…
## ver docs/notas/heroes__hero_nameplate_layer.md#is-acting
func _is_acting() -> bool:
	var state: Dictionary = match_node.hero_animation.get(team, {})
	return str(state.get("mode", "idle")) == "attack"

## O nome sai de cena enquanto ele age — MENOS quando a música dele está no ar.
## ver docs/notas/heroes__hero_nameplate_layer.md#target-fold
func _target_fold() -> float:
	if not TUNING.fold_enabled:
		return 0.0
	if _heat > 0.01:
		return 0.0
	# O botão de PULAR toma a faixa da palavra — ver skip_button_cover. Vem
	# ANTES de _is_acting porque durante a revelação o herói pode estar em
	# qualquer pose, e o espaço já foi prometido ao botão.
	if skip_button_cover > 0.01:
		return 1.0
	return 1.0 if _is_acting() else 0.0

## "" (parada), "anthem", "ultimate" ou "return".
func _current_mode() -> String:
	if _ultimate_active_for_team():
		return "ultimate"
	if _looter_returning():
		return "return"
	var spot: Dictionary = MusicManager.spotlight_hero()
	if spot.is_empty():
		return ""
	if str(spot.get("hero", "")).to_upper() != _hero_name():
		return ""
	return str(spot.get("mode", ""))

## O prazo é em VIRADAS (ver TUNING.ignite_beats): a placa acende na virada em que a…
## ver docs/notas/heroes__hero_nameplate_layer.md#target-heat
func _target_heat(mode: String) -> float:
	if mode.is_empty():
		return 0.0
	# O nome dourado acompanha o herói durante todo o caminho de volta, mesmo
	# depois que a faixa do ultimate já terminou.
	if mode == "return":
		return 1.0
	if int(match_node.beat) - _mode_beat >= TUNING.ignite_beats:
		# Passou o prazo: só o dono do HINO pode manter uma brasa, e só se o
		# tuning pedir (crowned_heat, zero por padrão).
		return TUNING.crowned_heat if mode == "anthem" else 0.0
	return 1.0

## Ver _stage_hide. `modulate` do nó (e não alfa em cada cor desenhada): a placa é…
## ver docs/notas/heroes__hero_nameplate_layer.md#update-stage-hide
func _update_stage_hide() -> void:
	_stage_hidden = _stage_hide.tick(CancelScene.stage_active(match_node), CancelScene.plate_hide_seconds())

func _hero_id() -> String:
	return str(MatchConfig.player_hero if team == "blue" else MatchConfig.ai_hero)

## MAIÚSCULO, mesma fonte do card da tela de herói e do grito do hino
## (MatchConfig.HERO_DISPLAY_NAMES via HeroAnthems) — nunca um 2º nome guardado
## aqui, pra não divergir.
func _hero_name() -> String:
	return HeroAnthems.hero_name_of(_hero_id())


func _ultimate_active_for_team() -> bool:
	return not match_node.hero_ultimate_active.is_empty() \
		and str(match_node.hero_ultimate_active.get("team", "")) == team


func _looter_returning() -> bool:
	if match_node.hero_lane_unit == null:
		return false
	return HeroLooter.is_returning(match_node.hero_lane_unit.unit(team))

## Canto superior esquerdo da palavra, já com a flutuação e o crescimento do auge…
## ver docs/notas/heroes__hero_nameplate_layer.md#head-top
func _head_top() -> Vector2:
	var pos: Vector2 = HeroMotion.draw_pos(match_node, team)
	var cell: Vector2i = match_node._hero_cell(team)
	var home_drop: float = HOME_DROP if cell.y >= match_node.HERO_HOME_BLUE.y else 0.0
	var renderer = match_node.renderer
	var draw_size: Vector2 = renderer.HERO_DRAW_SIZE.get(_hero_id(), renderer.HERO_DRAW_SIZE_DEFAULT)
	var center: Vector2 = pos + Vector2(0.0, HERO_CENTER_Y + home_drop)
	if _ultimate_active_for_team():
		var grown: Vector2 = draw_size * match_node.hero_ultimate_system.hero_draw_scale()
		center += match_node.hero_ultimate_system.hero_draw_offset() - Vector2(0.0, (grown.y - draw_size.y) * 0.5)
		draw_size = grown
	var bob: float = sin(_clock * TUNING.bob_speed) * TUNING.bob_amplitude
	# Não é "metade da altura do sprite": é metade MENOS a folga vazia que a arte deixa…
	# ver docs/notas/heroes__hero_nameplate_layer.md#head
	var head: float = draw_size.y * (0.5 - TUNING.head_inset_ratio)
	# A linha de ouro/vida (ver _draw_status_pip) mora ENTRE o floreio e a cabeça — sem…
	# ver docs/notas/heroes__hero_nameplate_layer.md#top
	var top: float = center.y - (head + TUNING.gap_above_head + _pip_reserved_height() + _scene_lift() - bob)
	# A PLACA NÃO NASCE CORTADA (2026-09-07).
	# ver docs/notas/heroes__hero_nameplate_layer.md#pull
	var pull: float = RitualColumn.plate_pull(match_node, PlateMetrics.plaque_top(match_node, team, top), PlateMetrics.plate_air())
	# E não nasce POR CIMA DA PLACA DO OUTRO: no INTERROMPER os dois heróis
	# ficam lado a lado a uma célula de distância (ver RitualColumn.plate_shove).
	return Vector2(center.x + RitualColumn.plate_shove(match_node, team, top + pull), top + pull)


## Centro do sprite do herói em mundo — versão enxuta de _head_top, sem o auge do…
## ver docs/notas/heroes__hero_nameplate_layer.md#hero-center
func _hero_center() -> Vector2:
	var pos: Vector2 = HeroMotion.draw_pos(match_node, team)
	var cell: Vector2i = match_node._hero_cell(team)
	var home_drop: float = HOME_DROP if cell.y >= match_node.HERO_HOME_BLUE.y else 0.0
	return pos + Vector2(0.0, HERO_CENTER_Y + home_drop)


## Quanto a placa SOBE durante a cena do blefe mordido (2026-09-07).
## ver docs/notas/heroes__hero_nameplate_layer.md#scene-lift
func _scene_lift() -> float:
	var stun = match_node.hero_stun
	if stun == null or not (stun.stunned(team) or stun.celebrating(team)):
		return 0.0
	return TUNING.status_pip_charge_size + TUNING.status_pip_gap

## Altura que a linha de ouro/vida ocupa embaixo do floreio, 0 quando ela não vai ser…
## ver docs/notas/heroes__hero_nameplate_layer.md#pip-reserved-height
func _pip_reserved_height() -> float:
	return PlateMetrics.reserved_pip_height(match_node, team)

## O bloco de cargas só ocupa espaço quando ele existe de verdade: tuning da
## placa ligado E sistema de cargas ligado na partida.
func _shows_charges() -> bool:
	return PlateMetrics.shows_charges(match_node)

func _shows_status_pip() -> bool:
	return PlateMetrics.shows_status_pip(match_node, team)

## Ver StatusStrip.flips_above_for — mesma pergunta, com o que esta camada já
## tem à mão (o renderer sabe a caixa de desenho do herói).
func _strip_flips_above() -> bool:
	var renderer = match_node.renderer
	if renderer == null:
		return false
	var draw_size: Vector2 = renderer.HERO_DRAW_SIZE.get(_hero_id(), renderer.HERO_DRAW_SIZE_DEFAULT)
	return StatusStrip.flips_above_for(match_node, team, TUNING, _hero_center(), draw_size)

## ONDE A PLACA TERMINA, EM CIMA (centro em X, topo em Y), em mundo.
## ver docs/notas/heroes__hero_nameplate_layer.md#plate-top
func plate_top() -> Vector2:
	return _head_top() - Vector2(0.0, float(maxi(1, roundi(TUNING.glyph_height))))


## A LINHA DE BASE da palavra (centro em X). É o pé da faixa que o nome ocupa —
## e, desde 2026-09-07, o pé do botão de PULAR, que mora nessa mesma faixa.
func plate_name_bottom() -> Vector2:
	return _head_top()


## O pé da plaquinha de ouro/cargas (centro em X), em mundo — o PASSAR mora
## logo abaixo dela com a base do herói ligada (2026-09-24).
func plate_strip_bottom() -> Vector2:
	var renderer = match_node.renderer
	var draw_size: Vector2 = renderer.HERO_DRAW_SIZE.get(_hero_id(), renderer.HERO_DRAW_SIZE_DEFAULT) if renderer != null else Vector2(48, 48)
	var center: Vector2 = _hero_center()
	return Vector2(center.x, StatusStrip.bottom(match_node, team, TUNING, center, draw_size))


func _draw() -> void:
	if match_node == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var started_usec: int = profiler.now() if profiler != null else 0
	_draw_content()
	if profiler != null:
		profiler.add("layer:hero_nameplate_draw", started_usec)


func _draw_content() -> void:
	var returning := _looter_returning()
	var anthem_band_dancing: bool = match_node.hero_anthem_system != null \
		and match_node.hero_anthem_system.dance_band_active()
	# HERÓI EM CAMPO (2026-09-19, pedido do usuário: "tire a plaquinha de nome,
	# gold e interromper"): com o ultimate o colocando na faixa ele é uma TROPA,
	# e a placa do dock — nome, ouro e cargas — não tem o que fazer flutuando em
	# cima de uma unidade em combate. Some inteira; volta sozinha quando ele sai.
	# ver docs/notas/heroes__hero_lane_unit.md#placa
	if match_node.hero_lane_unit != null and match_node.hero_lane_unit.hides_nameplate(team) and not returning:
		return
	# A FAIXA PRIMEIRO, e fora de qualquer saída antecipada: ela é informação de partida…
	# ver docs/notas/heroes__hero_nameplate_layer.md#bloco-19
	# Na volta, só o nome dourado acompanha o baú; a faixa de recursos continua
	# recolhida junto com o restante da placa de herói em campo.
	if not returning and not anthem_band_dancing:
		_draw_status_strip()
	# O NOME PERDE A VAGA pra faixa quando ela espelha pra cima (herói ao sul da
	# relíquia OU faixa nasceria cortada embaixo da tela — ver
	# StatusStrip.flips_above, 2026-09-10).
	# ver docs/notas/heroes__hero_nameplate_layer.md#bloco-20
	if not returning and not anthem_band_dancing and TUNING.strip_enabled and _strip_flips_above():
		return
	var word := _hero_name()
	if word.is_empty():
		return
	# TAMANHO INTEIRO de fonte (2026-09-04, ver nameplate_text.gd): a Press Start 2P é…
	# ver docs/notas/heroes__hero_nameplate_layer.md#size-px
	var size_px: int = maxi(1, roundi(TUNING.glyph_height * (1.0 + (TUNING.ignite_scale - 1.0) * _heat)))
	var width: float = NameplateText.measure(word, size_px)
	if width <= 0.0:
		return
	var height: float = float(size_px)
	# ESTACIONADO NO DOCK (2026-09-08): o herói ocioso saiu de cima da zona de construção…
	# ver docs/notas/heroes__hero_nameplate_layer.md#bloco-22
	if HeroMotion.parked(match_node, team):
		var side: float = 1.0 if team == "blue" else -1.0
		var hc: Vector2 = _hero_center()
		var pip_origin: Vector2 = Vector2(
			hc.x + TUNING.parked_pip_side_offset * side - width * 0.5,
			hc.y + TUNING.parked_pip_vertical)
		_draw_status_pip(pip_origin, width, height)
		return
	# A placa mantém os indicadores de partida, mas o nome só aparece no efeito
	# do ultimate e na volta do Saque. A música do ultimate pode continuar depois
	# que o herói já entrou em combate; por isso aqui usamos o estado da cena.
	if not _ultimate_active_for_team() and not returning:
		var idle_origin: Vector2 = _head_top() - Vector2(width * 0.5, height)
		_draw_status_pip(idle_origin, width, height)
		return
	# A palavra é ancorada pelo CENTRO em X e pela BASE em Y (a letra cresce
	# pra cima quando a placa acende, nunca pra dentro do herói).
	var origin: Vector2 = _head_top() - Vector2(width * 0.5, height)
	_drive_sweep(origin.x, width)
	var fold: float = NameplateFold.ease(_fold)
	var ink: Color = TUNING.base_color.lerp(TUNING.ignite_color, _heat)
	ink.a = lerpf(TUNING.idle_alpha, 1.0, _heat)
	# O NOME (e só ele) apaga durante a cena do cancelamento — ver
	# _update_stage_hide. A linha de ouro logo abaixo é desenhada inteira.
	var word_alpha: float = 1.0 - _stage_hidden
	ink.a *= word_alpha
	if word_alpha <= 0.01:
		_draw_status_pip(origin, width, height)
		return

	if TUNING.flourish_enabled:
		_draw_flourish(origin, width, height, fold)
	# SOMBRA primeiro (leitura por cima de qualquer chão), depois o HALO
	# crescendo por trás, e o texto por último.
	var word_shadow: Color = TUNING.shadow_color
	word_shadow.a *= word_alpha
	_draw_word(word, size_px, origin + TUNING.shadow_offset, word_shadow, 0.0, width, fold)
	if _heat > 0.01 and TUNING.glow_passes > 0:
		for i in TUNING.glow_passes:
			var step: float = float(i + 1) / float(TUNING.glow_passes)
			var halo := TUNING.ignite_color
			halo.a = TUNING.glow_alpha * _heat * (1.0 - step * 0.6) * word_alpha
			# O halo virou ANEL (a palavra repetida deslocada nas diagonais): fonte de verdade…
			# ver docs/notas/heroes__hero_nameplate_layer.md#bloco-23
			_draw_word(word, size_px, origin, halo, TUNING.glow_expand * step * _heat * height, width, fold)
	_draw_word(word, size_px, origin, ink, 0.0, width, fold)
	if not returning:
		_draw_status_pip(origin, width, height)

## OURO e VIDA do dono da placa, na linha abaixo do floreio (ver hero_status_pip.gd).
## ver docs/notas/heroes__hero_nameplate_layer.md#draw-status-strip
func _draw_status_strip() -> void:
	if not TUNING.strip_enabled:
		return
	var renderer = match_node.renderer
	if renderer == null:
		return
	var draw_size: Vector2 = renderer.HERO_DRAW_SIZE.get(_hero_id(), renderer.HERO_DRAW_SIZE_DEFAULT)
	StatusStrip.draw(self, TUNING, match_node, team, _hero_center(), draw_size, _gold_reel)


func _draw_status_pip(origin: Vector2, width: float, height: float) -> void:
	if not _shows_status_pip():
		return
	var gold: int = match_node.blue_gold if team == "blue" else match_node.red_gold
	# RESERVA DA ORDEM SELADA (2026-09-06, bug do usuário: "o dinheiro gasto com ações…
	# ver docs/notas/heroes__hero_nameplate_layer.md#reserved-gold
	var reserved_gold: int = GoldLedger.reserved_display(match_node, team)
	if reserved_gold > 0 and gold >= reserved_gold:
		gold -= reserved_gold
	var core_hp: int = match_node.blue_core if team == "blue" else match_node.red_core
	# Parte do MESMO y do floreio (ver _draw_flourish) pra os dois nunca
	# descolarem quando a placa crescer no auge do hino.
	var y: float = origin.y + height + TUNING.flourish_gap + TUNING.status_pip_gap
	if TUNING.flourish_enabled:
		y += TUNING.flourish_thickness
	# Mesma cor do floreio (ver _draw_flourish): a borda da plaquinha e o risco
	# embaixo do nome são a marca do MESMO time, não podem divergir.
	var team_color: Color = match_node.BLUE if team == "blue" else match_node.RED
	# CARGAS DE INTERROMPER (2026-09-06, pedido do usuário: "podemos colocar as cargas na…
	# ver docs/notas/heroes__hero_nameplate_layer.md#ammo
	var ammo: InterruptCharges = match_node.interrupt_charges
	var charges := 0
	var charge_max := 0
	var beats_done := 0
	var beats_total := 0
	if ammo != null and ammo.tuning.enabled:
		charges = ammo.charges(team)
		charge_max = ammo.tuning.max_charges
		# O MEDIDOR DE RECARGA em viradas INTEIRAS, não em fração (ver InterruptChargePips…
		# ver docs/notas/heroes__hero_nameplate_layer.md#left
		var left: int = ammo.cooldown_left(team)
		beats_total = maxi(1, ammo.tuning.recharge_beats)
		beats_done = beats_total if left <= 0 else clampi(beats_total - left, 0, beats_total)
	# O rolo do ouro (ver scripts/heroes/gold_reel.gd) confere o valor de
	# verdade aqui, no mesmo lugar em que ele é lido pra desenhar — assim
	# nenhuma mudança de ouro precisa avisar ninguém pra ser animada.
	_gold_reel.sync(gold, int(match_node.gold_reel_cue.get(team, 0)))
	var pip_flash: float = ammo.pip_flash(team) if ammo != null and charge_max > 0 else 0.0
	var ready_flash: float = ammo.ready_flash(team) if ammo != null and charge_max > 0 else 0.0
	StatusPip.draw_on(self, TUNING, gold, core_hp, origin.x + width * 0.5, y, _heat, team_color, charges, charge_max, beats_done, beats_total, _gold_reel, pip_flash, ready_flash)

## Desenha a palavra inteira uma vez, numa cor só (ver nameplate_text.gd — a ondulação…
## ver docs/notas/heroes__hero_nameplate_layer.md#draw-word
func _draw_word(text: String, size_px: int, origin: Vector2, color: Color, ring: float, width: float, fold: float) -> void:
	NameplateFold.draw_word(self, text, size_px, origin, width, color, _clock,
		TUNING.wave_amplitude * _heat, TUNING.wave_speed, TUNING.wave_phase, ring, fold, TUNING)

## Risco + losangos na cor do time. Some junto com o resto quando a placa
## acende? Não: ele ganha o mesmo ouro por cima, senão a "coroa" ficaria meio
## acesa meio apagada.
func _draw_flourish(origin: Vector2, width: float, height: float, fold: float) -> void:
	var team_color: Color = match_node.BLUE if team == "blue" else match_node.RED
	var color: Color = team_color.lerp(TUNING.ignite_color, _heat * 0.7)
	color.a = TUNING.flourish_alpha * lerpf(TUNING.idle_alpha, 1.0, _heat)
	var y: float = origin.y + height + TUNING.flourish_gap
	# Com o nome recolhido (ver hero_nameplate_fold.gd) o risco NÃO some junto: encolhe…
	# ver docs/notas/heroes__hero_nameplate_layer.md#center-x
	var center_x: float = origin.x + width * 0.5
	var half: float = lerpf(width * 0.5 + TUNING.flourish_overhang, TUNING.fold_flourish_width * 0.5, fold)
	var left: float = center_x - half
	var right: float = center_x + half
	draw_line(Vector2(left, y), Vector2(right, y), color, TUNING.flourish_thickness)
	var d: float = TUNING.flourish_diamond
	for x in [left, right]:
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - d, y), Vector2(x, y - d), Vector2(x + d, y), Vector2(x, y + d),
		]), color)

## Empurra o brilho corrido do shader (ver hero_nameplate.gdshader). Ele começa
## FORA da palavra e atravessa ela; entre uma passagem e outra fica parado lá
## fora, então em repouso não custa nada e não aparece.
func _drive_sweep(word_left: float, width: float) -> void:
	if material == null:
		return
	var strength: float = TUNING.sweep_strength * _heat
	material.set_shader_parameter("sweep_strength", strength)
	if strength <= 0.001:
		return
	var margin: float = TUNING.sweep_width * 2.0
	var span: float = width + margin * 2.0
	var t: float = fposmod(_clock * TUNING.sweep_cycles_per_second, 1.0)
	material.set_shader_parameter("sweep_pos", word_left - margin + span * t)
	material.set_shader_parameter("sweep_width", TUNING.sweep_width)
	material.set_shader_parameter("sweep_color", TUNING.sweep_color)
