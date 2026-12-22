extends Resource
class_name TerrainArenaTuning
## terrain_arena_tuning.gd — ARENA ÚNICA + ADORNO POR HERÓI (2026-09-08).
## Instância padrão em res://tuning/terrain_arena_tuning.tres.
## ver docs/notas/rendering__terrain_arena_tuning.md#cabecalho

enum Modo {
	## A arena é o terreno de UM dos dois heróis em jogo, escolhido pelo PAR (ver…
	## ver docs/notas/rendering__terrain_arena_tuning.md#bloco-2
	PAR_DE_HEROIS,
	## Sempre `arena_fixa`. Serve pra fotografar/testar um bioma específico.
	FIXA,
	## Comportamento ANTIGO: dois terrenos, um por herói, com a emenda no meio.
	## Fica aqui porque a estrutura serve pros dois — no dia em que houver arte
	## de fronteira (rio/fenda/muro no centro) é só voltar pra cá.
	DOIS_TERRENOS,
	## A arena é o terreno do herói do time AZUL.
	## ver docs/notas/rendering__terrain_arena_tuning.md#bloco-3
	HEROI_AZUL,
}

@export var modo: Modo = Modo.PAR_DE_HEROIS

## Id do herói cujo terreno vira arena quando `modo` é FIXA ("orc", "vampire",
## "infernal", "slime"). Ignorado nos outros modos.
@export var arena_fixa: String = "vampire"

## Prefixo dos nós que contam como ADORNO dentro de uma cena de terreno.
## ver docs/notas/rendering__terrain_arena_tuning.md#prefixo-adorno
@export var prefixo_adorno: String = "Adornos"

## Nome da camada de adorno que SAI quando uma torre nasce em cima (tumbas,
## ossos, esqueleto). O outro adorno ("Adornos_fixos") fica pra sempre.
@export var camada_adorno_sair: String = "Adornos_sair"

## Props (Node2D, não TileMapLayer) que também são do herói e não da arena —
## as velas acesas de cada bioma. Mesmo critério de prefixo.
@export var nos_prop_do_heroi: PackedStringArray = PackedStringArray(["Velas", "vela_"])

## Uma arena única já dá a identidade do mapa. Quando false, os dois lados
## usam os adornos daquele mesmo bioma e não carregam a cena/TileSets inteiros
## do herói adversário só para aproveitar algumas pedras ou velas.
## Mantenha true apenas se a variação cosmética por lado justificar o custo.
@export var adornos_por_heroi: bool = false

## ─── COR DO ADORNO ───

## Quanta cor sobra no adorno. 1 = arte crua do pack, 0 = cinza. O cenário
## abaixa um degrau pra torre (que não é tocada) subir sozinha.
## ver docs/notas/rendering__adorno_tint.md#quanto
@export_range(0.0, 1.0, 0.05) var adorno_sair_saturacao: float = 0.6

## Brilho do adorno que SAI, depois de dessaturar. <1 afunda no chão.
@export_range(0.2, 1.5, 0.05) var adorno_sair_brilho: float = 0.85

## Mesma dupla pra "Adornos_fixos" — o que fica no campo a partida inteira.
@export_range(0.0, 1.0, 0.05) var adorno_fixo_saturacao: float = 0.6

@export_range(0.2, 1.5, 0.05) var adorno_fixo_brilho: float = 0.85

## ─── ORÇAMENTO DE LUZ POR ITEM ───

## Tamanho (em TILES) do quadrante de render das camadas de terreno. O
## renderizador 2D do Godot só aceita 16 luzes por ITEM desenhado, e o item de
## um TileMapLayer é o quadrante — no padrão (16 tiles = 256px) o quadrante da
## metade azul via 20 luzes e a luz de ambiente era largada fora, deixando um
## RETÂNGULO pálido no mapa.
## ver docs/notas/rendering__terrain_arena.md#quadrante-de-render
@export_range(1, 16, 1) var quadrante_de_render: int = 4

## ─── COMO O ADORNO SAI ───

## Tempo do esmaecer quando a torre esmaga o adorno. 0 = some no mesmo quadro.
@export_range(0.0, 2.0, 0.05) var sair_fade_seconds: float = 0.35

## Tempo da VOLTA do adorno quando a obra não virou torre (o MENTIR é uma
## mentira de construção: no fim dela a tumba sobe de volta). 0 = volta seca.
@export_range(0.0, 2.0, 0.05) var volta_fade_seconds: float = 0.35

## Quanto o pedaço que sai AFUNDA (pixels) enquanto esmaece — a torre pisando
## em cima em vez de a arte piscando pra fora.
@export_range(0.0, 16.0, 0.5) var sair_afunda_pixels: float = 3.0

## Tiles vizinhos na DIAGONAL contam como a mesma peça?
## ver docs/notas/rendering__terrain_arena_tuning.md#agrupa-na-diagonal
@export var agrupa_na_diagonal: bool = true

## ─── CONFRONTO ESPELHADO ───

## Herói igual dos dois lados: vira as camadas "Adornos*" da metade vermelha
## no eixo sul<->norte, pra o campo não ficar um decalque do outro lado.
## ver docs/notas/rendering__terrain_arena.md#confronto-espelhado
@export var vira_adorno_no_confronto_igual: bool = true

## Folga (em pixels) que a torre "alcança" além do próprio footprint pra levar
## um adorno junto. Positivo tira também a tumba que só encosta na borda;
## negativo exige que ela esteja bem debaixo da torre.
@export_range(-16.0, 32.0, 1.0) var sair_folga_pixels: float = 2.0

## O MEIO sem cliff (2026-09-29, pedido dele: "só queria que o cliff não seja espelhado ali
## no meio"): nas duas faixas do meio (terrain_arena._spawn_middle) as camadas que começam
## com estes nomes somem; fica só o piso. Vazio = espelha tudo, como antes.
@export var meio_sem_camadas: PackedStringArray = PackedStringArray(["morro", "Bloco"])
