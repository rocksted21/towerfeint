# Notas de `scripts/ui/loading/loading_peer_gate.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
A ETAPA 2: a partida online só é solta quando os DOIS aparelhos terminaram
de carregar (pedido do usuário, 2026-09-12: "só depois que os dois jogadores
estiverem no mapa solta o jogo, ou o tutorial caso seja o primeiro jogador
envolvido").

Antes disso cada lado trocava de cena assim que terminava o próprio load: o
aparelho rápido caía na cena2 e ficava olhando um tabuleiro sem adversário
enquanto o outro ainda montava. Na AULA isso era pior — a primeira lição
começa com o boneco do veterano andando, e o novato via o boneco parado.

O aperto de mão é o mais simples que existe:
  1. cada lado, ao fim da etapa 1, chama NetManager.send_loading_ready();
  2. o outro lado guarda NetManager.peer_loading_ready_latched (TRINCO, não
     só sinal — quem chega primeiro varia com a velocidade do aparelho, e o
     aviso pode chegar antes de a tela de loading nascer aqui);
  3. quando os dois trincos estão de pé, a tela solta a partida.
O trinco é zerado no COMEÇO de cada partida, nos dois caminhos que abrem
partida online (NetManager.start_match e _fusion_match_start) e no stop().

TIMEOUT (TUNING.peer_wait_timeout, 25s): um aparelho com build antiga não
manda o aviso nunca. Sem o teto, ele prenderia o outro na tela pra sempre —
com o teto, a tela solta assim mesmo e deixa um push_warning no Output.
A partida solta sem o aviso ainda funciona: quem chegar atrasado entra na
partida que já começou, como já acontecia antes desta etapa existir.

Não existe fora do online: `needed()` é MatchConfig.online_active, e em solo
o portão já nasce aberto (a segunda barra nem é desenhada).
```
