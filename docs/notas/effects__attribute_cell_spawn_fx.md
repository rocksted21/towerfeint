# Notas de `scripts/effects/attribute_cell_spawn_fx.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Rajada de atenção tocada no instante em que uma Célula de Atributo
(GAME_DESIGN.md §9.2.1, rascunho 2026-08-28) aparece num grid neutro —
pedido do usuário: "faça o efeito do evento pra chamar a atenção",
mesmo princípio do congelamento+som da Relíquia (map_event_system.
_announce_prize), só que aqui é 100% visual e local à célula, sem parar
o mundo. Duplicata de TowerUpgradeShockwave.gd (mesma partícula
circle_03.png) — anel que estica saindo do centro e some.

Autodestrói sozinho: quem instancia não precisa dar queue_free().
Cor default é o Roxo neutro do jogo (VisualTheme.NEUTRAL); chamar
apply(cor) tinge de outra cor se um dia fizer sentido (ex.: reaproveitar
isto pra outro evento com identidade de time).

Editável no editor: o Sprite2D "Ring" (textura/tamanho/escala final) e o
CPUParticles2D (textura/quantidade da fagulha). 2026-08-28: trocado de
"esticar o sprite cheio" pra um shader de onda de choque
(shaders/shockwave_ring.gdshader, ref. explosão da Estrela da Morte) — o
sprite fica parado numa escala grande e o shader desenha só o ANEL,
expandindo o raio e afinando a espessura com o tempo. A textura
circle_03.png segue no Sprite2D só pra manter import/bounds; o desenho
real é procedural (distância ao centro do UV), então o shape dela não
importa mais.
```
