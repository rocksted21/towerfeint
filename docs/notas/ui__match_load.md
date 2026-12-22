# Notas de `scripts/ui/match_load.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
match_load.gd — porta ÚNICA pra cena2.tscn (2026-09-10, ver
docs/TAREFA_musica_sob_demanda.md seção 4.5). Antes eram 5 pontos
diferentes chamando `change_scene_to_file("res://scenes/cena2.tscn")`
direto — cada um teria que lembrar de preparar música/arte antes de trocar
de cena, e um dia alguém ia esquecer um. Agora os 5 chamam
`MatchLoad.abrir(tree)`, que troca pra scenes/ui/MatchLoading.tscn — quem
faz o trabalho de carregar é aquela tela (ver
docs/notas/ui__match_loading.md), não esta função.

Os 5 pontos (conferidos com grep, a lista original da tarefa citava 6 —
ver docs/notas/audio__music_manager.md#preparar-partida pro porquê da
diferença):
  scripts/ui/title_screen.gd            (_on_tutorial_pressed)
  scripts/ui/hero_select.gd             (_on_play_pressed, modo AI)
  scripts/ui/hero_select_online_sync.gd (_on_match_starting)
  scripts/ui/lobby_screen.gd            (_on_match_starting)
  scripts/ui/match_ui_game_over.gd      (_on_game_over_replay_pressed)

Em todos os 5, MatchConfig.player_hero/ai_hero/player_anthem_index já
estão certos ANTES da chamada (loadout já escolheu, ou o payload online já
foi aplicado) — MatchLoad e MatchLoading só LEEM esse estado, não decidem
herói nenhum.
```
