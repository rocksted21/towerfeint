# Notas de `scripts/data/troop_behaviors.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_behaviors.gd — registro tipo de tropa -> script de comportamento
(ver scripts/troops/troop_behavior.gd). Tropa sem entrada aqui não tem
comportamento próprio nenhum — arcane_feint_match.gd cai no fallback
genérico de sempre (hoje: projétil do Beholder). Adicionar uma tropa
nova ao "script por tropa" é só criar o script em scripts/troops/ e
somar uma linha aqui — nada em arcane_feint_match.gd muda.
```
