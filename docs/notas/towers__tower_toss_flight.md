# towers__tower_toss_flight

## cabecalho

Nasceu em 2026-09-10 de uma queixa do usuário sobre o caixão da
Torre_Vampire_Alcance: **"está sendo disparado parecendo um laser... vai numa
velocidade constante e quando chega para abruptamente"**.

Três defeitos somados, e vale saber quais eram porque cada um tem um culpado
diferente:

1. **A curva errada.** O caixão não trazia `metadata/flight_style`, então
   `TowerProjectileFlight._flight_style_for` caía no sorteio por hash do
   caminho da cena (`_FLIGHT_STYLES`) — o caixão tirou um estilo de
   serpenteio lateral. Um caixão fazendo "S" no ar. Resolvido declarando o
   estilo na cena: `"arremesso"`.
2. **Velocidade constante.** Os outros estilos arqueiam com `sin(PI*t)`, que
   amortece sozinho perto do chão — a coisa chega deitada, deslizando. Aqui a
   altura é a parábola de verdade, `4t(1-t)`: a descida acelera até o último
   quadro. É a diferença entre pousar e cair.
3. **A freada seca.** O voo terminava com a posição final e nada mais. Agora
   o pouso quica (`land_bounce`), pedido do usuário: *"dar um pulinho de
   quicando"*.

Também vale por que a rotação **não** segue a tangente do voo, como fazem os
outros estilos: um caixão apontando pra onde vai é um dardo. Ele tomba devagar
(`TOSS_SPIN`, o mesmo giro do caixão do ultimate da Velara) e o quique
endireita ele deitado no chão.

## Quem usa

- `tower_projectile_flight._fire_tower_projectile` (host) e
  `net_vfx_replay` (cliente), pelo estilo `"arremesso"`. Os dois caminhos
  chamam o **mesmo** `step()` — o caixão do cliente não pode voar diferente do
  caixão do host.
- `projectile_caixao_vampire.play_impact()` chama `land_bounce()` no pouso, o
  que serve tanto pro caixão da torre quanto pros da barricada do ultimate da
  Velara (os dois passam por `play_impact`).

## Ajuste

Os valores ficam na CENA do projétil (Inspector, aba Metadata), não no código:

| meta | pro que serve | caixão hoje |
|---|---|---|
| `flight_style` | tem que ser `"arremesso"` pra entrar aqui | `"arremesso"` |
| `travel_time` | tempo de voo (padrão do jogo: 0.4) | `0.55` |
| `travel_arc_height` | altura do arco em px; sem ela, `toss_arc_height(span)` | `72.0` |
| `travel_spin` | quanto tomba no ar, em radianos; `0` = não tomba | `0.5` |

O quique em si (altura, quantos pulos, achatada) mora nas constantes do
módulo — é o "peso" do objeto, não o tiro.

## land_bounce_seconds

Existe porque o caixão fica um tempo FECHADO no chão antes de abrir
(`VAMPIRE_COFFIN_OPEN_DELAY`, 1s) e esse prazo conta **do pouso**. O quique
come a primeira fatia dele em vez de se somar a ele — senão cada caixão
demoraria meio segundo a mais pra começar a bater, e a torre inteira ficaria
mais fraca sem ninguém ter mexido em dano.

O laço de `land_bounce_seconds` é uma cópia do laço de `land_bounce`. Se mexer
num, mexa no outro.
