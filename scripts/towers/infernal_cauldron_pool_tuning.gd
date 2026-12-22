extends Resource
class_name InfernalCauldronPoolTuning
## infernal_cauldron_pool_tuning.gd — tuning da POÇA DE LAVA da Fornalha de
## Ossos (infernal, melee_especial), num Resource editável pelo Inspector
## (regra do projeto: valor de ajuste vira .tres, não const em código).
## Instância padrão em res://tuning/infernal_cauldron_pool_tuning.tres.
## ver docs/notas/towers__infernal_cauldron_pool_tuning.md#cabecalho
@export var pool_duration: float = 1.0

## Raio (em GRIDS) do que a poça pega.
## ver docs/notas/towers__infernal_cauldron_pool_tuning.md#pool-radius
@export var pool_radius: float = 0.6

## O DOT: de quanto em quanto tempo a poça cobra, e quanto ela cobra.
## ver docs/notas/towers__infernal_cauldron_pool_tuning.md#pool-dot-interval
@export var pool_dot_interval: float = 0.5
@export var pool_dot_damage: int = 0

## PANCADA NO POUSO (2026-09-16): a borbulha bate a régua inteira da elite em
## quem está a até `impact_radius` GRIDS do ponto de queda, na hora. A poça
## sozinha errava (a tropa já tinha andado). 0 = desliga e volta a só a poça.
@export var impact_radius: float = 1.0

## LIGADO: a poça inteira entrega uma pancada da RÉGUA do arquétipo elite,
## repartida entre os tiques dela — e portanto cresce com o nível da torre.
## DESLIGADO: volta ao dano cru de `pool_dot_damage`, igual em toda torre
## ("quem queima é o chão, e o chão não sobe de nível").
## ver docs/notas/towers__infernal_cauldron_pools.md#damage-troops-over
@export var pool_damage_from_ruler: bool = true

## Teto de poças vivas no campo ao mesmo tempo (as duas torres somadas).
## ver docs/notas/towers__infernal_cauldron_pool_tuning.md#max-live-pools
@export var max_live_pools: int = 28

## --- Aparência ---------------------------------------------------------- NÃO MORA…
## ver docs/notas/towers__infernal_cauldron_pool_tuning.md#bloco-5

## Entrada e saída da poça, em segundos. A saída é o que evita a poça
## "piscando pra fora" no fim da duração.
@export var fade_in: float = 0.15
@export var fade_out: float = 0.3

## Ordem de desenho da poça. 0 = no chão, abaixo das tropas (mesma escolha
## que o usuário pediu pros projéteis do Slime em 2026-08-30).
@export var pool_z_index: int = 0

## --- Mira em GRIDS DISTINTOS (ver InfernalTower._cauldron_target_cells) ---

## Até onde a rajada procura célula livre em volta do alvo quando não há
## inimigo suficiente pra dar uma célula pra cada borbulha. 1 = só os 8
## vizinhos imediatos; 2 = o anel seguinte também.
@export var spread_search_rings: int = 2

## A rajada pode mirar uma célula que JÁ tem poça viva? Falso (o padrão) é o
## que garante que a torre alaga PARA OS LADOS em vez de reforçar o mesmo
## charco — é a metade "grid distinto" do pedido do usuário.
@export var allow_overlapping_pools: bool = false
