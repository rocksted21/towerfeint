# Notas de `scripts/match/auction_payout_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
auction_payout_tuning.gd — os números da CENA DE PAGAMENTO DO LEILÃO
(2026-09-08), num Resource editável pelo Inspector (regra do projeto: valor
de tuning vira .tres, não const espalhada). Instância padrão em
res://tuning/auction_payout_tuning.tres.

─────────────── O QUE ISTO ENCENA ───────────────
Até esta data o leilão (ver ritual_system._resolve_capture_contest e
map_event_system.resolve_contest — a MESMA disputa, dois prêmios) resolvia
num frame só: a conta do ouro caía instantânea e sobrava só o placar
flutuante "AZUL X x Y VERMELHO". O usuário: "não estou sentindo a mesma
emoção que eu sentia jogando Rising Sun — colocar zero moeda na mão e o
oponente colocar um monte, e mesmo perdendo eu ganhava e dava risada dele.
Isso está passando batido."

A regra do leilão já É essa: o VENCEDOR paga o próprio lance e esse lance vai
inteiro pro PERDEDOR (não pro banco). Apostar 0 e perder = sair com a pilha
do rival de lucro. A cena existe pra o jogador SENTIR isso: o mundo para por
~4s e as moedas do lance vencedor atravessam a tela, uma a uma, da placa de
ouro de quem venceu até a placa de quem perdeu, com som de moeda em cada
pouso.

─────────────── TEMPO DE PAREDE, ANCORADO NO FREEZE ───────────────
Toda a animação sai da própria janela de congelamento dramático
(game.freeze_started_ms / freeze_until_ms, kind "auction") — igual à
comemoração de evento (ver EventGrabTuning). NetMatch._apply_freeze_window já
reancora essa janela no relógio local do cliente com a mesma duração, então
os dois lados desenham o mesmo rio de moedas sem campo de tempo novo no
protocolo. O de/para lógico ({winner, loser, amount, mode}) viaja em
game.auction_payout.
```

<a id="coin-min"></a>
## `coin_min`

```
─────────────────── O RIO DE MOEDAS ───────────────────
Quantas moedas o rio mostra no lance MÍNIMO e no MÁXIMO. O lance real (1..N
de ouro) é mapeado nessa faixa — não dá pra voar 200 sprites, e não precisa:
o que conta é a leitura de "pilha atravessando", não a contagem exata (o
placar de texto já diz o número).
```

<a id="sound-every"></a>
## `sound_every`

```
─────────────────── SOM ───────────────────
Toca "UI/Moeda" (play_ui_local) a cada N moedas que pousam. 1 = toda moeda;
num lance grande isso vira metralhadora, então 2 dá o "tlin-tlin-tlin" sem
saturar. Ver AuctionPayoutScene._drive_sound.
```
