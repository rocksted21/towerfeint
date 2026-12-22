extends RefCounted
## coach_chrome.gd — a MOLDURA das placas da guia (halo concêntrico + miolo +
## borda + Ls de canto). Estava dentro de build_call_plaque.gd; virou arquivo
## próprio em 2026-09-09 quando a aula do combate e a janelinha do filminho
## passaram a desenhar a mesma casca.
##
## Fala a mesma língua do grid azul (build_zone_relight_layer): pilha
## translúcida, sem blend aditivo — aditivo estoura a cor do que está atrás.
## ver docs/notas/ui__first_match__coach_chrome.md#cabecalho

const TUNING: FirstMatchCoachTuning = preload("res://tuning/first_match_coach_tuning.tres")


static func draw_plaque(ci: CanvasItem, box: Rect2, color: Color, a: float) -> void:
	var layers: int = TUNING.call_halo_layers
	if layers > 0:
		var step: float = TUNING.call_halo_step
		for i in layers:
			var inset := step * float(layers - i)
			var shell := color
			var depth := float(i + 1) / float(layers)
			shell.a = TUNING.call_halo_alpha * a * depth * depth
			ci.draw_rect(box.grow(inset), shell, true)
	var fill := color
	fill.a = TUNING.call_fill_alpha * a
	ci.draw_rect(box, fill, true)
	if TUNING.call_border_px > 0.0:
		var line := color
		line.a = a
		ci.draw_rect(box, line, false, TUNING.call_border_px)


## Quatro Ls, um por canto, apontando pra dentro — é o que faz ler como CASA DE
## CONSTRUÇÃO e não como mancha de luz.
static func draw_corners(ci: CanvasItem, box: Rect2, color: Color, a: float, breath: float) -> void:
	var length: float = lerpf(TUNING.call_corner_min, TUNING.call_corner_max, breath)
	var w: float = TUNING.call_corner_width
	var mark := color
	mark.a = a
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var p := box.get_center() + Vector2(box.size.x * 0.5 * corner.x, box.size.y * 0.5 * corner.y)
		ci.draw_line(p, p - Vector2(length * corner.x, 0.0), mark, w)
		ci.draw_line(p, p - Vector2(0.0, length * corner.y), mark, w)


## Uma linha de texto do jogo: contorno escuro + corpo colorido, alinhada pelo
## canto superior-esquerdo em `origin`.
static func line(ci: CanvasItem, text: String, px: int, origin: Vector2, tint: Color, alpha: float) -> void:
	var ink := tint
	ink.a = alpha
	var outline := Color(0.0, 0.0, 0.0, 0.9 * clampf(alpha / maxf(tint.a, 0.001), 0.0, 1.0))
	outline.a = 0.9 * alpha
	NameplateText.draw(ci, text, px, origin, outline, 0.0, 0.0, 0.0, 0.0, TUNING.call_text_ring)
	NameplateText.draw(ci, text, px, origin, ink)


## ESCURECE A TELA ATRÁS DA AULA (2026-09-13), poupando os RECORTES que a aula
## está apontando (o núcleo inimigo, o botão do dock). Pedido do usuário: "dá
## foco no texto" — mas sem apagar o que a seta aponta.
##
## O véu é um retângulo com FURO: as faixas horizontais entre as bordas dos
## furos são desenhadas uma a uma, e dentro de cada faixa o preto pula os
## pedaços protegidos. Sem shader e sem máscara — é a mesma conta de sempre,
## só em tiras.
static func draw_dim(ci: CanvasItem, screen: Rect2, a: float, holes: Array = []) -> void:
	var strength: float = TUNING.call_dim_alpha * a
	if strength <= 0.001:
		return
	var ink := Color(0.0, 0.0, 0.0, strength)
	var keep: Array[Rect2] = []
	for h in holes:
		var r: Rect2 = (h as Rect2).intersection(screen)
		if r.size.x > 1.0 and r.size.y > 1.0:
			keep.append(r)
	if keep.is_empty():
		ci.draw_rect(screen, ink, true)
		return
	var cuts := PackedFloat32Array([screen.position.y, screen.end.y])
	for r in keep:
		cuts.append(r.position.y)
		cuts.append(r.end.y)
	var ys := Array(cuts)
	ys.sort()
	for i in ys.size() - 1:
		var y0: float = maxf(float(ys[i]), screen.position.y)
		var y1: float = minf(float(ys[i + 1]), screen.end.y)
		if y1 - y0 <= 0.5:
			continue
		# Os furos que cruzam ESTA faixa, da esquerda pra direita.
		var spans: Array = []
		for r in keep:
			if r.position.y < y1 and r.end.y > y0:
				spans.append(Vector2(r.position.x, r.end.x))
		spans.sort_custom(func(u, v): return u.x < v.x)
		var x: float = screen.position.x
		for span in spans:
			if span.x > x:
				ci.draw_rect(Rect2(Vector2(x, y0), Vector2(span.x - x, y1 - y0)), ink, true)
			x = maxf(x, span.y)
		if x < screen.end.x:
			ci.draw_rect(Rect2(Vector2(x, y0), Vector2(screen.end.x - x, y1 - y0)), ink, true)


## QUEBRA DE LINHA POR LARGURA (2026-09-13). A placa nasce do tamanho do texto,
## então uma frase longa crescia pra fora da tela no celular (relato de
## playtest). Aqui a frase é picada em PALAVRAS inteiras até caber em `max_w`;
## palavra sozinha maior que a caixa fica como está (aí é encurtar o texto —
## REGRA ZERO).
static func wrap_lines(lines: PackedStringArray, px: int, max_w: float) -> PackedStringArray:
	var out := PackedStringArray()
	if max_w <= 0.0:
		return lines
	for raw in lines:
		# Traduz a frase INTEIRA antes de picar em palavras (ver Lang.t).
		var text := Lang.t(str(raw))
		if NameplateText.measure(text, px) <= max_w:
			out.append(text)
			continue
		# EQUILIBRADO, não guloso: o guloso enche a 1ª linha e sobra uma palavra
		# órfã na última ("...no núcleo / inimigo"), que lê torto. Conta quantas
		# linhas o guloso precisa e depois procura a MENOR largura que ainda cabe
		# nesse mesmo número — aí as linhas saem do mesmo tamanho.
		var want: int = _greedy(text, px, max_w).size()
		var lo := 0.0
		var hi := max_w
		for _i in 12:
			var mid := (lo + hi) * 0.5
			if _greedy(text, px, mid).size() <= want:
				hi = mid
			else:
				lo = mid
		out.append_array(_greedy(text, px, hi))
	return out


## Quebra gulosa: enche cada linha até estourar `max_w`. Palavra sozinha maior
## que a caixa fica como está (aí é encurtar o texto — REGRA ZERO).
static func _greedy(text: String, px: int, max_w: float) -> PackedStringArray:
	var out := PackedStringArray()
	var current := ""
	for word in text.split(" ", false):
		var candidate: String = word if current == "" else current + " " + word
		if current != "" and NameplateText.measure(candidate, px) > max_w:
			out.append(current)
			current = word
		else:
			current = candidate
	if current != "":
		out.append(current)
	return out
