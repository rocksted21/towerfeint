# Notas de `scripts/troops/troop_entry_fade.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_entry_fade.gd — a tropa MATERIALIZANDO conforme entra no tabuleiro.

Uma função pura da posição: quanto mais atrás da PRÓPRIA borda a tropa
está, mais transparente ela é; ao cruzar a borda está inteira. Sem
cronômetro, sem campo novo no dicionário da tropa e sem nada pra mandar
pela rede — o cliente online calcula o mesmo valor a partir do mesmo `x`
que já viaja no retrato.

É "a própria borda", e não "a borda mais perto", de propósito: a tropa azul
termina a vida dela colada na borda VERMELHA (x = COLS-1), e uma conta por
distância faria ela desaparecer bem no momento mais importante da partida,
batendo no núcleo inimigo.

Ver troop_entry_tuning.gd pro porquê disto existir.
```
