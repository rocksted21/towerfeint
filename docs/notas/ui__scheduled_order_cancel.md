# Notas de `scripts/ui/scheduled_order_cancel.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
scheduled_order_cancel.gd — o botãozinho de CANCELAR da ordem AGENDADA
(2026-09-06, pedido do usuário: "abaixo da setinha amarela da ação agendada,
coloca um botão de CANCELAR — pode ser um ícone — pra caso eu queira desistir
da ação agendada").

─── POR QUE PRECISOU EXISTIR ───
Uma ordem selada que espera ouro fica N turnos parada no tabuleiro (carimbo
de ampulheta + rota tracejada dourada, ver match_renderer.
_draw_premeditated_order_marker). Até aqui só dava pra desistir dela com
ESC / botão-direito DENTRO da janela de decisão — e desde 2026-09-06 a
janela nem fica mais aberta nesse caso (ver TurnPhase._auto_advance_
scheduled). Sem um alvo de clique no mundo, a ordem agendada virava um
compromisso sem botão de "cancelar".

─── ONDE ELE MORA (3ª mudança, 2026-09-06) ───
VOLTOU pra JUNTO DO CARIMBO no tabuleiro — logo abaixo da ampulheta, que é
exatamente o que o pedido original pedia. Passou uma temporada preso no VÃO
da dock direita, mas nesse mesmo dia o núcleo P2 mudou pra dentro daquele
vão (ver game.CORE_POS_RED) e o X passou a nascer EM CIMA do núcleo. Os dois
brigavam pelo único buraco livre da dock.

O medo de ancorar no mundo (o X "pulando pelo tabuleiro") era da fase de
PLANEJAMENTO, quando o alvo da ordem muda a cada clique. Aqui a ordem já está
SELADA: o alvo é fixo até a virada, então o X fica parado embaixo do carimbo
o tempo todo. Reposicionado em pixel de tela a cada quadro (a câmera pode dar
zoom na faixa de virada) e preso dentro do viewport pra nunca sumir.

Fica FORA do fluxo de order_planning._plan_at: um clique aqui não arma ordem
nenhuma, só limpa `queued_order`/`order_sealed`. Nada foi pago ainda (o ouro
só sai em beat_cycle.consume_blue_queued_order, na virada), então não há
reembolso.

─── ONLINE ───
Vale nos DOIS lados. No cliente a "ordem agendada" é a prévia selada por
net_match._seal_client_preview em game.queued_order/order_sealed (os MESMOS
campos do azul) — então _should_show() já enxerga ela sem mudança. O que
faltava era avisar o host: _on_pressed manda a ordem {"action":
"cancel_queued"}, o host apaga _pending_client_intent/_pending_client_order
(ver NetMatch._on_order_received) e `red_queued` volta false no próximo
retrato. Sem isso o host executava a ordem na virada seguinte mesmo o
cliente tendo desistido. Nada foi testado ao vivo em 2 máquinas.

Nasce uma vez em MatchUI._make_ui (build()) e é atualizado todo quadro de
dentro de MatchUI._update_ui (tick()).
```

<a id="bloco-2"></a>
## `bloco-2`

```
"wave" mira uma LANE, não uma célula — sem `target` não há onde ancorar o
botão (e ela sela com um toque só, dá pra re-selar fácil). Todo o resto
das ordens seladas (tower/upgrade/capture/profane/feint/move-pra-relíquia)
mira uma célula e ganha o botão.
```

<a id="bloco-3"></a>
## `bloco-3`

```
ONLINE (cliente): a prévia é só local — o host ainda tem a intenção em
_pending_client_intent e a executaria na virada seguinte. Avisa pra ele
soltar (ver NetMatch._on_order_received, ramo "cancel_queued"); o resto da
limpeza abaixo é dos campos compartilhados e vale nos dois lados.
```
