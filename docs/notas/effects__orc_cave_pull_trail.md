# Notas de `scripts/effects/orc_cave_pull_trail.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
orc_cave_pull_trail.gd — poeira arrastando atrás de quem a Caverna do Orc
agarrou (troop.outro == "entering_cave", ver _sync_pull_trail em
troop_visuals.gd e _orc_cave_pull_one em orc_tower.gd). Pedido do usuário
2026-08-28, junto com o puff na boca (orc_cave_suction_effect.gd): "algo
pra mostrar visualmente que a caverna puxou o inimigo" — isto aqui marca
QUEM foi pego, não só ONDE a caverna mordeu.

Mesmo molde do fogo/maldição (burning_effect.gd/marca_infernal.gd): filho
do corpo da tropa, NÃO se autodestrói por tempo — quem pendurou
(_sync_pull_trail) chama extinguish() quando "outro" deixa de ser
"entering_cave" (chegou na boca ou a torre sumiu no meio do caminho).
```
