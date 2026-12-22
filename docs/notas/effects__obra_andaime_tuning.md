# Notas de `scripts/effects/obra_andaime_tuning.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
Números do ANDAIME (ver docs/notas/effects__obra_andaime.md), editáveis no
Inspector em tuning/obra_andaime_tuning.tres.

- enabled: false volta a torre crescendo e a barra antiga do cancelamento.
- frames: o SpriteFrames com os 4 filmes. A VELOCIDADE de cada filme se ajusta
  no painel do SpriteFrames (martelando 9 q/s, desabando 14 q/s na estreia); a
  queda fora do nó (cancelamento, blefe) lê a mesma velocidade de lá.
- pile_hold_seconds / fade_seconds: a pilha de tábuas parada e o sumiço. A
  queda inteira precisa caber na vida da marca de cancelamento
  (CANCEL_LABEL_SECONDS depois do golpe, 2,55 s): 9 quadros a 14 q/s + 0,6 +
  0,35 = ~1,6 s.
- windup_shake_scale: o tremor da preparação é o mesmo da barra (2,6 px); num
  objeto de 64 px ele lê menor, daí o multiplicador.
- flash_boost: a piscada e o estalo clareiam o andaime inteiro (cor acima de 1
  no draw_texture) em vez do retângulo branco da barra.
- offset_largo / offset_estreito: ajuste fino se o pé não assentar no footprint.
- type_icon_offset_largo / _estreito (2026-09-16, pedido do usuário depois do
  1º print: "posiciona o ícone do tipo de torre mais abaixo, no meio da torre,
  pra mostrar o martelinho batendo"): com andaime na tela o ícone do arquétipo
  sai da pilha de selos de cima (RenderOrders._draw_ritual_action_word, que
  travava na borda de cima da tela e cobria a plataforma do martelo) e senta
  no meio do andaime. Largo +5 cai no cruzamento do X; estreito +2 cai na
  plataforma do meio. O ícone tem 16 px (TowerBadgeTuning.ritual_type_icon_size).

Valores de estreia (2026-09-16), nada testado ao vivo.
```
