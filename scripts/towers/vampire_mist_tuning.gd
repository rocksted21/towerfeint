extends Resource
class_name VampireMistTuning
## vampire_mist_tuning.gd — a NÉVOA GUIADA da elite do Vampiro (2026-09-28).
## Instância padrão em res://tuning/vampire_mist_tuning.tres. O visual dos
## grãos mora nas cenas VampireMistWisp.tscn e VampireMistPatch.tscn.
## ver docs/notas/towers__vampire_mist_tuning.md#cabecalho

## Ligado: a salva cheia (2/4/6 no teste atual) usa fios teleguiados nos alvos e completa
## em pontos aleatórios; a nuvem só aparece quando alguém apanha. Desligado:
## volta a mordida no caixão + esqueletos.
@export var enabled: bool = true
## Espera entre o caixão abrir e o 1º fio sair. 0 = sai junto com a névoa do
## caixão; ~0.8 = no fim da reza, onde os esqueletos saíam.
@export_range(0.0, 2.0, 0.05, "suffix:s") var launch_delay: float = 0.0
## Velocidade do fio em grids por segundo (o esqueleto andava 3).
@export_range(1.0, 20.0, 0.5, "suffix:grid/s") var wisp_speed: float = 6.0
