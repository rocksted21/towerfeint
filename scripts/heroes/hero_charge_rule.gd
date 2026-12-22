extends RefCounted
class_name HeroChargeRule
## hero_charge_rule.gd — a RÉGUA DE CARGAS: o sublinhado vermelho debaixo do
## número de ouro, um segmento por carga de INTERROMPER.
## ver docs/notas/heroes__hero_charge_rule.md#cabecalho

const ChargePips = preload("res://scripts/ui/interrupt_charge_pips.gd")
const StatusPip = preload("res://scripts/heroes/hero_status_pip.gd")


## Quanto a régua acrescenta ABAIXO do número (folga + corpo). Zero quando não
## há carga nenhuma em jogo — aí a faixa é só o ouro.
static func height(tuning: HeroNameplateTuning, slots: int) -> float:
	if slots <= 0:
		return 0.0
	return tuning.strip_rule_lift + tuning.strip_rule_height


## Largura da régua: a do PRÓPRIO NÚMERO, com dois pisos — um absoluto e um que…
## ver docs/notas/heroes__hero_charge_rule.md#width
static func width(tuning: HeroNameplateTuning, gold_w: float, ammo: Dictionary) -> float:
	var slots: int = int(ammo.max)
	if slots <= 0:
		return 0.0
	var floor_w: float = _segment_floor(tuning, int(ammo.beats_total)) * float(slots) \
		+ tuning.strip_rule_gap * float(slots - 1)
	return maxf(gold_w, maxf(tuning.strip_rule_min_width, floor_w))


## A largura MÍNIMA de UM segmento: a que ainda deixa contar as viradas da
## recarga dentro dele. Sem isto a régua encolhia pra largura do número e cada
## virada sobrava com 2px — foi o que fez o usuário perguntar "não tá dando pra
## entender se tem 3 ou 4".
static func _segment_floor(tuning: HeroNameplateTuning, beats_total: int) -> float:
	var beats: int = maxi(beats_total, 1)
	return tuning.strip_rule_beat_width * float(beats) + tuning.strip_rule_cut * float(beats - 1)


## Desenha a régua. `left`/`top` é o canto superior esquerdo dela (já abaixo da
## folga), `total_w` a largura devolvida por `width`.
static func draw(layer: Node2D, tuning: HeroNameplateTuning, game: Node2D, team: String,
		ammo: Dictionary, left: float, top: float, total_w: float, alpha: float) -> void:
	var slots: int = int(ammo.max)
	if slots <= 0 or total_w <= 0.0:
		return
	var gap: float = tuning.strip_rule_gap
	var seg_w: float = maxf(1.0, (total_w - gap * float(slots - 1)) / float(slots))
	var seg_h: float = tuning.strip_rule_height
	var radius: float = tuning.strip_rule_radius
	var held: int = int(ammo.charges)
	var beats_done: int = int(ammo.beats_done)
	var beats_total: int = maxi(int(ammo.beats_total), 1)
	# O vermelho é o MESMO do botão de INTERROMPER (ChargePips.mark_color) — é
	# ele que amarra a régua ao botão que o jogador aperta.
	# NADA AQUI É TRANSLÚCIDO.
	# ver docs/notas/heroes__hero_charge_rule.md#opaca
	var charging: Color = ChargePips.mark_color()
	charging.a = 1.0
	var empty: Color = tuning.strip_rule_empty_color
	var ammo_node: InterruptCharges = game.interrupt_charges
	var pip_flash: float = ammo_node.pip_flash(team) if ammo_node != null else 0.0
	var ready_flash: float = ammo_node.ready_flash(team) if ammo_node != null else 0.0
	# O PISCA usa RELÓGIO DE PAREDE, e não o delta do _process.
	# ver docs/notas/heroes__hero_status_strip.md#beat
	var beat: float = sin(float(Time.get_ticks_msec()) * 0.001 * TAU * tuning.strip_ready_blink_hz) * 0.5 + 0.5
	# O pisca anda no BRILHO, não no alfa: em cima de um chão claro o alfa
	# baixo mostrava a grama no meio da carga.
	var dim: Color = charging.lerp(empty, tuning.strip_rule_dim_mix)
	var ready: Color = dim.lerp(charging, lerpf(tuning.strip_ready_blink_min, 1.0, beat))
	ready.a = 1.0
	for i in slots:
		var pos := Vector2(left + (seg_w + gap) * float(i), top)
		# Fundo apagado sempre: sem ele, "carga vazia" e "régua mais curta"
		# viram a mesma imagem.
		StatusPip.rounded_rect(layer, pos, Vector2(seg_w, seg_h), radius, empty)
		if i < held:
			var held_color: Color = ready
			if i == held - 1 and ready_flash > 0.0:
				held_color = held_color.lerp(Color.WHITE, 0.6 * ready_flash)
				held_color.a = 1.0
			StatusPip.rounded_rect(layer, pos, Vector2(seg_w, seg_h), radius, held_color)
			if i == held - 1:
				_flash_edge(layer, pos, Vector2(seg_w, seg_h), charging, alpha * 0.9 * ready_flash)
			continue
		if i != held:
			continue
		# SÓ A PRÓXIMA carga enche, uma de cada vez (ver interrupt_charges.gd).
		_flash_edge(layer, pos, Vector2(seg_w, seg_h), charging, alpha * 0.7 * pip_flash)
		if beats_done > 0:
			var step: float = (seg_w - tuning.strip_rule_cut * float(beats_total - 1)) / float(beats_total)
			var fill: float = clampf(float(beats_done) * (step + tuning.strip_rule_cut), 0.0, seg_w)
			var fill_color: Color = charging.lerp(Color.WHITE, 0.78 * pip_flash)
			fill_color.a = 1.0
			StatusPip.rounded_rect(layer, pos, Vector2(fill, seg_h), minf(radius, fill * 0.5), fill_color)
		# OS ENTALHES DAS VIRADAS, por cima de tudo.
		# ver docs/notas/heroes__hero_charge_rule.md#cuts
		_cuts(layer, tuning, pos, Vector2(seg_w, seg_h), beats_total)


## OS ENTALHES: `beats_total - 1` fios escuros ATRAVESSANDO o segmento que está…
## ver docs/notas/heroes__hero_charge_rule.md#cuts
static func _cuts(layer: Node2D, tuning: HeroNameplateTuning, pos: Vector2, size: Vector2,
		beats_total: int) -> void:
	if beats_total <= 1:
		return
	var cut_w: float = tuning.strip_rule_cut
	var step: float = (size.x - cut_w * float(beats_total - 1)) / float(beats_total)
	if step <= 0.5:
		return
	var ink: Color = tuning.strip_rule_cut_color
	var over: float = tuning.strip_rule_cut_overshoot
	for b in range(1, beats_total):
		var x: float = pos.x + (step + cut_w) * float(b) - cut_w
		layer.draw_rect(Rect2(Vector2(x, pos.y - over), Vector2(cut_w, size.y + over * 2.0)), ink, true)


## O CONTORNO DO FLASH: um fio de 1px clareado em volta do segmento — o halo…
## ver docs/notas/heroes__hero_charge_rule.md#flash-edge
static func _flash_edge(layer: Node2D, pos: Vector2, size: Vector2, base: Color, strength: float) -> void:
	if strength <= 0.01:
		return
	var edge: Color = base.lerp(Color.WHITE, 0.9)
	edge.a = strength
	layer.draw_rect(Rect2(pos - Vector2(1.0, 1.0), size + Vector2(2.0, 2.0)), edge, false, 1.0)
