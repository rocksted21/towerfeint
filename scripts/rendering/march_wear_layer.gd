extends Node2D
## march_wear_layer.gd — A LANE GUARDA O QUE ACONTECEU NELA (2026-09-08).
## ver docs/notas/rendering__march_wear_layer.md#cabecalho

const TUNING: MarchWearTuning = preload("res://tuning/march_wear_tuning.tres")

var match_node: Node2D = null

## GRID DENSO + UMA TEXTURA (2026-09-16, auditoria de FPS): era um Dictionary por
## ponto e um draw_rect por ponto — 20 ms e ~4 mil draws com a lane cheia.
## ver docs/notas/rendering__march_wear_layer.md#grid-e-textura
## Células de tabuleiro cobertas além da borda, pros dois lados.
const MARGIN_CELLS := Vector2i(3, 2)
## Intensidade (0..1) e cor de cada "pixel" do rastro; índice = y * largura + x.
var _v := PackedFloat32Array()
var _cor := PackedColorArray()
## Índices com marca viva — só eles envelhecem, entram no freio e vão pra textura.
var _live := {}
## Índices apagados desde a última subida da textura (viram transparente).
var _erased: Array[int] = []
var _step := 0.0
var _origin_key := Vector2i.ZERO
var _size := Vector2i.ZERO
var _image: Image = null
var _texture: ImageTexture = null
## Raio -> [[offset, força da borda]] do borrão, refeito quando o passo muda.
var _stamps := {}
var _upload_pending := false
## Acumulado de tempo sem subir a textura. O rastro muda devagar; atualizar 60x
## por segundo uma tela inteira de marcas não paga.
var _since_redraw := 0.0
var _pending_decay := 0.0
const REDRAW_EVERY := 0.1


func _process(delta: float) -> void:
	if match_node == null or not TUNING.enabled:
		return
	_ensure_grid()
	_deposit_marching(delta)
	# O sumiço anda junto com a subida da textura: entre duas subidas ninguém vê
	# o valor, então descontar quadro a quadro era conta jogada fora.
	_pending_decay += delta
	_since_redraw += delta
	if _since_redraw >= REDRAW_EVERY:
		_since_redraw = 0.0
		_decay(_pending_decay)
		_pending_decay = 0.0
		_upload_pending = true
	if _upload_pending:
		_upload()


## Toda tropa VIVA vai pisando o chão embaixo de si. Proporcional ao tempo e
## não ao passo: quem está parado trocando golpe amassa mais o mesmo ponto, que
## é exatamente o que se quer ver — o lugar da briga fica batido.
func _deposit_marching(delta: float) -> void:
	var amount := TUNING.passagem_por_segundo * delta
	if amount <= 0.0:
		return
	# Só as últimas que entraram em campo pisam (ver MarchWearTuning.
	# max_tropas_pisando): tropa nova vai pro FIM da lista, então o rastro renova.
	var troops: Array = match_node.troops
	var cap: int = TUNING.max_tropas_pisando
	var first := 0 if cap <= 0 else maxi(troops.size() - cap, 0)
	for index in range(first, troops.size()):
		var pos: Vector2 = match_node.troop_system._troop_world_position(troops[index])
		_paint(pos, TUNING.passagem_raio, amount, TUNING.cor_passagem, TUNING.passagem_teto)


## Uma tropa caiu aqui. Chamada de troop_movement._queue_troop_death.
func stain(world_pos: Vector2, team: String) -> void:
	if not TUNING.enabled or match_node == null:
		return
	_ensure_grid()
	var cor: Color = TUNING.cor_mancha_red if team == "red" else TUNING.cor_mancha_blue
	_paint(world_pos, TUNING.mancha_raio, TUNING.mancha_forca, cor, 1.0)
	# A mancha aparece no mesmo quadro (sobe no _process desta camada, que roda
	# depois do da partida).
	_upload_pending = true


## Escreve um borrão redondo de raio `radius` no grid. A força cai do centro
## pra borda pra a marca não ficar com cara de carimbo quadrado.
func _paint(world_pos: Vector2, radius: float, amount: float, cor: Color, ceiling: float) -> void:
	var center := Vector2i((world_pos / _step).round())
	var passagem_teto: float = TUNING.passagem_teto
	for entry in _stamp(radius):
		var key: Vector2i = center + entry[0]
		var local: Vector2i = key - _origin_key
		if local.x < 0 or local.y < 0 or local.x >= _size.x or local.y >= _size.y:
			continue
		var index := local.y * _size.x + local.x
		var falloff: float = float(entry[1]) * _grain(key)
		var prev: float = _v[index]
		# `max(ceiling, prev)` é o que impede a pisada de continuar
		# escurecendo um ponto que já é MANCHA: o teto da pisada é baixo,
		# então em cima de uma mancha ela não soma nada.
		var next: float = minf(prev + amount * falloff, maxf(ceiling, prev))
		# Cor só troca quando quem escreveu foi uma MANCHA (teto alto) ou
		# quando o ponto estava limpo — assim a poeira de quem passou por
		# cima depois não lava a marca da baixa.
		if not _live.has(index) or (next > prev and (prev <= 0.0 or ceiling > passagem_teto)):
			_cor[index] = cor
		_v[index] = next
		_live[index] = true


## Os pontos do borrão de um raio, com a força da borda já calculada.
func _stamp(radius: float) -> Array:
	if _stamps.has(radius):
		return _stamps[radius]
	var entries: Array = []
	var reach := int(ceil(radius / _step))
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var dist := Vector2(dx, dy).length() * _step
			if dist > radius:
				continue
			entries.append([Vector2i(dx, dy), 1.0 - (dist / radius)])
	_stamps[radius] = entries
	return entries


## Chuvisco fixo por posição — ver MarchWearTuning.granulado pro porquê.
## Hash inteiro (xorshift/multiply) em vez de randf(): o mesmo ponto tem que
## devolver sempre o mesmo número, senão a sujeira ferve na tela.
func _grain(key: Vector2i) -> float:
	var h: int = key.x * 374761393 + key.y * 668265263
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return 1.0 - TUNING.granulado * (float(absi(h) % 1000) / 1000.0)


func _decay(elapsed: float) -> void:
	var fade_passagem: float = TUNING.passagem_sumico_por_segundo * elapsed
	var fade_mancha: float = TUNING.mancha_sumico_por_segundo * elapsed
	var passagem_teto: float = TUNING.passagem_teto
	for index in _live.keys():
		var value: float = _v[index]
		# A marca forte (acima do teto de pisada) é mancha e some devagar; a
		# fraca é pisada e some rápido. Não precisa guardar o "tipo": a própria
		# intensidade já separa as duas.
		value -= fade_mancha if value > passagem_teto else fade_passagem
		if value <= 0.005:
			_erase(index)
		else:
			_v[index] = value
	_enforce_budget()


## Estourou o teto de pontos: morrem os mais FRACOS. Cortar os fracos e não os
## antigos é o que preserva as manchas de morte, que são a informação; o que se
## perde é a poeira de pisada, que ninguém olha ponto a ponto.
func _enforce_budget() -> void:
	if _live.size() <= TUNING.max_pontos:
		return
	var keys := _live.keys()
	keys.sort_custom(func(a, b) -> bool: return _v[a] < _v[b])
	for i in range(keys.size() - TUNING.max_pontos):
		_erase(int(keys[i]))


func _erase(index: int) -> void:
	_v[index] = 0.0
	_live.erase(index)
	_erased.append(index)


## Grid do tamanho do tabuleiro (+ margem), refeito se o `bucket_pixels` mudar.
func _ensure_grid() -> void:
	var step: float = TUNING.bucket_pixels
	if _image != null and is_equal_approx(step, _step):
		return
	_step = step
	var cell: float = float(match_node.CELL)
	var origin: Vector2 = match_node.ORIGIN
	var top_left: Vector2 = origin - Vector2(MARGIN_CELLS) * cell
	var bottom_right: Vector2 = origin + Vector2(float(match_node.COLS + MARGIN_CELLS.x), float(match_node.ROWS + MARGIN_CELLS.y)) * cell
	_origin_key = Vector2i((top_left / step).floor())
	_size = Vector2i((bottom_right / step).ceil()) - _origin_key + Vector2i.ONE
	_v = PackedFloat32Array()
	_v.resize(_size.x * _size.y)
	_cor = PackedColorArray()
	_cor.resize(_size.x * _size.y)
	_live.clear()
	_erased.clear()
	_stamps.clear()
	_image = Image.create_empty(_size.x, _size.y, false, Image.FORMAT_RGBA8)
	_texture = ImageTexture.create_from_image(_image)
	# Retângulo chapado por ponto, como era com draw_rect: sem filtro bilinear.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


## Escreve na imagem só o que está vivo ou acabou de sumir, e sobe pra GPU.
@warning_ignore("integer_division")
func _upload() -> void:
	_upload_pending = false
	if _image == null:
		return
	var alpha_teto: float = TUNING.alpha_teto
	for index in _erased:
		if not _live.has(index):
			_image.set_pixel(index % _size.x, index / _size.x, Color(0, 0, 0, 0))
	_erased.clear()
	for index in _live:
		var cor: Color = _cor[index]
		cor.a = minf(_v[index], alpha_teto)
		_image.set_pixel(index % _size.x, index / _size.x, cor)
	_texture.update(_image)


func _draw() -> void:
	if match_node == null or not TUNING.enabled or _texture == null:
		return
	# Cada pixel da textura é o quadrado de `bucket_pixels` centrado na chave.
	var top_left := (Vector2(_origin_key) - Vector2(0.5, 0.5)) * _step
	draw_texture_rect(_texture, Rect2(top_left, Vector2(_size) * _step), false)
