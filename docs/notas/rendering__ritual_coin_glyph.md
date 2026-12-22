# rendering__ritual_coin_glyph.gd — a moeda da venda

Pedido do usuário em 2026-09-14, logo depois do botão VENDER ficar de pé
(ver `docs/notas/towers__tower_sell.md`): *"ao realizar a ação de vender tem que
aparecer a moedinha ali quicando e pulsando pra sinalizar a venda ao oponente"*.

## cabecalho

Entra na **pilha de selos** que já existe sobre a torre em ritual (ver
`render_orders._draw_ritual_action_word`), no lugar do selo de estado:

| ritual | o que aparece |
| --- | --- |
| construir | ícone do arquétipo |
| evoluir | o par `1 → 2` |
| **vender** | **a moeda quicando** |

A venda não tem arquétipo nem nível pra mostrar. O que o adversário precisa ler
ali é uma coisa só — *aquela torre está virando ouro* — e ele tem até o ritual
fechar pra INTERROMPER. Sem a moeda, uma venda era o único jeito de apagar uma
torre do tabuleiro sem ninguém ver nada acontecendo.

**O blefe mostra a MESMA moeda**, de propósito. Se `feint_sell` parecesse
diferente da venda de verdade não haveria o que morder — e a mentira é metade
da razão da venda existir.

## o número ao lado

Pedido do usuário no mesmo dia: *"e mostrando tb o tanto que ele vai lucrar com
a venda ao lado da moeda"*. O número é `TowerSell.refund_for` — exatamente o que
vai cair no cofre — na mesma chapa escura dos números de nível da torre (ver
`RitualLevelPair._draw_level`): é o mesmo tipo de dado sobre a mesma torre, tem
que ser o mesmo desenho.

É ele que transforma a moeda de aviso em **decisão**: o adversário só sabe se
vale gastar uma carga de INTERROMPER depois de ler quanto o outro vai embolsar.
E é por isso que o blefe mostra o mesmo número.

Moeda e número formam um GRUPO, e é o grupo que fica centrado na pilha — senão
a moeda ficaria no meio e o número pendurado pra fora.

## o movimento

Duas coisas somadas, e só isso:

- **quique** — meio seno por período, `-abs(sin(fase * PI))`. A moeda sobe,
  cai e **bate no chão**. É o que separa ela do selo do evoluir, que é um
  vai-e-vem senoidal sem pouso (`RitualStateGlyph._bob_offset`).
- **pulsação** — o tamanho respira em volta do tamanho base
  (`ritual_coin_pulse` 0.18 = varia de 82% a 118%). **Só a moeda pulsa.** O
  número quica junto, mas não muda de corpo: número trocando de tamanho o tempo
  todo não se lê, e este aqui existe pra ser lido.

Os dois usam **tempo de parede** (`Time.get_ticks_msec`), não `delta`: a moeda
tem que continuar quicando durante a revelação e as pausas dramáticas, que é
exatamente quando o adversário está olhando pra ela.

## tuning

Tudo em `TowerBadgeTuning` (`tuning/tower_badge_tuning.tres`), editável pelo
Inspector: `ritual_coin_icon`, `ritual_coin_size`, `ritual_coin_gap`,
`ritual_coin_hop_height`, `ritual_coin_hop_period`, `ritual_coin_pulse`,
`ritual_coin_pulse_period`, `ritual_coin_font_size`, `ritual_coin_text_gap`,
`ritual_coin_text_color`.

`height()` reserva o tamanho cheio (já pulsado) **mais** a altura do pulo, pra
moeda no topo do salto não invadir o que estiver desenhado acima dela.

A arte é `ui/icones/moeda.png`, a mesma do botão VENDER e da placa de ouro —
o vínculo visual é o ponto. Quando houver arte própria, troca o campo no `.tres`
e os dois lugares acompanham.
