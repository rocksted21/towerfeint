# Notas de `scripts/towers/vampire_mist_tuning.gd`

<a id="cabecalho"></a>
## cabeçalho

```
Ajuste da NÉVOA GUIADA da elite do Vampiro (2026-09-28). Instância padrão:
tuning/vampire_mist_tuning.tres.

- enabled: ligado = fio de névoa por alvo e os tiros restantes da salva voam
  para pontos aleatórios do alcance até o teto de 2/4/6 no teste atual. No impacto, aparece
  MissileImpactEffect e o sprite do fio some. Desligado = mordida no caixão,
  leva de esqueletos e salva cheia.
- launch_delay: segundos entre o caixão abrir e o 1º fio sair. 0 = sai
  junto com a névoa do caixão (o rascunho que o usuário aprovou). ~0.8 =
  fim da reza, onde os esqueletos saíam.
- wisp_speed: grids por segundo do fio (o esqueleto andava 3 = 3x a tropa).

O visual do fio e do rastro está na cena scenes/Projectiles/VampireMistWisp.tscn;
o impacto usa scenes/Projectiles/MissileImpactEffect.tscn.

O teto de alvos NÃO é daqui: é o elite_max_targets de
tuning/tower_baseline_tuning.tres, o mesmo das outras três elites.
```
