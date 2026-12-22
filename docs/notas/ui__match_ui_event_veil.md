# Notas de `scripts/ui/match_ui_event_veil.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
match_ui_event_veil.gd — o VÉU do evento (quebra de MatchUI.gd, 2026-09-09).
O retângulo preto e branco que cobre o campo na chegada de um evento, o
zoom da câmera que vem junto, o holofote que abre um buraco na célula do
evento e o encaixe do véu no quadro da câmera.

É a única parte da UI que mexe na CÂMERA — por isso mora sozinha.
```

<a id="veil-z"></a>
## `VEIL_Z`

```
Camada "preto-e-branco menos o que importa" (2026-08-26, pedido do usuário:
o congelamento da relíquia já pisca um feixe de luz — ver
match_renderer._draw_event_flash — mas ele quer MAIS: o resto da tela
dessatura, só a célula continua colorida, com zoom e uma piscadinha,
voltando ao normal quando o congelamento acaba).

─────── DENTRO DO MUNDO, NÃO ACIMA DELE (2026-09-05) ───────
Até esta versão o véu era um ColorRect dentro de uma CanvasLayer(layer=2).
CanvasLayer desenha SEMPRE depois de todo o layer 0 — e o mundo inteiro
(tabuleiro, torres, tropas, heróis, cena do cancelamento) vive no layer 0.
Ou seja: o véu passava por cima de tudo, sem exceção possível.

Print do usuário no INTERROMPER, em letras maiúsculas: "NÃO DEIXE OS HERÓIS,
A BARRA E O PROJÉTIL E O TEXTO EM PRETO E BRANCO. APENAS O RESTO DO MUNDO".
Uma tentativa anterior atacou isso pela GEOMETRIA (alargar o holofote pra uma
cápsula cobrindo a linha herói→barra, ver event_spotlight.gdshader) e não
resolveu, porque o problema nunca foi o formato do buraco: era a ordem de
desenho.

Agora o véu é um filho do próprio mundo, em z_index VEIL_Z. Como o shader lê
`hint_screen_texture`, ele dessatura exatamente o que já foi desenhado
ABAIXO dele e não toca em nada acima — e as camadas do mundo já estavam
separadas por z_index justamente pra isso (ver arcane_feint_match._ready):

  z -1 tabuleiro · 2 tropas          ← DESSATURAM
  ── VEIL_Z = 3 ──
  4 selos de torre · 5 HERÓIS · 7 bandeiras · 8 vida de tropa ·
  10 world_alert_overlay (barra, palavra, projétil, cacos, "CANCELADO")
                                      ← FICAM COLORIDOS

EFEITO COLATERAL ACEITO: selos de torre, bandeiras e as barrinhas de vida
das tropas também ficam coloridos, porque moram acima de VEIL_Z. São leitura
de estado, não cenário — o mesmo argumento que já mantém a HUD colorida.
Descer o véu pra z 1 dessaturaria as tropas junto com o chão, mas aí as
barrinhas de vida delas ficariam flutuando coloridas sobre corpos cinzas, que
é pior.

A RELÍQUIA E A COMEMORAÇÃO usam o mesmo véu e mudam junto: os heróis agora
continuam coloridos nelas também. É a mesma regra ("o mundo dessatura, os
atores não") aplicada aos três casos, não um caso especial do INTERROMPER.

mouse_filter IGNORE: o véu não pode interceptar clique nenhum, nem durante o
congelamento (a HUD continua respondendo, ver arcane_feint_match._process).
A HUD (CanvasLayer layer=5, ver MatchHUD.tscn) e a tela de fim de jogo
(layer 10) seguem intocadas — CanvasLayer continua desenhando depois do
mundo, que é o que sempre manteve os painéis coloridos e clicáveis.
```

<a id="veil-margin"></a>
## `VEIL_MARGIN`

```
Folga além da borda da tela, em pixel de mundo. O véu é reencaixado todo
frame (ver _fit_veil_to_camera) enquanto a câmera dá zoom, e um retângulo
justo demais deixaria uma faixa colorida piscando na beirada entre um frame
e o outro.
```

<a id="bloco-4"></a>
## `bloco-4`

```
ColorRect nasce BRANCO OPACO por padrão (bug visto 2026-08-26: cobria a
tela inteira desde o início da partida, mesmo sem relíquia nenhuma no
ar). O shader (ver event_spotlight.gdshader) reescreve a cor todo pixel
quando ativo, mas a cor-base do nó não pode depender só disso — por via
das dúvidas ela também fica transparente, e quem liga/desliga o véu de
verdade é `visible` em _update_event_dim_and_zoom, nunca alfa sozinho.
```

<a id="fit-veil-to-camera"></a>
## `_fit_veil_to_camera`

```
Encaixa o véu na área visível da câmera, em coordenadas do MUNDO. Precisa
rodar todo frame do efeito porque a câmera está dando zoom durante ele (ver
EVENT_ZOOM_FACTOR) — dentro de uma CanvasLayer isto era de graça (o ColorRect
ancorava na tela), no mundo é conta.
Vem do canvas_transform invertido em vez da conta do zoom à mão pelo mesmo
motivo do holofote logo abaixo: o transform já embute posição E zoom.
```

<a id="event-zoom-factor"></a>
## `EVENT_ZOOM_FACTOR`

```
Zoom-alvo relativo ao zoom de repouso (ver camera_base_zoom). Testado no
editor 2026-08-26: NESTE projeto valor MAIOR amplia (a base já é 2.0 — o
dobro de 1.0 — pra desenhar a pixel art ampliada de propósito), então o
fator tem que ser > 1 pra dar mais zoom ainda, não < 1 (isso deu zoom OUT,
errado). 1.7 = a célula da relíquia ocupa quase o dobro do espaço de tela
de costume.
```

<a id="event-ramp-in-end-t"></a>
## `EVENT_RAMP_IN_END_T`

```
Fases da relíquia, em TERÇOS da duração real do congelamento (não segundos
fixos) — se map_event_system.EVENT_FREEZE_SECONDS for retunado um dia, o
efeito reajusta sozinho junto, mesma ideia por trás de o próprio
congelamento estar amarrado a PROJECT_TICKS (ver map_event_system.gd). Com
EVENT_FREEZE_SECONDS = 1.5s (2026-08-26, pedido do usuário) cada terço vira
exatamente 0.5s:
0 → RAMP_IN_END (0-0.5s): câmera entra no zoom, P&B sobe junto.
RAMP_IN_END → HOLD_END (0.5-1.0s): câmera PARADA no zoom, P&B pisca em
cima do marcador (que já mostra o nome do prêmio o tempo todo, ver
map_event_system._draw_prize_tag).
HOLD_END → 1.0 (1.0-1.5s): os dois voltam juntos ao normal, terminando
exatamente quando o congelamento acaba (ver ritual_system._thaw) — sem
esse sincronismo o mundo "destravaria" com a tela ainda em P&B ou zoom.
```

<a id="update-event-dim-and-zoom"></a>
## `_update_event_dim_and_zoom`

```
2026-08-26 (pedido do usuário: "ficou legal isso" sobre o zoom da
RELÍQUIA): o mesmo zoom+véu agora também toca em cima de um INTERROMPER
bem-sucedido — ritual real cancelado OU feint flagrado (kind="cancel", ver
ritual_system._begin_dramatic_freeze/_try_resolve_interrupt). freeze_focus
já aponta pro alvo certo nos dois casos, então nada muda aqui além de
aceitar o novo kind.
```

<a id="bloco-9"></a>
## `bloco-9`

```
CHEGADA DE EVENTO (2026-09-07, ver scripts/events/event_stage.gd) tem
prioridade sobre o congelamento: ela dura o cartaz + os 20s de leitura da
janela, muito além do 1,5s do congelamento dramático que a abre. Enquanto
ela estiver de pé, o P&B, o zoom e o pulso vêm DELA — era isso o "o que
realmente falta é sinalizar onde é o evento, isso está nebuloso demais".
```

<a id="active"></a>
## `active`

```
"event_grab" = comemoração de conquista de evento (ver scripts/events/
event_grab.gd): mesmo zoom+véu, freeze_focus já aponta pra célula da
relíquia e o herói vencedor está adjacente, em quadro.
"auction" (2026-09-08) = a cena de pagamento do leilão: mesmo zoom+véu,
freeze_focus aponta pra célula disputada e os dois heróis estão nas faces
dela, em quadro — é justo onde as moedas voam de uma placa pra outra.
```

<a id="bloco-11"></a>
## `bloco-11`

```
Sem congelamento de relíquia rolando: o véu fica ESCONDIDO (visible =
false), não só transparente — é `visible` que decide se ele existe na
tela, o shader é só o "como" pra quando ele aparece. A checagem evita
reescrever o mesmo estado 60x por segundo o jogo inteiro.
```

<a id="bloco-12"></a>
## `bloco-12`

```
A FASE DE REVELAÇÃO (ver game.REVEAL_SECONDS) chegou a ter uma
inclinação de câmera própria — REMOVIDA em 2026-08-29 a pedido do
usuário no mesmo dia: com a câmera puxando pro lado de uma das
ordens, o outro herói saía de vista, e a pausa existe justamente pra
ver OS DOIS. A revelação agora acontece com a câmera parada no
repouso, e todo o destaque vem do desenho (véu, anéis, tracejado).
O véu P&B da relíquia também não entra na revelação: ela já tem o
escurecimento próprio (renderer._draw_order_reveal), e dessaturar por
cima apagaria justamente as cores de time que são a informação.
```

<a id="hold-t"></a>
## `hold_t`

```
Câmera parada (zoom_t fica em 1.0, herdado do valor default acima).
A piscadinha mora só aqui: 3 piscadas em cima do marcador+nome já
revelados pelo zoom — fmod(hold_t * 3.0, 1.0) faz o "acende" ganhar
60% de cada ciclo, então lê como piscar, não como flicker aleatório.
```

<a id="bloco-14"></a>
## `bloco-14`

```
Centro/raio do círculo colorido em PIXEL DE TELA, não de mundo: a câmera
está se movendo/dando zoom durante o próprio efeito, então precisa ser
recalculado todo frame. get_canvas_transform() já embute posição E zoom
da câmera ativa — mais confiável que reconstruir a conta do zoom à mão
(ver EVENT_ZOOM_FACTOR pro sentido certo do zoom neste projeto).
O véu vive no mundo desde 2026-09-05 e não ancora sozinho na tela — tem
que ser reencaixado a cada frame do zoom (ver _fit_veil_to_camera).
ANTES do holofote: os dois leem o mesmo canvas_transform, e o retângulo
precisa já estar no lugar quando o shader receber o centro.
```

<a id="apply-event-stage-spotlight"></a>
## `_apply_event_stage_spotlight`

```
O holofote da CHEGADA DE EVENTO: mesmo véu e mesmo shader do flash da
relíquia — só que comandados pelo EventStage, que sabe quanto o efeito ainda
tem que durar (o cartaz, a janela inteira e a dissolvida). O `mix` que vem de
lá já PULSA durante a leitura: é ele que faz a célula do evento respirar
enquanto o resto do mapa fica cinza.

SEM ZOOM (2026-09-07, 2ª passada, pedido do usuário: "tira esse zoom, só tá
atrapalhando... deixa o zoom só pros interromper e feint e torre neutra"). A
câmera fica no repouso: nada de `world_camera.zoom/position` aqui. Por isso o
véu ainda precisa ser reencaixado (ele vive no MUNDO, ver _fit_veil_to_camera)
e o centro do holofote ainda sai do canvas_transform — só que agora os dois
leem uma câmera parada.
```
