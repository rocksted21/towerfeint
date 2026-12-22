# Notas de `scripts/ui/loading/loading_screen_tuning.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
Os knobs das duas etapas, em res://tuning/loading_screen_tuning.tres
(Inspector). Regra do projeto: valor de tuning vira Resource, não const.

Os que mais mexem no que se vê:
  step_frames        quadros de respiro ENTRE dois passos de load. Era o
                     par de `await process_frame` escrito na mão no
                     match_loading antigo; sem eles tudo roda no mesmo
                     quadro e a tela aparece congelada, agora com barra e
                     tudo.
  min_stage_seconds  tempo mínimo da etapa 1. Num PC rápido os passos
                     acabam antes de a barra desenhar e o jogador só vê um
                     flash.
  peer_wait_timeout  quanto a etapa 2 espera o outro aparelho antes de
                     soltar assim mesmo. 0 = espera pra sempre (não use em
                     build de jogador).
  go_hold_seconds    a placa "VAI" com as duas barras cheias antes da troca
                     de cena — é o único quadro em que o jogador vê que a
                     espera acabou por BEM, e não por timeout.
```
