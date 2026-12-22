# Notas de `scripts/effects/attribute_cell_spawn_fx2.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Versão 2 da rajada de spawn da Célula de Atributo — pedido do usuário
(2026-08-28): reproduzir a explosão da Estrela da Morte só com
CPUParticles2D, sem shader. Três camadas, todas one-shot:

  Clarao       - bola de plasma (FX/light_ocluder.jpg, blend ADITIVO;
                 o jpg não tem alpha, em blend normal viraria um
                 quadrado preto).
  AnelDeChoque - o anel achatado saindo do centro (circle_03.png do
                 pack Kenney). O achatamento é o scale do próprio nó
                 (y = 0.32) + inclinação, virando elipse em perspectiva.
  Estilhacos   - destroços SEM textura: o Godot desenha um quad de
                 1x1 px, então scale_amount é o tamanho do caco em
                 pixels (por isso 4..12, e não os 0.02 de sempre).

Tudo já vem com emitting = true na cena, pra dar pra ver o efeito no
editor sem rodar o jogo. Autodestrói sozinho: quem instancia não
precisa dar queue_free().
```
