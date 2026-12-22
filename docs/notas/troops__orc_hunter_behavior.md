# Notas de `scripts/troops/orc_hunter_behavior.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
orc_hunter_behavior.gd — script do Caçador Orc (goblin de lança), o
primeiro caso migrado pro padrão "um script por tropa" (ver
troop_behavior.gd). Antes disto era só uma entrada num Dictionary
genérico (TROOP_PROJECTILE_SCENES) — agora é um script de verdade,
pronto pra ganhar mais comportamento próprio no futuro sem precisar
mexer em arcane_feint_match.gd.

`projectile_scene` (herdado de TroopBehavior, ver troop_behavior.gd) é
quem decide o projétil. Pra trocar SEM editar código: no editor, criar
um recurso novo do tipo OrcHunterBehavior, salvar como
scripts/troops/OrcHunterBehavior.tres, arrastar a cena desejada (ver
scenes/Projectiles/) pro campo "Projectile Scene" no Inspector, e
trocar scripts/data/troop_behaviors.gd pra carregar o .tres em vez do
.gd. Sem esse .tres, o goblin continua atirando lança (valor padrão
abaixo, mesmo de sempre).
```
