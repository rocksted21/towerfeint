# Notas de `scripts/troops/troop_visual_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_visual_tuning.gd — tamanho BASE das tropas de nível 3 (visual_level,
ver "visual_level" em troop_visuals.gd/_update_troop_visual_node), num
Resource próprio editável pelo Inspector sem mexer em código (regra do
projeto: valor de tuning vira .tres, não const espalhado pelo script).
Instância padrão em res://tuning/troop_visual_tuning.tres, carregada via
preload em troop_visuals.gd — mesmo padrão de ComebackLaneTuning
(scripts/match/comeback_lane_tuning.gd).

Pedido do usuário 2026-09-01: "aumente o tamanho de todas as tropas nv3
para 0.75". Funciona como a tropa ESPECIAL já funciona (ver
ESPECIAL_TROOP_SCALE em troop_visuals.gd): SUBSTITUI a escala base de
sempre (game.TROOP_VISUAL_SCALE, hoje 0.625) só pra quem é nível 3, em vez
de multiplicar em cima dela — é assim que 0.75 realmente cresce a tropa
(0.625 -> 0.75), não encolhe.
```
