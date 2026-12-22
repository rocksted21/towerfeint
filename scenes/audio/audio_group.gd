extends Node
class_name AudioGroup

## Volume MASTER de um grupo inteiro de sons (2026-09-02, pedido do usuário:
## clicar no nó "Torres"/"Tropas"/"Herois"/"UI"/"Falas" em AudioManager.tscn e
## ver um campo de dB no Inspector que abaixa/sobe TUDO daquele nó pra baixo
## de uma vez, sem mexer no volume_db afinado de cada som individual).
##
## Coloque este script em qualquer nó da árvore de AudioManager.tscn que
## agrupa outros sons. Hoje está em CADA nó-galho: os 5 grandes (Torres,
## Tropas, Herois, UI, Falas) E cada sub-grupo dentro deles — cada torre
## (ex. "Torres/InfernalAlcance", abaixando os 3 NivelN de uma vez), cada
## herói/tropa/fala (ex. "Tropas/Orc" e ainda "Tropas/Orc/Especial"). audio_
## manager.gd soma o volume_db de TODOS os AudioGroup entre o nó do som e a
## raiz antes de tocar (ver AudioManager._group_volume_db), então um grupo
## dentro de outro grupo (ex.: "Torres/InfernalAlcance" dentro de "Torres",
## os dois com AudioGroup) acumula os dois ajustes. Deixe em 0 dB o que não
## quer mexer — só o valor afinado de cada som (volume_db no perfil) continua
## sendo o volume base.
@export_range(-60.0, 24.0, 0.5, "suffix:dB") var volume_db: float = 0.0
