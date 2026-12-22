extends Resource
class_name TroopVisualTuning
## troop_visual_tuning.gd — tamanho BASE de cada nível de tropa (visual_level,
## ver "visual_level" em troop_visuals.gd/_update_troop_visual_node), num
## Resource próprio editável pelo Inspector sem mexer em código (regra do
## projeto: valor de tuning vira .tres, não const espalhado pelo script).
## Instância padrão em res://tuning/troop_visual_tuning.tres.
## 2026-09-10: level_1/2 e especial se juntaram ao level_3 aqui (pedido do
## usuário testando aumentar a escala geral — antes só o nível 3 tinha .tres,
## o resto ficava preso em const espalhado no script/troop_visuals.gd).
## game.TROOP_VISUAL_SCALE (arcane_feint_match.gd) segue vivo à parte: é o
## tamanho de SPAWN/morte, não o do nível — ver troop_spawn.gd/render_troops.gd.
## ver docs/notas/troops__troop_visual_tuning.md#cabecalho

## Escala base de tropa comum no nível 1 (recém-comprada, sem upgrade).
@export var level_1_base_scale: float = 0.625

## Escala base de tropa comum no nível 2 (um upgrade).
@export var level_2_base_scale: float = 0.625

## Escala base de qualquer tropa NÃO-especial no nível máximo (visual_level 3).
@export var level_3_base_scale: float = 0.75

## Escala da tropa ESPECIAL de cada herói (Beholder, Núcleo de Runas etc.) —
## independe de visual_level, sempre este valor.
@export var especial_scale: float = 0.875

## TROPA QUE JÁ NASCE NO TAMANHO FINAL (2026-09-22, pedido do usuário: "o monge
## não pode ser afetado pelo multiplicador de tamanho do .tres, ele já foi feito
## em escala maior desde a raiz"). A arte do Monge tem uma folha por nível
## (40/52/64 px) — aplicar level_*_base_scale em cima disso conta o degrau duas
## vezes. Tipo listado aqui desenha em escala 1.0.
@export var tipos_escala_propria: PackedStringArray = PackedStringArray(["monge"])


## ─── QUANTAS VEZES POR SEGUNDO O CLIPE É ESCOLHIDO ───

## A cadeia que decide QUAL animação tocar e PRA QUE LADO virar rodava 60x por
## segundo, por CORPO desenhado (2026-09-17: era a conta mais caras do desenho
## de tropa, e a resposta só muda quando a tropa troca de estado).
## Começar a bater e tomar dano refazem NA HORA, sem esperar o prazo — é onde o
## atraso apareceria. 0 = volta a decidir todo quadro (regra antiga).
## ver docs/notas/troops__troop_visuals.md#decisao-de-animacao
@export_range(0.0, 60.0, 1.0, "suffix:Hz") var decisao_animacao_hz: float = 10.0
