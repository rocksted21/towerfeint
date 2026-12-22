# Notas de `scripts/rendering/targeting_layer.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
targeting_layer.gd — camada só do "modo de mira": quando o jogador arma uma
ação do dock direito (CAPTURAR / PROFANAR / INTERROMPER / FEINT / evoluir),
escurece o tabuleiro e acende um retículo pulsante em CADA célula-alvo
válida (ver OrderPlanning._valid_action_target_cells /
MatchRenderer._draw_targeting_overlay).

Mesmo motivo das outras camadas do projeto (tower_badge_layer.gd etc):
desenhar isto no _draw() do tabuleiro (z_index -1) deixava o retículo ATRÁS
da arte da torre — e o alvo de CAPTURAR/PROFANAR É uma torre. z_index 9:
acima de torre (1), tropa (2), herói (5), badges/bandeiras (6-7) e barras
de vida (8); abaixo só dos avisos flutuantes (world_alert_overlay, 10).

Serve desktop e CELULAR: no toque não existe hover pra caçar o alvo, então
os alvos acesos são a única forma de saber onde tocar.
```
