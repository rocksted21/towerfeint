extends RefCounted
class_name CoreStatusPip
## core_status_pip.gd — o OURO e as CARGAS DE INTERROMPER de um time,
## desenhados no VÃO DA DOCK, logo abaixo da barra de vida do núcleo.
## ver docs/notas/rendering__core_status_pip.md#cabecalho

const NameplateText = preload("res://scripts/ui/nameplate_text.gd")
const ChargePips = preload("res://scripts/ui/interrupt_charge_pips.gd")
const GoldLedger = preload("res://scripts/match/gold_ledger.gd")
const StatusPip = preload("res://scripts/heroes/hero_status_pip.gd")
## A PALETA vem do tuning da placa do herói, e não de campos novos aqui: é a
## MESMA plaquinha, só que mudou de endereço. Duas fontes pra cor do ouro
## divergiriam no dia em que uma das duas for mexida no Inspector.
const PLATE: HeroNameplateTuning = preload("res://tuning/hero_nameplate_tuning.tres")

## O caça-níquel do ouro (scripts/heroes/gold_reel.gd) precisa de estado entre quadros…
## ver docs/notas/rendering__core_status_pip.md#reels
static var _reels := {}
static var _owner := 0

static func release_cache() -> void:
	_reels.clear()
	_owner = 0


## A plaquinha está morando no núcleo? É a MESMA pergunta que
## HeroPlateMetrics.shows_status_pip faz pra tirar a plaquinha da cabeça do
## herói — uma chave só, pra nunca aparecer nos dois lugares (ou em nenhum).
static func enabled() -> bool:
	return PLATE.status_pip_enabled and PLATE.status_pip_at_core


## `center` é o centro do núcleo JÁ TREMIDO (ver CoreGate._draw_core): a
## plaquinha sacode junto com a arte e com a barra, senão a pancada denunciaria
## que são três peças soltas e não uma coluna só.
static func draw(game: Node2D, canvas: CanvasItem, tuning: Resource, team: String, center: Vector2, team_color: Color) -> void:
	if not enabled() or not bool(tuning.pip_enabled):
		return
	var width: float = maxf(float(tuning.bar_width), 8.0)
	var pad := Vector2(PLATE.status_pip_plaque_pad_x, PLATE.status_pip_plaque_pad_y)
	var inner: float = maxf(width - pad.x * 2.0, 4.0)

	# ─── O que vai na linha ───
	var gold: int = _gold(game, team)
	var gold_text := "%d" % gold
	var size_px: int = maxi(1, roundi(tuning.pip_gold_size))
	var gold_w: float = NameplateText.measure(gold_text, size_px)

	var charge_max := 0
	var charges := 0
	var beats_done := 0
	var beats_total := 0
	var ammo: InterruptCharges = game.interrupt_charges
	if PLATE.status_pip_charges_enabled and ammo != null and ammo.tuning.enabled:
		charge_max = ammo.tuning.max_charges
		charges = ammo.charges(team)
		var left: int = ammo.cooldown_left(team)
		beats_total = maxi(1, ammo.tuning.recharge_beats)
		beats_done = beats_total if left <= 0 else clampi(beats_total - left, 0, beats_total)

	var gap: float = float(tuning.pip_group_gap)
	var mark: float = _charge_size(tuning, charge_max, inner - gold_w - gap)
	var meter_h: float = float(tuning.pip_charge_meter_height)
	var meter_gap: float = float(tuning.pip_charge_meter_gap)
	var charge_w: float = ChargePips.row_width(charge_max, mark, tuning.pip_charge_spacing) if charge_max > 0 else 0.0
	var charge_h: float = ChargePips.row_height(mark, meter_h, meter_gap) if charge_max > 0 else 0.0

	var content_w: float = gold_w + (gap + charge_w if charge_max > 0 else 0.0)
	var box_h: float = maxf(float(size_px), charge_h)
	# A caixa NUNCA encolhe abaixo da barra (é a simetria pedida) e só cresce se
	# o conteúdo estourar — ouro de 4 dígitos, por exemplo. Crescer é melhor que
	# cortar: número cortado é número mentiroso.
	var box_w: float = maxf(content_w, inner)
	var left: float = center.x - box_w * 0.5
	var top: float = center.y + float(tuning.pip_offset_y) + pad.y

	if PLATE.status_pip_plaque_enabled:
		StatusPip.draw_plaque(canvas, PLATE, left, top, box_w, box_h, team_color, 0.0)

	# O conteúdo é CENTRADO na caixa (a caixa é maior que ele por causa da
	# simetria), e cada bloco é centrado na vertical: o selo de carga é mais
	# alto que os dígitos, e alinhar pelo topo deixaria a linha torta.
	var cursor: float = center.x - content_w * 0.5
	var mid: float = top + box_h * 0.5
	var gold_pos := Vector2(cursor, mid - float(size_px) * 0.5)
	var charge_left: float = cursor + gold_w + gap
	var charge_top: float = mid - charge_h * 0.5

	var alpha: float = PLATE.status_pip_alpha
	var shade: Color = PLATE.shadow_color
	shade.a *= alpha
	var off: Vector2 = PLATE.shadow_offset
	var reel := _reel(game, team)
	reel.sync(gold, int(game.gold_reel_cue.get(team, 0)))

	# SOMBRA de tudo primeiro — a plaquinha é escura, mas o fio de sombra é o
	# que segura o dígito contra ela quando o ouro fica dourado claro.
	reel.draw(gold_pos + off, size_px, shade, func(text: String, at: Vector2, color: Color) -> void:
		NameplateText.draw(canvas, text, size_px, at, color))
	if charge_max > 0:
		ChargePips.draw_row_shadow(canvas, charge_left + off.x, charge_top + off.y, mark, tuning.pip_charge_spacing, charge_max, shade)

	# DEVENDO = VERMELHO, mesma regra da plaquinha do herói (ver
	# hero_status_pip.gd): o saldo pode ficar negativo desde a aposta espelhada,
	# e o sinal de "-" sozinho é pequeno demais pra anunciar isso.
	var ink: Color = PLATE.status_pip_debt_color if gold < 0 else PLATE.status_pip_gold_color
	ink.a = alpha
	reel.draw(gold_pos, size_px, ink, func(text: String, at: Vector2, color: Color) -> void:
		NameplateText.draw(canvas, text, size_px, at, color))

	if charge_max > 0:
		# A cor vem do BOTÃO do dock (ChargePips.mark_color) — é ela que amarra
		# o selo daqui ao botão de INTERROMPER que o jogador aperta.
		var tint: Color = ChargePips.mark_color()
		tint.a = alpha
		var pip_flash: float = ammo.pip_flash(team)
		var ready_flash: float = ammo.ready_flash(team)
		# Medidor ESPALHADO pela fileira inteira, igual ao do dock: aqui a
		# fileira é larga e fixa, então a régua contínua é legível — foi o
		# desenho que o usuário aprovou no botão em 2026-09-07.
		ChargePips.draw_row(canvas, charge_left, charge_top, mark, tuning.pip_charge_spacing,
			charges, charge_max, beats_done, beats_total, tint, PLATE.status_pip_charge_empty_alpha,
			meter_h, meter_gap, tint, true, pip_flash, ready_flash)


## O OURO já com a RESERVA da ordem selada descontada — a mesma conta da plaquinha do…
## ver docs/notas/rendering__core_status_pip.md#gold
static func _gold(game: Node2D, team: String) -> int:
	var gold: int = game.blue_gold if team == "blue" else game.red_gold
	var reserved: int = GoldLedger.reserved_display(game, team)
	if reserved > 0 and gold >= reserved:
		gold -= reserved
	return gold


## O selo de carga ENCOLHE pra fileira caber na largura da barra.
## ver docs/notas/rendering__core_status_pip.md#charge-size
static func _charge_size(tuning: Resource, slots: int, room: float) -> float:
	var want: float = float(tuning.pip_charge_size)
	if slots <= 0:
		return want
	var spacing: float = float(tuning.pip_charge_spacing)
	var fits: float = (room - spacing * float(slots - 1)) / float(slots)
	return clampf(fits, float(tuning.pip_charge_size_min), want)


static func _reel(game: Node2D, team: String) -> GoldReel:
	var id: int = game.get_instance_id()
	if _owner != id:
		_owner = id
		_reels.clear()
	if not _reels.has(team):
		_reels[team] = GoldReel.new()
	return _reels[team]


## A camada do núcleo consulta isto para continuar redesenhando somente pelo
## tempo da roleta do ouro, em vez de manter a barra inteira acordada sempre.
static func has_active_reel(game: Node2D) -> bool:
	if _owner != game.get_instance_id():
		return false
	for reel in _reels.values():
		if (reel as GoldReel).spinning():
			return true
	return false


static func has_active_charge_flash(game: Node2D) -> bool:
	if not enabled() or not PLATE.status_pip_charges_enabled:
		return false
	var ammo: InterruptCharges = game.interrupt_charges
	if ammo == null or not ammo.tuning.enabled:
		return false
	return ammo.pip_flash("blue") > 0.0 or ammo.pip_flash("red") > 0.0 \
		or ammo.ready_flash("blue") > 0.0 or ammo.ready_flash("red") > 0.0
