extends RefCounted
class_name HeroUltimateBand
## hero_ultimate_band.gd — A FAIXA DO ULTIMATE (2026-09-18). O golpe deixou de
## cair na LANE inteira e passou a valer só numa das DUAS faixas de marcha
## (ver MarchBand) — a que tem mais tropas inimigas.
##
## POR QUE: com a fase de combate indo até a última tropa morrer ou pontuar
## (2026-09-16), limpar a lane inteira apagava a virada e a partida se
## arrastava. Pedido do usuário 2026-09-18: "quando clicar pra usar não usa
## imediato e escolhe uma lane só pra causar o efeito".
##
## A ESCOLHA pelo jogador voltou em 2026-09-29 pela carta (card_lane_pick.gd,
## um toque na lane, sem OK); sem escolha (IA, fila) decide `threat_band`. Este
## arquivo é só a REGRA da faixa; quem roda o golpe é hero_ultimate_system.gd e
## quem vira tropa é hero_lane_unit.gd.
## ver docs/notas/heroes__hero_ultimate_band.md#cabecalho

## Meia-distância entre duas faixas vizinhas: o que sobra de cada lado da
## faixa escolhida ainda conta como "dentro dela". Sem esta folga, a tropa
## que está desencostando (TroopBandDodge) escaparia do golpe por 0,02 de
## altura — e pro jogador ela está claramente ali.
## ver docs/notas/heroes__hero_ultimate_band.md#tolerancia
static func tolerance() -> float:
	return maxf(MarchBand.min_march_gap() * 0.5, 0.05)


## As faixas candidatas. Na lane larga (cena2) são as duas metades do campo;
## no tabuleiro clássico não existe faixa e devolve uma só.
static func choices(game: Node2D) -> Array:
	if not game.wide_central_lane:
		return [0.0]
	return MarchBand.all_bands()


## ONDE O HERÓI ENTRA quando ninguém escolheu (IA, fila, botão antigo): a faixa
## com MAIS TROPAS INIMIGAS.
##
## A CONTAGEM manda. O quanto elas já andaram rumo ao meu núcleo entra só como
## DESEMPATE: com 3 de cada lado, ele vai pro lado que está mais perto de
## estourar o núcleo. Antes de 2026-09-18 o progresso era o peso principal, e
## uma tropa quase pontuando ganhava de três recém-nascidas — deixava de ser
## "a lane com mais tropas", que é o que o jogador lê na tela.
## ver docs/notas/heroes__hero_ultimate_band.md#faixa-ameacada
static func threat_band(game: Node2D, team: String) -> float:
	var enemy := "red" if team == "blue" else "blue"
	var options := choices(game)
	var best: float = float(options[0])
	var best_count := -1
	var best_progress := -1.0
	for band in options:
		var count := 0
		var progress := 0.0
		for troop in game.troops:
			if str(troop.get("team", "")) != enemy:
				continue
			if game.troop_system._group_count(troop) <= 0:
				continue
			# NÃO usar `contains` aqui: a tolerância é um RAIO em volta da
			# altura da faixa, e as tropas marcham nos SUB-TRILHOS (north±0.1,
			# south±0.1, ver MarchBand._sub_lane) — metade delas caía FORA das
			# duas faixas e não era contada por ninguém. Com as duas contagens
			# em zero o desempate entregava sempre a primeira faixa da lista (a
			# do NORTE), e o herói descia na faixa vazia (relato do usuário
			# 2026-09-18: "tinha zero inimigo no norte e 2 no sul, ela entrou na
			# norte"). Pra CONTAR PERIGO a pergunta certa é de que METADE do
			# campo a tropa está mais perto — toda tropa pertence a exatamente
			# uma, sem buraco entre elas.
			# ver docs/notas/heroes__hero_ultimate_band.md#faixa-ameacada
			if not is_equal_approx(MarchBand.nearest_band(float(troop.get("wide_offset", 0.0))), float(band)):
				continue
			count += 1
			var troop_x: float = float(troop.get("x", 0.0))
			progress += troop_x if team == "red" else (float(game.COLS) - troop_x)
		if count > best_count or (count == best_count and progress > best_progress):
			best_count = count
			best_progress = progress
			best = float(band)
	return best


## Esta tropa está NA faixa `band`? A comparação é pela altura de marcha dela
## (wide_offset), não pela fileira desenhada: é a altura que manda na regra.
static func contains(troop: Dictionary, band: float) -> bool:
	return absf(float(troop.get("wide_offset", 0.0)) - band) <= tolerance()


## A FILEIRA (float, em unidades de grid) onde a faixa `band` passa — onde o
## herói pousa e pra onde a câmera olha.
static func row_of(game: Node2D, band: float) -> float:
	if not game.wide_central_lane:
		return float(game.FIELD_LANE)
	return float(game.FIELD_LANE) + float(game.FIELD_SPAN) * band


## O ponto no MUNDO do começo da faixa pro lado de `team` — o alvo da câmera
## na abertura da cena e o centro do destaque da mira.
static func world_point(game: Node2D, team: String, band: float, col: float) -> Vector2:
	return Vector2(
		game.ORIGIN.x + col * float(game.CELL),
		game.ORIGIN.y + row_of(game, band) * float(game.CELL)
	)


## A faixa mais perto de um ponto da tela — o que o dedo escolheu.
## ver docs/notas/heroes__hero_ultimate_band.md#do-toque
static func from_world_point(game: Node2D, point: Vector2) -> float:
	if not game.wide_central_lane:
		return 0.0
	var row: float = (point.y - float(game.ORIGIN.y)) / float(game.CELL)
	var height: float = (row - float(game.FIELD_LANE)) / maxf(float(game.FIELD_SPAN), 0.001)
	return MarchBand.nearest_band(clampf(height, 0.0, 1.0))
