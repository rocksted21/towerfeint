# Notas de `scripts/troops/lich_behavior.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
lich_behavior.gd — Lich (especial do infernal). Só decide o projétil da
skill de projétil (uma das 3 que ele alterna, ver "cast_duration" em
troop_registry.gd e _resolve_pending_casts/_fire_lich_missile em
troop_system.gd) — Grimório e Pilares de Fogo não usam este campo (o
Grimório tem projétil PRÓPRIO fixo em troop_abilities.gd, Pilares de
Fogo não usa projétil nenhum). Pedido do usuário 2026-08-22.

Era o Míssil Arcano (Projectile_Lich_MissilArcano.tscn, cristal ciano) —
trocado pro Tornado de Fogo (Projectile_Lich_Tornado_Fogo.tscn) no
retema de gelo pra fogo do Lich, 2026-08-27.
```
