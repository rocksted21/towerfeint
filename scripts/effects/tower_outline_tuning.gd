extends Resource
class_name TowerOutlineTuning
## tower_outline_tuning.gd — liga/desliga e espessura do contorno da cor do
## time nas torres (ver tower_outline.gd), editável no Inspector.
## Instância em res://tuning/tower_outline_tuning.tres.

## 2026-09-16, pedido dele com print em campo: "tira essa linha azul em volta
## das torres, tá atrapalhando mais que ajudando". Desligado. Religar aqui.
@export var enabled: bool = false

## Um pouco mais fino que o do herói (1.0), senão vira moldura.
@export var outline_width: float = 0.7
