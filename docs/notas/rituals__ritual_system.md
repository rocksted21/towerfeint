# Notas de `scripts/rituals/ritual_system.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ritual_system.gd — fachada do bloco de RITUAIS/ORDENS (ver REFACTOR_NOTES.md).
Tudo que é ordem/ritual/projeto do herói: caminhar até o alvo, começar/
pausar/retomar/completar/interromper um projeto (torre, upgrade, captura,
profanação, feint), a disputa de captura, o congelamento dramático do
INTERROMPER, e a escolha de ordem da IA.

Quebrado em módulos em 2026-09-08 (arquivo tinha passado de 2700 linhas).
Cada pedaço vive num arquivo próprio em scripts/rituals/ e é acessível
direto por `game.ritual_<nome>` — quem só conhecia `game.ritual_system.
<método>` continua funcionando, porque esta fachada encaminha todo método
que já era chamado de fora:
  ritual_freeze    — congelamento dramático, cacos, leilão (teatro)
  ritual_ai        — IA fácil do vermelho
  ritual_orders    — começar ordem, andar, chegar, iniciar projeto
  ritual_progress  — avançar/completar/interromper/abandonar um ritual
  ritual_contest   — disputa de captura e o lance secreto
  ritual_visuals   — anel de cast, prévia da torre crescendo, rota
  ritual_targeting — achar célula, footprint, alvo do interromper
  ritual_labels    — rótulos de ordem e a matemática da barra de progresso

`game` é a referência de volta pro Node2D da partida — mesmo padrão dos
outros delegates (tower_system, troop_system). Nasce em
arcane_feint_match.gd (ver scripts/match/match_bootstrap.gd).
```

<a id="ritualcolumn"></a>
## `RitualColumn`

```
A COLUNA DO RITUAL — quem mede a faixa vertical acima da torre e responde
"de que lado o bloco mora" e "esta célula tapa alguma coisa / sai do
quadro?". Ver scripts/rituals/ritual_column.gd. Preload e não class_name
pelo motivo de sempre neste projeto.
```
