# Notas de `scripts/effects/orc_cave_suction_effect.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
orc_cave_suction_effect.gd — puff de poeira/pedra na boca da Caverna do Orc
no instante em que ela agarra um inimigo (pedido do usuário 2026-08-28:
"precisamos criar algo pra mostrar visualmente que a caverna puxou o
inimigo" — até aqui só existia a provocação em texto, pequena e fácil de
perder no meio da luta, ver world_alert_overlay.gd). Instanciada por
orc_tower.gd/_orc_cave_pull_one bem no momento em que o puxão é aceito, na
posição do marcador ENTRADA_CAVE; nasce, dispara as partículas e se
desfaz sozinha — mesmo molde do KamehamehaImpact (sem API, um "toca e
some").
```
