# Notas de `scripts/match/auction_payout_scene.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
auction_payout_scene.gd — A CENA DE PAGAMENTO DO LEILÃO (2026-09-08).

Mesma família de cancel_scene.gd: um módulo estático desenhado pela
world_alert_overlay (z 10, acima de tudo) enquanto um congelamento dramático
está no ar — aqui o de kind "auction", aberto por
RitualSystem._begin_auction_payout. NÃO guarda estado de jogo: o de/para
lógico ({winner, loser, amount, mode}) mora em game.auction_payout e viaja no
retrato; o TEMPO sai da janela de freeze (game.freeze_started_ms/
freeze_until_ms), que NetMatch._apply_freeze_window já reancora no relógio
local do cliente — os dois lados desenham o mesmo rio de moedas sem campo de
tempo novo no protocolo.

POR QUE ELA EXISTE: o leilão é a mesma disputa pros dois prêmios (torre
neutra em ritual_system._resolve_capture_contest, relíquia em
map_event_system.resolve_contest) e a regra dele é a de Rising Sun — o
vencedor paga o lance e o lance INTEIRO vai pro perdedor. Apostar 0 e perder
é sair com a pilha do rival de lucro. Antes disso a conta caía num frame e o
jogador não sentia a moeda mudar de mão. Agora o mundo para ~4s e as moedas
atravessam a tela, uma a uma, da placa de ouro de quem venceu até a de quem
perdeu, com som de moeda em cada pouso.

TUDO EM RELÓGIO DE PAREDE (Time.get_ticks_msec): o mundo está em
Engine.time_scale = 0 durante a cena, então `delta` é zero e só o que conta
tempo real se move — ver [[feedback_frozen_block_wall_clock]].
```

<a id="anchor"></a>
## `_anchor`

```
A placa de OURO deste time, no mundo. HeroStatusStrip.draw carimba o centro
do número em game.hero_gold_anchor a cada frame (os dois lados desenham a
faixa, então o ponto é sempre atual). Reserva: a cabeça do herói, caso a
faixa não tenha desenhado neste frame.
```

<a id="gold-offset"></a>
## `gold_offset`

```
─────────── O PLACAR ANDA JUNTO COM A MOEDA (2026-09-08) ───────────
Antes disto a conta caía inteira no frame em que o leilão resolvia: quando o
rio começava, o número do PERDEDOR já estava com a soma toda, e as moedinhas
atravessavam a tela sem significar nada ("está totalmente artificial"). Agora
a placa desenha o ouro DESLOCADO por esta função: o vencedor volta a mostrar
o valor de antes de pagar e só perde o valor de cada moeda quando ela SAI da
placa dele; o perdedor mostra o valor de antes de receber e só sobe quando a
moeda POUSA. No fim do rio o deslocamento é zero nos dois lados e o número
bate com o ouro de verdade — nada aqui mexe no ouro lógico, é só leitura.

O rateio é acumulado (`_carried`), não "valor por moeda arredondado": a
soma das partes fecha exatamente em `amount` na última moeda, sem sobra de
1 de ouro aparecendo do nada quando o lance não divide pelo número de moedas.
```
