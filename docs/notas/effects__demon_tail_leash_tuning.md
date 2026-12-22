# Notas de `scripts/effects/demon_tail_leash_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
demon_tail_leash_tuning.gd — tuning do RABO DE DEMÔNIO da Torre Infernal
MeleeBase (ver demon_tail_leash.gd). Instância em
res://tuning/demon_tail_leash.tres, editável pelo Inspector (regra do
projeto: valor de ajuste vira Resource, não const no código).

Um .tres só, com os três níveis dentro: o efeito é PERMANENTE na torre
(não nasce e morre a cada tiro), então não faz sentido uma cena por nível
como era na primeira versão — o nível só muda tamanho, alcance e o quanto
a ponta fica cravada.
```
