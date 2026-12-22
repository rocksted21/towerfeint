# Notas de `scripts/ui/match_beat_flight.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
match_beat_flight.gd — o ANÚNCIO DA VIRADA: um cartaz "TURNO 03" no meio da
tela, que depois solta o número pra voar até o compartimento dele no dock
direito (ver match_clock_dock.gd).

─── POR QUE ISTO EXISTE SEPARADO DO RELÓGIO ───
O anúncio da virada e o placar da virada são a MESMA informação em dois
momentos: "aconteceu" e "está anotado aqui". Emendar os dois com um voo
(2026-09-01) foi o que impediu o anúncio de ser um efeito que se perde —
quem se distraía não tinha mais como saber QUAL virada é a atual. Quando o
relógio saiu do tabuleiro pro dock (2026-09-05), o destino mudou de lugar
mas o voo continua sendo obrigatório: sem ele o número simplesmente TROCA
num canto da tela e ninguém vê.

─── AS DUAS COISAS QUE ESTAVAM ERRADAS (2026-09-06) ───
Relato do usuário: "eu nem sei se o número do turno está aparecendo na
tela; se estiver, está muito mal feito, eu nem consigo ver".

  1. O RELÓGIO ERRADO. O tempo do anúncio vinha de game.beat_pulse_left,
     que é decrementado por `delta` em match_loop. Só que a virada cai
     dentro do CONGELAMENTO dramático (ver reveal_phase._begin_order_reveal,
     chamado no fim de beat_cycle.start_beat): ali Engine.time_scale é 0 e
     delta chega ZERO — o match_loop nem alcança a linha do decremento. O
     anúncio ficava travado no primeiro quadro, e o primeiro quadro é o de
     alfa 0, porque ele nascia em fade-in. Resultado: durante a fase de
     decisão inteira o número não aparecia, e ele só voava lá adiante,
     quando o mundo voltava a andar — no meio do combate, fora de contexto.

     A correção é a mesma do RelightWave e do cancel_scene: RELÓGIO DE
     PAREDE (Time.get_ticks_msec). E o disparo é a BORDA de `game.beat`
     mudando de valor — nada de sinal novo nem campo novo no retrato de
     rede: o cliente online vê o anúncio porque o número da virada dele
     muda no mesmo instante (ver net_match._apply_snapshot).

  2. A FONTE ERRADA. O número saía na fonte de FALLBACK do motor (a Arial do
     sistema), em ouro, sem contorno, sobre o campo de batalha. Agora é a
     fonte do TÍTULO do jogo (Press Start 2P, via NameplateText — a mesma
     troca que a placa de nome do herói já tinha feito em 2026-09-04 pelo
     mesmo motivo), com contorno preto, halo, e a palavra TURNO em cima:
     "03" sozinho no meio da tela não diz o que é.

─── POR QUE EM ESPAÇO DE HUD, E NÃO DE MUNDO ───
A versão de 2026-09-01 desenhava em espaço de MUNDO porque a placa do
relógio também vivia lá. Com o destino sendo um nó de HUD, manter o voo no
mundo obrigaria a converter tela→mundo E a dividir o corpo da fonte pelo
zoom da câmera todo quadro, só pra o número pousar no pixel certo. Em HUD
não há conversão nenhuma.

Fica num Control de tela cheia irmão do dock, não DENTRO dele: o número
passa a maior parte do voo fora do dock, e um filho seria cortado pelo
painel.

Nasce em MatchUI._make_ui, logo depois do MatchClockDock (o destino tem que
existir antes de alguém mirar nele).
```

<a id="word-poster-shown"></a>
## `_word_poster_shown`

```
O último _draw pintou a palavra EVENTO? Um CanvasItem GUARDA os comandos do
último _draw — se a fase "word" acaba e ninguém chama queue_redraw de novo
(o que acontece no CLIENTE online: banner_active()/_start_ms já zeraram e
word_active() virou false no mesmo frame), o cartaz EVENTO fica CONGELADO na
tela por baixo da janela de aviso. Esta flag força UM redraw a mais no frame
seguinte pra limpar. Relato do usuário 2026-09-09: "a palavra EVENTO
continua dentro do modal".
```

<a id="bloco-3"></a>
## `bloco-3`

```
set_anchors_AND_OFFSETS_preset, nunca só o de âncoras: o preset de
âncoras sozinho nasce com keep_offsets = true no Godot 4, ou seja, ele
recalcula os offsets pra PRESERVAR o retângulo que o nó já tinha — e um
Control recém-criado tem retângulo 0x0. O cartaz continuava medindo zero,
`size * 0.5` no _draw dava o canto superior esquerdo, e o anúncio inteiro
saía colado no topo, metade dele fora da tela (relato do usuário
2026-09-07: "ele deveria aparecer no meio da tela mas está lá em cima,
fora da tela"). Aqui o retângulo tem que virar a TELA INTEIRA, porque é
dele que sai o meio da tela.
```

<a id="word-now"></a>
## `word_now`

```
Redesenhar só enquanto há cartaz. Fora disso o nó não custa quadro
nenhum — um CanvasItem guarda os próprios comandos e o último _draw
vazio continua valendo.
FASE DA PALAVRA (ver EventStage): o cartaz do número já foi embora e a
faixa reabre sozinha com EVENTO. Não há voo pra contar aqui — só o redraw.
```

<a id="bloco-5"></a>
## `bloco-5`

```
CHEGADA DE EVENTO (ver scripts/events/event_stage.gd): enquanto o
cartaz estiver segurando o NÚMERO (fase "number"), o relógio dele fica
PARADO em hold_seconds: o número não voa pro dock. Quando o EventStage
solta, o voo continua exatamente de onde parou — e só DEPOIS dele a
palavra EVENTO reabre a faixa sozinha (ver _draw_word_poster).
Empurrar o _start_ms pra frente é o jeito de congelar `_elapsed()` sem
inventar um segundo estado de fase aqui dentro.
```

<a id="poster-px"></a>
## `poster_px` (hoje `base_px` + zoom)

```
DOIS tamanhos: o do CARTAZ (o corpo cheio, com o estouro de entrada por
cima) e o de AGORA (o do cartaz encolhendo até o número parado no dock,
conforme o voo anda). O cartaz é medido no dele e não muda de lugar
quando o número parte — senão a faixa se remexia inteira na largada.
```

─── POR QUE ISSO VIROU ZOOM (2026-09-11) ───
Os "dois tamanhos" eram DOIS CORPOS DE FONTE DE VERDADE, recalculados a
cada quadro: `int(round(lerpf(poster_px, beat_font_size, eased)))`. Com o
cartaz em 52 (+14% de estouro = 59) e o pouso em 17, o voo de 0,75 s
passava por TODOS os inteiros de 59 a 17 — 43 corpos distintos em menos de
dois segundos.

Cada corpo novo faz o TextServer abrir um ATLAS DE GLIFOS próprio
(`MAX(corpo × oversampling × 8, 256)` arredondado pra potência de dois,
teto 1024) e guardar uma cópia da página em RAM junto com a da VRAM. Com o
`stretch/mode="canvas_items"` de 960×540 esticado numa janela de Mac, o
oversampling joga quase todos esses corpos na página de 1024×1024 — ~2 MB
cada, em RAM E em VRAM. Daí os ~50–60 MB de `tex` e os ~60 MB de `static`
que apareciam logo depois da tela herói-vs-herói, com `Δres = 0` (atlas de
glifo é RID do TextServer, não Resource) e sem mexer na TextureAudit (que
varre a CENA, e o atlas não está nela).

O atlas nunca é devolvido: a FontFile é `static var` no GameLogo e vive o
processo inteiro. Por isso o pico era um DEGRAU, não um pico — subia na
primeira virada e ficava.

A correção: rasterizar num corpo SÓ (`TUNING.number_font_size`) e fazer o
tamanho virar `draw_set_transform` — ver `ScaledText`
(docs/notas/ui__kit__scaled_text.md). O desenho é o mesmo; o cache da
fonte para de crescer. Contorno e halo continuam em pixel de TELA porque o
ScaledText desconta o zoom do `ring`.

Quem MEDE isso hoje é a linha FONTE da MemProbe (`corpos / atlas / MB`,
ver docs/notas/ui__debug__font_cache_probe.md): `corpos` subindo sozinho
durante a partida é sempre corpo de fonte animado em algum lugar.

─── O A/B MEDIDO (2026-09-11, tools/FontMemRun.tscn) ───
Mesma partida (orc vs vampire, 2 viradas), só trocando este arquivo:

```
ANTES   corpos 15 -> 42   static +67,9 MB   tex +77,8 MB
DEPOIS  corpos 15 -> 16   static  +3,5 MB   tex  -6,0 MB
```

Numa corrida mais longa (9 viradas) o antes chega a `corpos 15 -> 50`,
`static +89,9 MB`, `tex +98,3 MB`. E a correlação é linha a linha: `static`
e `tex` só se mexem no quadro em que `corpos` se mexe, a ~2,5 MB por corpo.
Quando `corpos` para, a memória para junto — não é vazamento de tropa, de
torre nem de terreno.

O cartaz e o voo foram fotografados nas duas versões e saem IDÊNTICOS: o
corpo base é o do auge (52), então a parte que o jogador lê parada está em
zoom 1,0.

Armadilha da bancada: `PerfLab.docks_plus_base_hud` ligado em
`user://debug_settings.cfg` ESCONDE a BeatFlight, e aí a medição dá pico
zero por motivo errado. Conferir a linha `[PerfLab] aplicado ... flags=` no
começo da corrida antes de acreditar no resultado.

<a id="canvas"></a>
## `canvas`

```
ONDE O NÚMERO ESTÁ AGORA. Interpola CENTRO com CENTRO (e topo com topo),
nunca canto com canto: o número encolhe durante a viagem, e um canto
esquerdo interpolado faria o texto deslizar de lado sozinho enquanto
diminui. O destino é o canto superior esquerdo do slot do dock (ver
MatchClockDock.beat_slot_global), convertido no centro dele aqui.
Cinto de segurança do retângulo: se por qualquer motivo o Control ainda
não foi dimensionado neste quadro, o meio da tela vem do viewport em vez
de virar (0,0) — o destino do voo (beat_slot_global) já é pixel de tela,
então as duas pontas continuam no mesmo espaço.
```

<a id="inner-w"></a>
## `inner_w`

```
A caixa abraça as DUAS linhas (legenda em cima, número embaixo), medidas
pela mais larga. A legenda fica ACIMA do número porque o número é o que
voa: ele já nasce na altura em que vai partir, e nada se reorganiza na
hora da largada.
```

<a id="draw-word-poster"></a>
## `_draw_word_poster`

```
O CARTAZ DA PALAVRA: a faixa reabre no mesmo lugar do número — que já voou
pro dock — com EVENTO sozinho dentro (2026-09-07, 3ª passada: "o número do
turno aparece, o número sai, e entra a palavra EVENTO"). Mesmas três passadas
de tinta do número (contorno, halo, cor) e a mesma placa com as duas réguas
de ouro: é o mesmo cartaz dizendo a segunda coisa, não um aviso novo.
```
