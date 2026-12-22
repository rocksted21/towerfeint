# Notas de `scripts/troops/troop_behavior.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_behavior.gd — base do "script por tropa" (Profundidade A do
refactor, ver REFACTOR_NOTES.md). Tropas continuam sendo Dictionary
dentro de troops: Array[Dictionary] em arcane_feint_match.gd — isso NÃO
muda aqui. O que muda é ONDE mora o comportamento específico de um tipo:
em vez de um "if hero == X" espalhado nas funções de combate, a tropa
especial ganha um script próprio (ver orc_hunter_behavior.gd) que
sobrescreve os métodos abaixo.

`extends Resource` (não RefCounted) DE PROPÓSITO: assim cada tropa vira
um arquivo .tres que abre no Inspector do editor, com
`projectile_scene` arrastável — em vez de precisar editar código pra
trocar o projétil de uma tropa.

Todo campo/método aqui devolve um valor "neutro" (null/vazio) por
padrão — uma tropa SEM comportamento próprio (a maioria hoje) nunca
precisa de entrada em TROOP_BEHAVIORS (ver
scripts/data/troop_behaviors.gd) e cai direto no fallback genérico de
sempre em arcane_feint_match.gd.

Pra adicionar comportamento a uma tropa nova: criar um .tres desse
tipo (ou de uma subclasse, se precisar de lógica além de um campo
exportado) em scripts/troops/, e registrar o CAMINHO do .tres em
scripts/data/troop_behaviors.gd. Nada em arcane_feint_match.gd muda.
```

<a id="projectile-scene"></a>
## `projectile_scene`

```
Projétil PRÓPRIO desta tropa quando ataca à distância (ver
_fire_beholder_projectiles em arcane_feint_match.gd). Vazio/null = usa
o projétil padrão do jogo (cajado do Beholder) — é o que toda tropa
fazia até 2026-08-21 (bug: caçador orc atirando magia em vez de lança).
Editável no Inspector ao abrir o .tres desta tropa.
```
