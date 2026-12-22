# Notas de `scripts/match/core_hitbox.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
core_hitbox.gd — ONDE, exatamente, o núcleo pode ser atingido.

SEM class_name de propósito (mesmo motivo de core_gate.gd): arquivo novo só
entra no cache de classes globais depois de uma varredura do editor. Quem usa
faz `const CoreHitbox = preload("res://scripts/match/core_hitbox.gd")`.

─── POR QUE ISTO EXISTE ───
Pedido do usuário 2026-09-06, depois de ver a tropa pontuar no vazio: "o
hitbox do núcleo está completamente torto — no P1 o dano é causado em outro
grid, no P2 perto do grid do núcleo. Chega de adivinhar! Criei o nó Area2D
'HitBox' em cada um dos núcleos: é ali que as tropas devem mirar e caminhar
pra causar dano, e só quando topar é que causa dano."

Ele está coberto de razão. A linha de chegada e o afunilamento eram DOIS
números escritos à mão em troop_movement.gd (a coluna da borda e o
wide_offset 0.5), cada um casado com a posição do núcleo POR COINCIDÊNCIA —
e no dia em que o núcleo mudou de lugar (foi morar no vão da dock, ver
CORE_POS_BLUE) os dois ficaram apontando pro lugar antigo. Um alvo desenhado
na cena não tem como sair de sincronia com ele mesmo.

─── O QUE ESTE ARQUIVO FAZ ───
Acha o Area2D "HitBox" dentro da arte instanciada do núcleo (ver
CoreGate._ensure_node) e devolve o retângulo dele em MUNDO. Quem usa:
  • troop_movement._score_goal_x — a linha de chegada vira a BORDA do
    hitbox que fica de frente pra quem está marchando;
  • troop_movement._core_funnel_offset — a altura pra onde a tropa é puxada
    nas últimas células vira o CENTRO do hitbox.

─── SE NÃO ACHAR ───
Devolve um retângulo vazio e cada chamador cai no comportamento antigo (a
borda do tabuleiro / o meio da faixa). A arte do núcleo nasce no primeiro
_process da camada dele, então os primeiros quadros da partida rodam sem
hitbox — e é justamente por isso que o caminho de fallback não pode ser um
erro.
```

<a id="cache"></a>
## `_cache`

```
team -> {"shape": CollisionShape2D, "rect": Rect2}. A busca na árvore roda
uma vez por partida por time; depois é só reler a transformada (a arte
treme quando leva golpe, ver CoreGate._shaken_center, então o retângulo é
recalculado a cada chamada a partir do nó guardado).
```

<a id="near-edge-column"></a>
## `near_edge_column`

```
A borda do hitbox que fica DE FRENTE pra quem vem marchando, em coluna de
tabuleiro (a mesma unidade de troop.x). `from_left` = quem ataca vem da
esquerda (o time azul), então ele encosta na borda ESQUERDA do alvo.
Devolve `fallback` quando não há hitbox.
```
