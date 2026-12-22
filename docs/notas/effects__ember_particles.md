# Notas de `scripts/effects/ember_particles.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ember_particles.gd — fábrica de CPUParticles2D de brasa.

Existe por uma regra do usuário (2026-09-05): "sempre faça os efeitos de
Particles2D com GRADIENTE e terminando em ALPHA ZERO pra dar o efeito de
sumindo". Partícula que morre com alpha cheio pisca e some — o corte é
visível e fica barato. Aqui isso não é opcional: `make()` já devolve o nó
com color_ramp indo até alpha 0 e a escala encolhendo junto.

Módulo à parte (e não um punhado de linhas dentro de cada efeito) pra que
o próximo efeito herde a regra de graça, em vez de alguém lembrar dela.
```
