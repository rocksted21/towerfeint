extends Resource
class_name RankedTuning
## ranked_tuning.gd — números da FILA RANQUEADA, editável em
## res://tuning/ranked_tuning.tres.
## ver docs/notas/net__matchmaking.md#cabecalho

@export_group("Fila")
## Quanto a conexão com a fila do servidor pode demorar antes de tentar de novo.
## Celular com rede ruim leva segundos só no aperto de mão.
@export_range(3.0, 30.0) var queue_connect_timeout_seconds: float = 10.0
## Depois de o servidor juntar o par, quanto a sala tem pra fechar (os dois
## entrarem). Passou? O outro caiu no caminho — volta pra fila.
@export_range(5.0, 60.0) var pair_timeout_seconds: float = 15.0
## Desiste de procurar depois disto. 0 = procura pra sempre.
@export_range(0.0, 600.0) var give_up_seconds: float = 0.0

@export_group("Faixa de força")
## LIGAR SÓ COM POPULAÇÃO. Com pouca gente online, filtrar por pontos é o
## mesmo que desligar a fila. ver docs/notas/net__matchmaking.md#faixa
@export var skill_buckets_enabled: bool = false
## Tamanho de cada faixa, em pontos.
@export_range(50, 500) var bucket_points: int = 100
## Quantas faixas de distância a busca aceita no começo e quanto ela abre.
@export_range(0, 10) var window_start_buckets: int = 0
@export_range(1.0, 60.0) var window_step_seconds: float = 10.0
@export_range(0, 10) var window_max_buckets: int = 4

@export_group("Repetição")
## Quanto tempo o mesmo rival fica bloqueado depois de uma partida. 0 = pode
## repetir à vontade — é o certo enquanto a base de jogadores é pequena.
@export_range(0.0, 3600.0) var rematch_block_seconds: float = 0.0
