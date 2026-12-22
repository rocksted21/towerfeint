extends RefCounted
class_name TroopBandLock
## troop_band_lock.gd — A TRAVA DE FAIXA (2026-09-14, pedido do usuário: "ao
## construir a torre eu decido em que grid a tropa nasce, mas conforme ela
## anda ela sai do grid e vai pros outros. Vamos travar a tropa naquele grid —
## ela não precisa andar em linha reta, mas dentro daquele raio de 32 pixels.
## E agora sim o elite vai brilhar podendo furar essa regra").
##
## A faixa deixa de ser sugestão e vira TRILHO: a leva nasce numa das DUAS
## faixas (ver march_band.gd) e morre nela. A ELITE é a exceção: ela anda solta e
## luta pela altura de AGORA (ver `free_roams`/`band_of` e GAME_DESIGN §19.2).
## ver docs/notas/troops__troop_band_lock.md#cabecalho
const TUNING: TroopBandLockTuning = preload("res://tuning/troop_band_lock_tuning.tres")
const TroopCoreApproach := preload("res://scripts/troops/troop_core_approach.gd")
## O CollisionShape2D dos corpos de tropa usa raio 8 px (ver cenas/Tropas). A
## margem mantém o centro do corpo dentro do trilho enquanto ele contorna.
const TROOP_BODY_RADIUS_PIXELS := 12.0

## Slot especial da elite (ver TUNING.elite_ignores_lock).
const FREE_SLOT := "melee_especial"


## Metade da coleira, na unidade de `wide_offset` (0..1 cobre a lane larga
## inteira, que tem FIELD_SPAN fileiras de CELL pixels).
## CACHE (2026-09-14, queda de FPS): roda por tropa por quadro em
## `clamp_to_home`/`apply`/`_steer` e varria a lista de faixas toda vez. As
## entradas são duas consts e três knobs de Inspector — só recalcula quando uma
## delas muda.
## ver docs/notas/troops__troop_band_lock.md#cache-da-coleira
static var _half_cache := -1.0
static var _half_cache_pixels := INF
static var _half_cache_clearance := INF
static var _half_cache_lane := INF
static var _half_cache_gap := INF

static func half(game: Node2D) -> float:
	var lane_pixels: float = maxf(float(game.CELL) * float(game.FIELD_SPAN), 1.0)
	# O teto é a distância entre ALTURAS DE MARCHA vizinhas — não entre faixas.
	# Com o sub-trilho ligado (ver MarchBand#sub-trilho) uma faixa tem DUAS
	# alturas, e deixar a coleira medir a faixa inteira era o mesmo que não ter
	# sub-trilho: os dois trilhos se invadiam e os corpos voltavam a empilhar.
	# ver docs/notas/troops__troop_band_lock.md#folga-entre-trilhos
	var gap: float = MarchBand.min_march_gap()
	if _half_cache >= 0.0 and TUNING.lock_pixels == _half_cache_pixels \
			and TUNING.neighbor_clearance_pixels == _half_cache_clearance \
			and lane_pixels == _half_cache_lane and gap == _half_cache_gap:
		return _half_cache
	_half_cache_pixels = TUNING.lock_pixels
	_half_cache_clearance = TUNING.neighbor_clearance_pixels
	_half_cache_lane = lane_pixels
	_half_cache_gap = gap
	var requested_half := clampf(TUNING.lock_pixels * 0.5 / lane_pixels, 0.0, 0.5)
	# Reserva um corredor visível entre os limites de movimento dos trilhos.
	var clearance_half := TUNING.neighbor_clearance_pixels * 0.5 / lane_pixels
	var safe_half := maxf(gap * 0.5 - clearance_half, 0.0)
	_half_cache = minf(requested_half, safe_half)
	return _half_cache


## A faixa onde esta tropa nasceu. Quem veio de antes do carimbo (ou de um
## caminho que não passa pelo berço, como a divisão do Slime) adota a altura
## de agora como casa na primeira chamada.
static func home(troop: Dictionary) -> float:
	if not troop.has("home_band"):
		troop["home_band"] = clampf(float(troop.get("wide_offset", 0.5)), 0.0, 1.0)
	return clampf(float(troop["home_band"]), 0.0, 1.0)


## Corredor físico desta tropa. A identidade lógica continua sendo `home_band`,
## mas o corpo pode usar toda a metade escolhida para passar por uma luta.
## A folga central configurada separava as duas linhas até deixá-las estreitas
## demais para um corpo passar; o meio da arena agora fica como fronteira lógica
## e cada corpo conserva o próprio raio de segurança dos dois lados.
static func movement_bounds(game: Node2D, troop: Dictionary) -> Vector2:
	var lane_pixels: float = maxf(float(game.CELL) * float(game.FIELD_SPAN), 1.0)
	var body_margin: float = TROOP_BODY_RADIUS_PIXELS / lane_pixels
	var lower := 0.0
	var upper := 1.0
	var center := home(troop)
	if MarchBand.is_pair():
		var midpoint: float = MarchBand.midpoint()
		if center < midpoint:
			upper = midpoint
		else:
			lower = midpoint
	else:
		var bands: Array = MarchBand.all_bands()
		var band_index: int = MarchBand.band_index_for(center)
		if band_index > 0:
			lower = (float(bands[band_index - 1]) + float(bands[band_index])) * 0.5
		if band_index + 1 < bands.size():
			upper = (float(bands[band_index]) + float(bands[band_index + 1])) * 0.5
	lower += body_margin
	upper -= body_margin
	if upper < lower:
		return Vector2(center, center)
	return Vector2(lower, upper)


## Esta tropa anda na coleira? Só a ELITE, os corredores e quem está em
## intro/outro ficam de fora — todo o resto anda no trilho.
static func locks(game: Node2D, troop: Dictionary, ts) -> bool:
	# A Lumali em FUSÃO precisa atravessar faixas para buscar slimes pelo mapa.
	if str(troop.get("hero_skill", "")) == "fuse":
		return false
	if not TUNING.enabled or not bool(game.wide_central_lane):
		return false
	if int(troop.get("lane", -1)) != int(game.FIELD_LANE):
		return false
	if TroopRunnerRoute.is_runner(troop):
		return false
	if str(troop.get("outro", "")) != "" or str(troop.get("intro", "")) != "":
		return false
	if free_roams(game, troop, ts):
		return false
	return true


## A altura que define A QUAL GRID esta tropa pertence. A elite também respeita
## a faixa de nascimento nesta configuração de duas zonas.
static func free_roams(game: Node2D, troop: Dictionary, ts = null) -> bool:
	if not TUNING.enabled or not bool(game.wide_central_lane) or not TUNING.elite_ignores_lock:
		return false
	var system = _system(game, ts)
	return system != null and system._troop_slot_of_type(str(troop.get("type", ""))) == FREE_SLOT


## A altura que define A QUAL GRID esta tropa pertence. Para quem anda no
## trilho é a faixa de nascimento (estável: ela pode estar encostada na beirada
## da própria grid sem virar a vizinha). Para a elite, que atravessa, é a
## altura atual — onde ela está é onde ela luta.
static func band_of(game: Node2D, troop: Dictionary, ts = null) -> float:
	if free_roams(game, troop, ts):
		return clampf(float(troop.get("wide_offset", home(troop))), 0.0, 1.0)
	return home(troop)


## O TroopSystem, pra quem chamou sem ele em mãos (a maior parte das perguntas
## de grid nasce dentro do combate, que só tem o `game`).
static func _system(game: Node2D, ts):
	return ts if ts != null else game.get("troop_system")


## Mantém qualquer ajuste vertical dentro da grid de origem. Esta função é
## usada também pelos caminhos de ultrapassagem, porque eles rodam depois do
## clamp geral do movimento.
static func clamp_to_home(game: Node2D, ts, troop: Dictionary, offset: float) -> float:
	if not locks(game, troop, ts):
		return clampf(offset, 0.0, 1.0)
	# Desvio e separação tomam o corredor largo EMPRESTADO (2026-09-17, ver
	# TroopBodyCorridor): ele tem prazo, e quando vence o limite encolhe de
	# volta pro trilho. Antes era porta só de ida e um empurrão de 1px no
	# nascimento soltava a tropa pra partida inteira.
	# ver docs/notas/troops__troop_body_corridor.md#cabecalho
	var center := home(troop)
	var reach := half(game)
	# O trilho já sai com o vão central aplicado nas pontas: é o mesmo corte do
	# retorno lá embaixo, e sem ele o corredor fecharia num intervalo mais largo
	# que o trilho — a tropa saltaria os últimos pixels no quadro seguinte.
	var narrow := Vector2(MarchBand.clamp_to_selected_lane(center - reach), MarchBand.clamp_to_selected_lane(center + reach))
	if TroopBodyCorridor.is_open(game, troop) or troop.has("dodge_band"):
		# O corredor é SUPERCONJUNTO do trilho: a metade começa a um raio de
		# corpo da borda do campo, e sem a união a tropa que nasceu colada nessa
		# borda dava um pulo de 8px cada vez que o corredor abria ou fechava.
		var half_bounds := movement_bounds(game, troop)
		var wide := Vector2(minf(half_bounds.x, narrow.x), maxf(half_bounds.y, narrow.y))
		var row_span: float = maxf(float(game._lane_row_span(int(troop.get("lane", 0)))), 1.0)
		# Quem AINDA está desviando conserva o corredor inteiro: o prazo só
		# conta depois que a manobra acaba.
		var bounds := wide if troop.has("dodge_band") else TroopBodyCorridor.bounds(game, troop, wide, narrow, row_span)
		return clampf(offset, bounds.x, bounds.y)
	return MarchBand.clamp_to_selected_lane(clampf(offset, narrow.x, narrow.y))


## Identidade da grid, pela régua do `band_of` acima — estável pra quem anda
## no trilho (o canto da própria grid nunca vira a vizinha) e viva pra elite.
## Chamada ~20 mil vezes por quadro: guarda 1x por quadro quem anda no trilho.
## ver docs/notas/troops__troop_band_lock.md#grid-index-sem-laco
## ver docs/notas/troops__troop_band_lock.md#grid-por-quadro
static func grid_index(game: Node2D, troop: Dictionary, ts = null) -> int:
	if int(troop.get("_grid_gen", -1)) == _grid_gen and troop.get("_grid_home") == troop.get("home_band"):
		return int(troop["_grid_idx"])
	if not bool(game.wide_central_lane):
		return int(troop.get("lane", -1))
	if free_roams(game, troop, ts):
		var now: float = float(game.animation_clock)
		if troop.has("_free_grid_idx") and now < float(troop.get("_free_grid_next_scan_at", -1.0)):
			return int(troop["_free_grid_idx"])
		var free_index := MarchBand.band_index_for(band_of(game, troop, ts))
		troop["_free_grid_idx"] = free_index
		troop["_free_grid_next_scan_at"] = now + FREE_GRID_RESCAN_SECONDS
		return free_index
	var index := MarchBand.band_index_for(home(troop))
	troop["_grid_gen"] = _grid_gen
	troop["_grid_home"] = troop["home_band"]
	troop["_grid_idx"] = index
	return index


## Geração do cache de `grid_index`; sobe em TroopTargeting.begin_frame().
static var _grid_gen := 0

## Quanto tempo o grid do ELITE (livre) fica travado entre reamostras — sem
## isto ela recalculava a cada CHAMADA (nem por quadro cacheava), e um
## chacoalhar de 1px na borda de duas faixas trocava o índice a cada leitura,
## quebrando `same_grid` no meio de uma briga já pareada e mandando os dois pro
## núcleo depois de um golpe só (ver troops__troop_pairing.md#segura-o-chao).
## Mesmo padrão de cache por tempo que TroopReach já usa (`_ranged_exists_cache`).
const FREE_GRID_RESCAN_SECONDS := 0.3

static func begin_frame() -> void:
	_grid_gen += 1


static func same_grid(game: Node2D, first: Dictionary, second: Dictionary, ts = null) -> bool:
	if int(first.get("lane", -1)) != int(second.get("lane", -1)):
		return false
	if not bool(game.wide_central_lane):
		return true
	return grid_index(game, first, ts) == grid_index(game, second, ts)


## Mesma pergunta de `same_grid`, mas SEM o cache de 0,3s da elite (ver
## FREE_GRID_RESCAN_SECONDS). Só o PAR JÁ FORMADO chama isto (O(1), uma vez
## por tropa por quadro — nunca a varredura geral) porque dois elites em duelo
## têm relógios de reamostra INDEPENDENTES: um podia reamostrar num quadro e o
## outro só 0,3s depois, e por essa janela cada lado achava estar numa faixa
## diferente — o par se desfazia sozinho depois de 1 golpe (elite vs elite),
## mesmo com os dois parados na mesma altura. Ler ao vivo os dois de uma vez
## no mesmo quadro elimina o desencontro sem tocar no cache da varredura.
## ver docs/notas/troops__troop_band_lock.md#same-grid-live
static func same_grid_live(game: Node2D, first: Dictionary, second: Dictionary, ts = null) -> bool:
	if int(first.get("lane", -1)) != int(second.get("lane", -1)):
		return false
	if not bool(game.wide_central_lane):
		return true
	return _live_grid_index(game, first, ts) == _live_grid_index(game, second, ts)


static func _live_grid_index(game: Node2D, troop: Dictionary, ts = null) -> int:
	if free_roams(game, troop, ts):
		return MarchBand.band_index_for(band_of(game, troop, ts))
	return MarchBand.band_index_for(home(troop))


## Uma chamada por tropa por quadro, logo depois da deriva dentro da lane —
## é o ÚNICO lugar que precisa clampar, porque todo mundo que mexe na altura
## (deriva, alinhamento com o inimigo, contorno de aliado, desvio de faixa,
## separação) já rodou quando esta linha chega.
##
## O argumento `funneling` ficou na assinatura por compatibilidade com o
## chamador antigo. A marcha e o combate mantêm a coleira; TroopMovement deixa
## de aplicá-la só durante a aproximação terminal ao núcleo, quando a tropa
## precisa sair do trilho para tocar o HitBox e pontuar.
static func apply(game: Node2D, ts, troop: Dictionary, _funneling: bool = false) -> void:
	# Na reta final a aproximação ao HitBox substitui a coleira da faixa. Esta
	# guarda também protege correções vindas de impactos e da interpolação online.
	if not HeroLooter.is_returning(troop) and TroopCoreApproach.approaching(game, ts, troop):
		return
	if not locks(game, troop, ts):
		return
	var raw_offset := float(troop.get("wide_offset", home(troop)))
	var locked_offset := clamp_to_home(game, ts, troop, raw_offset)
	if absf(raw_offset - locked_offset) > 0.001:
		if not bool(troop.get("_lane_lock_reported", false)):
			var probe = game.get("troop_system")
			probe = probe.combat.debug_probe if probe != null and probe.combat != null else null
			if probe != null:
				probe.note_lock_clamp(troop, raw_offset, locked_offset)
			troop["_lane_lock_reported"] = true
	else:
		troop.erase("_lane_lock_reported")
	troop["wide_offset"] = locked_offset
