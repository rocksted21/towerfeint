# Notas de `scripts/events/event_stage_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
event_stage_tuning.gd — os tempos da CHEGADA DE EVENTO (2026-09-07).

Pedido do usuário depois de jogar com amigos: "EVENTOS! está meio confuso...
ninguém entendeu nada". O problema não era um evento específico — era não
haver um MOMENTO em que o jogo diz, do mesmo jeito toda vez, "agora é um
evento, é ISTO, e é ALI". Ver scripts/events/event_stage.gd pro desenho.

Instância padrão em res://tuning/event_stage_tuning.tres.
```

<a id="fly-seconds"></a>
## `fly_seconds`

```
Tempo que o cartaz tem pra SAIR (o número voando pro dock) antes de a janela
abrir. Tem que cobrir BeatAnnounceTuning.flight_seconds, senão a janela nasce
por cima do cartaz ainda em voo — foi exatamente o que o usuário viu na
primeira versão ("o contador de turno e a palavra EVENTO ficaram em cima da
janela explicativa").
```

<a id="modal-seconds"></a>
## `modal_seconds`

```
Prazo do aviso de evento, em segundos. Bem maior que os 7s dos outros
avisos (game.DUAL_CONFIRM_SECONDS) porque este é o aviso que os dois
precisam LER — "pode dar um tempo de 20 segundos pra essa leitura".
Quem clica OK sai na hora; os dois clicando fecham antes do prazo.
```

<a id="ramp-seconds"></a>
## `ramp_seconds`

```
SEM ZOOM (2026-09-07, 2ª passada): o véu P&B continua, a câmera não se mexe
mais. Pedido do usuário — "tira esse zoom, só tá atrapalhando... vamos deixar
o zoom só pros interromper e feint e torre neutra". Com a câmera parada o
cartaz, a janela e o tabuleiro ficam todos no mesmo enquadramento, que é o
que fazia o desenho brigar consigo mesmo.
Rampa de entrada/saída do preto-e-branco (o mesmo véu da relíquia, ver
MatchUI._update_event_dim_and_zoom).
```
