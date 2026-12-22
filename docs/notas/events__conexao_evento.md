# Notas de `scripts/events/conexao_evento.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
conexao_evento.gd — arco elétrico que liga o marcador de um evento de mapa
(RELÍQUIA / Célula de Atributo) ao herói que está parado ao lado dele
(pedido do usuário 2026-08-30: o herói chegava na célula do evento e
ficava plantado ali sem nenhum sinal de que estava "puxando" o prêmio).

A cena é só arte de partícula (ver conexao_evento.tscn) — 3 CPUParticles2D
em blend aditivo emitindo ao longo do eixo X local. Este script cuida de
UMA coisa: manter as duas pontas grudadas, uma no Area2D "conexao" do
marcador e a outra no herói.

Quem cria o arco (map_event_system._update_links) preenche `from_node` e
`to_point` ANTES do add_child.
```

<a id="base-half-length"></a>
## `BASE_HALF_LENGTH`

```
Meia-largura (eixo X local) em que os emissores foram calibrados no .tscn
(emission_rect_extents.x). O arco NÃO usa `scale` pra esticar — isso
engrossaria as faíscas junto; em vez disso reescala emission_rect_extents.x
e o `amount` de cada emissor, mantendo o tamanho e a densidade das faíscas
constantes em qualquer distância.
```

<a id="to-point"></a>
## `to_point`

```
Ponta do herói: um Callable() -> Vector2 (coordenada de mundo). É Callable
porque o herói não é um nó de cena — ele é desenhado à mão frame a frame
(ver match_renderer._draw_hero), então quem cria o arco passa uma função
que devolve a posição atual dele.
```
