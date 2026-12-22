# Notas de `scripts/events/event_grab_celebration.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
event_grab_celebration.gd — a ARTE que surge acima da cabeça do herói quando
ele conquista um evento de mapa (2026-09-05, pedido do usuário: "todos os
eventos conquistados vão surgir algo em cima da cabeça com a arte que vou
colocar — fica padrão").

Mesma ideia de EventMarker.tscn / AttributeCell.tscn: a cena
(res://scenes/events/EventGrabCelebration.tscn) tem UM filho por tipo de
conquista, TODOS vazios e visible = false. Você arrasta a sua arte
(Sprite2D, TileMapLayer, CPUParticles2D, o que quiser) dentro do filho
certo no editor. show_for() liga só o do prêmio conquistado e deixa o resto
escondido.

Instanciada, posicionada e liberada por EventGrab.sync_visuals (ver
scripts/events/event_grab.gd) — um nó só, nos DOIS lados do online, seguindo
a cabeça do herói vencedor frame a frame enquanto o mundo está congelado.

prize_key (ver EventGrab.prize_key) -> nome do nó filho que deve aparecer.
```

<a id="show-for"></a>
## `show_for`

```
Liga só o filho do prêmio conquistado. Chamado uma vez, logo depois do
instantiate. Chave desconhecida (ou nó não montado no editor) simplesmente
não mostra nada — a comemoração continua (pose de vitória + estouro + fade
do marcador), só sem a arte na cabeça.
```
