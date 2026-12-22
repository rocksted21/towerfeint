# Notas de `scripts/rituals/ritual_labels.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="project-progress-ratio"></a>
## `_project_progress_ratio`

```
A conta é `progress` (ticks FECHADOS) + `beat_fraction` (o pedaço da
batida em curso). Na virada, `beat_left` é resetado ANTES de `progress`
avançar (a revelação pausa o jogo no meio da virada) — nessa janela a
barra mostraria só os ticks fechados e "voltaria" visualmente por meio
segundo. Por isso guarda o `_peak_ratio`: o MAIOR valor que a barra já
mostrou na tela (Dictionary é por referência, então persiste sozinho em
game.blue_project/red_project). O valor DEVOLVIDO é sempre o pico — a
barra do ritual não anda pra trás nunca. Quando o progresso cai DE
VERDADE (desistência, decaimento) quem baixa usa _rewind_project_progress,
que apaga o pico junto.
```

<a id="project-action-word"></a>
## `_project_action_word`

```
O blefe de CONSTRUÇÃO (type "feint" com slot) diz "CASTANDO TORRE" igual à
obra real — senão o P2 lê o blefe de graça pelo rótulo. A palavra da ação
fica piscando em cima do alvo enquanto o ritual roda (ver
MatchRenderer._draw_ritual_action_word), sempre no gerúndio.
```
