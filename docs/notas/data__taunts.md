# Notas de `scripts/data/taunts.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
taunts.gd — quarto pedaço tirado do arcane_feint_match.gd (2026-08-21,
continuação do refactor pra desinchar o arquivo gigante). Só TEXTO puro
— bancos de frase de provocação — nenhuma lógica (ver _pick_taunt em
arcane_feint_match.gd, que sorteia sem repetir a última escolha do MESMO
banco).
```

<a id="bluff-cancel-taunts"></a>
## `BLUFF_CANCEL_TAUNTS`

```
Provocações do INTERROMPER que acerta um blefe (ver _mark_cancelled_ritual):
um pool em vez de "ERA FEINT!" fixo, senão a mesma piada morre na terceira
vez. Sorteada uma vez por cancelamento e guardada na marca — não pode
reamostrar a cada frame, senão o texto pisca trocando de frase sozinho.
```
