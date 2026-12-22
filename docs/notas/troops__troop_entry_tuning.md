# Notas de `scripts/troops/troop_entry_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_entry_tuning.gd — os números da ENTRADA EM CENA da tropa (2026-09-06).

Pedido do usuário: "vamos fazer com que os spawns agora nasçam em offset da
câmera? está feio eles nascerem do nada assim — olha como o beholder nasce
na print". Ele estava vendo o reforço PISCAR na existência bem na beirada do
tabuleiro. Duas causas, uma resolvida em cada campo daqui:

  1. O reforço da BASE nascia exatamente na borda (x = 0 / COLS-1), dentro
     do campo de visão. Os reforços de TORRE já nasciam pra fora dela e
     entravam marchando (ver TOWER_REINFORCEMENT_FORMATION_LEAD_CELLS em
     tower_system.gd) — a base era a única que não tinha esse cuidado.
  2. Nascer fora da borda só resolve enquanto a dock TAPA aquele pedaço da
     tela. Desde que a dock quebrou em dois blocos (2026-09-06) existe um
     vão no meio dela por onde se vê justamente a faixa de nascimento — daí
     o segundo campo, que faz a tropa MATERIALIZAR conforme entra em vez de
     contar com o painel pra esconder o nascimento.

Instância padrão em res://tuning/troop_entry_tuning.tres.
```

<a id="base-lead-cells"></a>
## `base_lead_cells`

```
Quantos grids ATRÁS da própria borda o reforço da BASE nasce. Mesmo valor e
mesma ideia do rank 0 da formação de torre — a tropa entra caminhando de
fora pra dentro em vez de "aparecer" na linha.

Custo: a 0.68 célula/s (game.TROOP_SPEED), cada grid aqui atrasa o primeiro
encontro em ~1.5s. Os dois lados nascem iguais, então o ponto de encontro
não muda de lugar — só acontece um pouco mais tarde.
```

<a id="fade-cells"></a>
## `fade_cells`

```
Em quantos grids a tropa termina de MATERIALIZAR, contando da própria
borda pra fora: no limite ela está invisível, na borda está inteira.

Não é um cronômetro — é função pura da posição dela (ver
troop_entry_fade.gd). Por isso vale pra todo mundo de graça: reforço de
base, formação de torre, o que nascer fora da borda um dia. E não tem
estado nenhum pra sincronizar no online.
```
