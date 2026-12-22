extends Resource
class_name MarchWearTuning
## march_wear_tuning.gd — o RASTRO DA MARCHA (ver march_wear_layer.gd),
## 2026-09-08. Instância padrão em res://tuning/march_wear_tuning.tres.
## ver docs/notas/rendering__march_wear_tuning.md#cabecalho

## Desmarcar apaga o sistema inteiro (nem a camada nasce). É o interruptor pra
## comparar lado a lado.
@export var enabled: bool = true

## Tamanho do "pixel" do rastro, em pixels de mundo. 4 casa com a arte (tile de
## 16, célula de 32) e mantém a marca chapada em vez de borrada. Aumentar deixa
## mais grosseiro e mais barato.
@export_range(2.0, 16.0, 1.0) var bucket_pixels: float = 4.0

## ─── PISADA (a tropa passando) ───

## Quanto de marca cada tropa deposita por segundo parada em cima de um ponto.
@export_range(0.0, 4.0, 0.05) var passagem_por_segundo: float = 1.25

## Teto da marca de pisada. Menor que 1 de propósito: chão batido é uma
## sujeira, não uma mancha preta.
@export_range(0.0, 1.0, 0.02) var passagem_teto: float = 0.56

## Quanto a pisada some por segundo. É o que faz a lane RESPIRAR: uma rota
## abandonada volta ao normal em ~1 minuto e a que está sendo usada agora
## continua marcada.
@export_range(0.0, 0.5, 0.005) var passagem_sumico_por_segundo: float = 0.012

## Só as N tropas que entraram em campo por ÚLTIMO deixam pisada; renova a cada
## leva. 0 = todas. ver docs/notas/rendering__march_wear_tuning.md#max-tropas-pisando
@export_range(0, 200, 1) var max_tropas_pisando: int = 20

## Largura da pegada, em pixels, ao redor do pé da tropa.
@export_range(2.0, 24.0, 1.0) var passagem_raio: float = 11.0

## Cor da pisada. Escura e SEM matiz forte: ela multiplica visualmente
## qualquer arena (cemitério cinza, campina verde, pântano), então cor própria
## brigaria com metade dos biomas.
@export var cor_passagem: Color = Color(0.10, 0.07, 0.05, 1.0)

## ─── MANCHA (onde alguém caiu) ───

## Marca deixada por uma tropa que morreu. Bem mais forte que a pisada — é o
## acontecimento que o jogador quer poder olhar depois e lembrar.
@export_range(0.0, 1.0, 0.02) var mancha_forca: float = 0.66
@export_range(2.0, 40.0, 1.0) var mancha_raio: float = 11.0
## Some MUITO mais devagar que a pisada: a manchinha ainda está lá umas
## viradas depois, contando onde a linha quebrou.
@export_range(0.0, 0.2, 0.002) var mancha_sumico_por_segundo: float = 0.004
## Sangue da batalha — a mancha deve ler como uma baixa brutal, não como
## decoração da cor de uma facção. Mantemos os dois campos em vermelho escuro.
@export var cor_mancha_blue: Color = Color(0.42, 0.015, 0.018, 1.0)
@export var cor_mancha_red: Color = Color(0.42, 0.015, 0.018, 1.0)

## GRANULADO: o quanto cada ponto do rastro pode ser mais fraco que o vizinho.
## ver docs/notas/rendering__march_wear_tuning.md#bloco-2
@export_range(0.0, 1.0, 0.05) var granulado: float = 0.55

## ─── FREIOS ───

## Alpha máximo que qualquer ponto pode alcançar depois de somado tudo. É o
## teto que garante que a lane nunca fique preta a ponto de esconder tropa.
@export_range(0.0, 1.0, 0.02) var alpha_teto: float = 0.68

## Teto de pontos guardados. Estourou, os mais fracos morrem primeiro. Existe
## pra uma partida longa não virar milhares de retângulos por quadro.
@export_range(200, 6000, 100) var max_pontos: int = 2200
