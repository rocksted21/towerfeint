# Notas de `scripts/towers/vampire_mist_volley.gd`

<a id="cabecalho"></a>
## cabeçalho

```
A NÉVOA GUIADA da elite do Vampiro (2026-09-28). Substitui a mordida no
caixão + a leva de esqueletos: sai um fio de névoa por inimigo e os tiros que
faltam até o teto do leque voam para pontos aleatórios do alcance
(EliteVolley.fill), com ou sem inimigos. Os pontos aleatórios só deixam nuvem
quando algum inimigo é atingido.

Quem chama é VampireTower._vampire_cultist_ritual (ver
towers__vampire_tower.md#nevoa-guiada). Liga/desliga em
tuning/vampire_mist_tuning.tres (`enabled`).

Sem class_name de propósito: vampire_tower.gd dá preload, que não depende do
cache de classes do editor.
```

<a id="launch"></a>
## `launch`

```
1. Filtra quem ainda está vivo (a lista veio do telegraph) e ordena pela
   ORDEM DE MIRA da torre (TowerAim.sort_troops).
2. Corta os alvos vivos no teto do leque
   (TowerBaselineTuning.elite_max_targets, 2/4/6 no teste atual) e completa os espaços com
   pontos aleatórios no alcance (EliteVolley.fill).
3. Um alvo Dictionary recebe um fio teleguiado; um ponto Vector2 recebe um
   fio em voo reto, que acerta a área no pouso (EliteVolley.ground_hit). A
   nuvem aparece apenas quando um inimigo recebeu dano.
4. Solta os fios pelo EliteFanCadence: o 1º na hora, os outros espaçados por
   uma fração da recarga, e cada atrasado reconfere se a torre ainda é do
   dono, se não foi desligada, se não caiu no apagão e se ainda está no
   `beat` que iniciou a salva.
5. `launch_delay` > 0 põe um timer na frente de tudo, com a mesma checagem.

Timer inicial, tiros escalonados e voo guardam o `beat` de origem. Se a
virada mudar antes do lançamento ou do impacto, o fio atrasado é cancelado;
ele não pode atingir uma tropa da rodada seguinte.

Devolve em quantos segundos o último fio sai. Em todos os níveis, o primeiro
fio é lançado junto da abertura do caixão; ele fica aberto até o último
disparo da salva (2/4/6 fios no teste atual) e depois permanece fechado pelo mesmo tempo que
ficou aberto antes de aceitar outra salva.

Cada fio toca o mesmo som de disparo que cada esqueleto tocava
(_vampire_play_skeleton_shot) — o volume da torre não mudou com a troca.
```
