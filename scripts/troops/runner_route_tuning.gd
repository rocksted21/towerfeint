extends Resource
class_name RunnerRouteTuning
## runner_route_tuning.gd — os números dos CORREDORES da faixa de virada (ver
## troop_runner_route.gd), num Resource editável pelo Inspector: regra do
## projeto, valor de tuning vira .tres e não const espalhada pelo script.
## Instância padrão em res://tuning/runner_route_tuning.tres.

## Quantas vezes a marcha normal. 1.5 = 50% mais rápido (pedido do usuário
## 2026-09-20; era 1.3 e ainda não correspondia ao comportamento pedido). Ainda lê como corredor
## porque troop_visuals decide o clipe "run" por is_runner(), não pela
## velocidade.
@export_range(1.0, 4.0, 0.1) var speed_mult: float = 1.5

## Quantas COLUNAS por FORA do tabuleiro passa a SUBIDA pelo próprio flanco.
## É este vão que impede o corredor de atropelar a zona de construção: as
## torres moram nas fileiras das bordas, e ele sobe pela margem, rente a elas.
@export_range(0.0, 2.0, 0.05) var climb_margin: float = 0.9

## O mesmo pra DESCIDA no flanco inimigo. A curva para o núcleo acontece um
## grid depois da borda, dando mais espaço antes de virar.
@export_range(0.0, 2.0, 0.05) var dive_margin: float = 1.45

## Altura do corredor DENTRO da faixa, 0..1 (0 = borda de cima dela).
@export_range(0.0, 1.0, 0.05) var strip_offset: float = 0.5
## Folga própria de cada corpo em volta dessa altura — sem ela a faixa inteira
## corre numa linha de um pixel só.
@export_range(0.0, 0.5, 0.01) var row_jitter: float = 0.16

## Fileira de onde ele sai do núcleo quando o HitBox da cena não responde
## (ver CoreHitbox.center_row).
@export var core_row_fallback: float = 3.5
