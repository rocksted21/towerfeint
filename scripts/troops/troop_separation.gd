class_name TroopSeparation
## troop_separation.gd — O ESPAÇO DE CADA CORPO (2026-09-17). Colisão macia
## 2D entre tropas: quem se sobrepõe é empurrado na vertical E no eixo da
## marcha; quem está brigando é âncora e só abre na vertical.
## Saiu de TroopPathing._apply_wide_separation, que agora só repassa.
## ver docs/notas/troops__troop_separation.md#cabecalho

const TUNING = preload("res://tuning/troop_separation_tuning.tres")

## Teto de raio que um corpo especial (ver TORRE MARCHANDO) pode carregar,
## só pra dimensionar a janela de busca de vizinhos (ver _scan).
const MAX_OTHER_RADIUS_PIXELS := 40.0

static func apply(game: Node2D, ts, pathing, troop: Dictionary, delta: float) -> void:
	if not TUNING.enabled:
		return
	var now: float = float(game.animation_clock)
	if not troop.has("_sep_push") or now >= float(troop.get("_sep_next_scan_at", -1.0)):
		_scan(game, ts, pathing, troop, now)
	var push: Vector2 = troop.get("_sep_push", Vector2.ZERO)
	if push.is_zero_approx():
		return
	var row_span: float = pathing._row_span(troop)
	# Vertical: wide_offset é 0..1 sobre a lane inteira, por isso a divisão pelo span.
	var mine: float = float(troop.get("wide_offset", 0.0))
	var desired: float = mine + clampf(push.y, -1.0, 1.0) * TUNING.speed_rows_per_second * delta / row_span
	desired = clampf(desired, 0.0, 1.0)
	# Quem limita a altura é o `clamp_to_home` abaixo — ele já conhece o trilho,
	# o corredor e a metade. Clampar aqui pela metade crua empurrava pra dentro
	# a tropa que nasceu colada na borda do campo.
	# O corredor largo é EMPRÉSTIMO COM PRAZO (2026-09-17, ver TroopBodyCorridor),
	# e só é pedido quando o corpo REALMENTE não tem pra onde ir dentro do
	# trilho. Abrir a cada encostão era o que dissolvia o trilho no primeiro
	# segundo de vida da leva e acabava empilhando todo mundo na mesma altura.
	# ver docs/notas/troops__troop_body_corridor.md#cabecalho
	var confined: float = TroopBandLock.clamp_to_home(game, ts, troop, desired)
	if not is_equal_approx(confined, desired):
		TroopBodyCorridor.open(game, troop)
		confined = TroopBandLock.clamp_to_home(game, ts, troop, desired)
	troop["wide_offset"] = confined
	# Eixo da marcha: x está em células.
	if not is_zero_approx(push.x):
		troop.x = float(troop.x) + clampf(push.x, -1.0, 1.0) * TUNING.speed_cols_per_second * delta

## Raio do corpo desta tropa em px. TORRE MARCHANDO (ver TowerMarch): o corpo é
## muito maior que uma tropa comum, e usar o raio padrão fazia todo mundo
## afundar nela — carrega o próprio raio em "separation_radius_px" (ver
## TowerMarch._launch/tower_march_tuning.gd#body-radius-pixels).
## ver docs/notas/troops__troop_separation.md#radius-for
static func _radius_for(troop: Dictionary) -> float:
	return float(troop.get("separation_radius_px", TUNING.body_radius_pixels))

static func _scan(game: Node2D, ts, pathing, troop: Dictionary, now: float) -> void:
	var radius: float = _radius_for(troop)
	var cell: float = float(game.CELL)
	var row_span: float = pathing._row_span(troop)
	var mine_off: float = float(troop.get("wide_offset", 0.0))
	# ÂNCORA = está brigando ou seguindo uma rota de reposicionamento própria;
	# por isso não é empurrada para trás no eixo da marcha. Na vertical ela abre
	# espaço como qualquer corpo.
	var dodging: bool = TroopBandDodge.dodging(troop)
	var anchored: bool = dodging or (TUNING.engaged_is_anchor and ts._is_engaged(troop))
	# CORPO OVAL (2026-09-24): o sprite é mais alto que largo, e o y-sort põe a
	# cabeça de quem está embaixo sobre os pés de quem está em cima. A distância
	# vertical conta encolhida por este fator, então a folga em Y é maior.
	# ver docs/notas/troops__troop_separation.md#corpo-oval
	var vscale: float = maxf(TUNING.vertical_radius_scale, 1.0)
	var march_sign: float = 1.0 if str(troop.get("team", "")) == "blue" else -1.0
	# O índice do quadro responde a própria posição: era uma varredura O(n) só
	# pra isso, por tropa, por scan. ver docs/notas/troops__troop_neighbors.md
	var mine_index: int = TroopNeighbors.index_of(troop)
	if mine_index < 0:
		for troop_index in game.troops.size():
			if is_same(game.troops[troop_index], troop):
				mine_index = troop_index
				break
	var push := Vector2.ZERO
	# JANELA: o filtro desta rotina é `|dx| >= diameter` — meia célula. Pedir a
	# faixa ao índice é exatamente o mesmo corte, sem visitar as outras 75
	# tropas. Pega TODO MUNDO (time e lane não são filtro aqui, de propósito).
	# O raio do OUTRO corpo so se sabe apos olhar cada candidato (ver TORRE
	# MARCHANDO acima) -- a janela usa o pior caso (MAX_OTHER_RADIUS_PIXELS)
	# pra nao perder um corpo grande que caberia no raio real da dupla.
	var candidates: Array = TroopNeighbors.near_x_all(game, float(troop.x), (radius + MAX_OTHER_RADIUS_PIXELS) / cell)
	# Índice DESLIGADO: `near_x_all` devolve `game.troops` inteiro, e aí a
	# posição no laço JÁ É o índice — a trilha de revert volta a ser exatamente
	# o laço antigo, sem varredura extra pra descobrir índice.
	var indexed: bool = TroopNeighbors.active()
	for slot in candidates.size():
		var other: Dictionary = candidates[slot]
		var other_index: int = TroopNeighbors.index_of(other) if indexed else slot
		if is_same(other, troop) or ts._group_count(other) <= 0:
			continue
		if str(other.get("outro", "")) != "" or str(other.get("intro", "")) != "":
			continue
		# Corpo da metade vizinha: empurra, mas só na vertical (ver
		# TUNING.separate_across_grids). Sem isso os dois lados se encaixavam um
		# no outro exatamente em cima do vão central.
		var cross_grid: bool = not TroopBandLock.same_grid(game, troop, other, ts)
		if cross_grid and not TUNING.separate_across_grids:
			continue
		var diameter: float = radius + _radius_for(other)
		var dx: float = (float(troop.x) - float(other.x)) * cell
		if absf(dx) >= diameter:
			continue
		var dy: float = (mine_off - clampf(float(other.get("wide_offset", 0.0)), 0.0, 1.0)) * row_span * cell
		if absf(dy) >= diameter * vscale:
			continue
		dy /= vscale
		var dist: float = sqrt(dx * dx + dy * dy)
		var overlap: float = diameter - dist
		if overlap <= 0.0:
			continue
		var dir: Vector2
		if dist < 0.5:
			# Mesmo pixel: índice estável da fila decide o lado, sem sorteio.
			dir = Vector2(0.0, 1.0 if mine_index > other_index else -1.0)
		else:
			dir = Vector2(dx, dy) / dist
		if cross_grid:
			# A metade vizinha não manda na minha marcha: só abre espaço no Y.
			dir.x = 0.0
			if is_zero_approx(dir.y):
				dir.y = 1.0 if mine_off >= clampf(float(other.get("wide_offset", 0.0)), 0.0, 1.0) else -1.0
		elif anchored and not (dodging and _yields_back(ts, troop, other, dir, march_sign)):
			# Âncora: nunca sai do alcance do golpe; o outro é quem recua.
			dir.x = 0.0
			if is_zero_approx(dir.y):
				dir.y = 1.0 if mine_index > other_index else -1.0
		push += dir * minf(overlap / radius, 1.0)
	troop["_sep_push"] = push
	troop["_sep_next_scan_at"] = TroopAttackStagger.next_scan_at(now, troop, TUNING.rescan_seconds, "wide_separation")

## QUEM DESVIA NÃO ENTRA NO CORPO DO ALIADO DA FRENTE (2026-09-24): o desvio é
## âncora no x pra não travar ao lado de uma BRIGA; aliado que só está andando
## na frente não é briga — aí quem vem atrás cede no x como qualquer marcha.
## ver docs/notas/troops__troop_separation.md#desvio-cede-ao-aliado
static func _yields_back(ts, troop: Dictionary, other: Dictionary, dir: Vector2, march_sign: float) -> bool:
	if not TUNING.dodger_yields_to_ally_ahead:
		return false
	if str(other.get("team", "")) != str(troop.get("team", "")) or ts._is_engaged(other):
		return false
	# Só o empurrão pra TRÁS (o outro está à frente na marcha).
	return dir.x * march_sign < 0.0
