# Notas de `scripts/ui/first_match/build_call_plaque.gd`

Comentario longo que nao cabe no `.gd` (2026-09-09).

<a id="cabecalho"></a>
## `cabecalho`

```
build_call_plaque.gd — a PLACA "ERGA SUA TORRE" do beat 2 da guia da primeira
partida (ver first_match_coach.gd).

─── ANCORA VISUAL: O HALO E A CASA ───
Pedido do usuario (2026-09-09): "um aviso bem grande ali na zona de construcao
mesmo, combinando com o layout azul do Halo/grid... ai ela fica acostumada ja
a focar ali naqueles grids". Entao a placa fala a MESMA lingua de
build_zone_relight_layer.gd:
  - a mesma cor (VisualTheme.BLUE, #54c9ff);
  - halo = retangulos concentricos com alfa caindo por depth², pilha
    TRANSLUCIDA e nao blend aditivo (aditivo estoura a cor do que esta atras —
    mesmo motivo do _draw_halo de la);
  - Ls de canto apontando pra dentro — e o que faz ler como CASA DE
    CONSTRUCAO e nao mancha de luz;
  - respiracao no alfa e no comprimento dos cantos.
O titulo usa a fonte do jogo (GameLogo.pixel_font(), Press Start 2P), a mesma
dos titulos de tela.

─── ANCORA: ACIMA DA CABECA DO HEROI (2026-09-09, 2a passada) ───
Antes a placa morava sobre o centro da zona de construcao. So que ali ela
disputa leitura com o proprio grid azul (pedido do usuario: "ta confundindo
com os grids"). Agora a ancora e HeroMotion.draw_pos(game, time_local)
projetada pra tela + call_screen_nudge_y (negativo, sobe pra cima da cabeca —
-104 clareia o sprite do heroi inteiro). Fora das zonas, as DUAS (norte e
sul) ficam livres. _target_cells morreu.

─── NAO SAIR DA TELA (2026-09-09, 3a passada) ───
O heroi fica no CANTO (esquerda pro azul), entao a placa centrada nele vazava
a borda (relato do usuario: "ficou cortado, jogou muito pra esquerda").
Clamp: o conjunto (placa + caixinha do contador, largura em _prep_timer_width)
e empurrado pra dentro de [call_edge_margin_left, vp.x - call_edge_margin_
right] (as margens cobrem os docks de 128px) e y >= call_edge_margin_top. Um
`clampf(x, lo, maxf(lo, hi))` garante hi>=lo: se o conjunto for mais largo
que a tela util, ele encosta a esquerda e transborda pro centro em vez de
sumir (ai e encurtar o texto — REGRA ZERO).
PODE cruzar o meio da tela: cada iniciante ve a PROPRIA tela (dois novatos
podem se enfrentar, cada um no seu aparelho), entao nao ha o que sobrepor.
Chegou a ter clamp por METADE — foi revertido no mesmo dia.

─── MOEDINHA (2026-09-09) ───
Uma moeda (ui/icones/moeda.png) no fim da linha de apoio — o aviso
"indicativo" de que a torre gasta ouro (pedido do usuario, "super resumido").
Entra na largura do bloco (body_full_w) pra nao furar a moldura. Liga/desliga
em call_coin_hint. Fica so na 2a linha, entao "" em call_body some junto.

O MENU DE TORRE nao briga com a placa: quando ele abre, a placa DESVIA pro
lado OPOSTO da zona clicada — `_menu_dodge_target` le `game.tower_menu_target`
e as fileiras (sorted): alvo na faixa SUL -> placa sobe (-call_menu_dodge),
faixa NORTE -> placa desce (+call_menu_dodge). `_dodge` desliza suave (rampa
call_fade_in). Fechou o menu, volta a 0. (Tentativas anteriores: esconder a
placa, e empurrar o MENU 1 grid pra baixo — as duas revertidas.)

─── CONTADOR: CAIXA SIMETRICA ───
_draw_prep_timer desenha a caixinha com a MESMA altura da placa de texto e a
mesma folga `pad` em volta do numero (piso quadrado pra 1 digito nao virar
tira). Antes era um quadrado grande centrado na vertical — o usuario pediu
"simetrica com a caixa de texto a esquerda".

─── POR QUE CANVASLAYER, NAO NO MUNDO ───
O grid azul e um Node2D no chao (z 0), sujeito ao zoom da camera e a ordem de
z das pecas. A placa e TEXTO — no celular ele tem que sair nitido, e a camera
larga da cena2 tem zoom nao inteiro (fonte pixel escalada = borrada). Entao a
placa mora numa CanvasLayer (layer 8, ver first_match_coach._init), desenhada
em coordenada de TELA: o texto sai 1:1 e nao briga com sprite nenhum. Ela
"vive na zona" porque se reposiciona todo quadro em cima do centro da zona de
construcao PROJETADO pra tela (game.get_global_transform_with_canvas() *
centro_em_mundo — o mesmo truque de tutorial._update_arrow_cell).

─── RELOGIO DE PAREDE ───
_amount (fade de entrada/saida) e a respiracao contam Time.get_ticks_msec(),
NUNCA delta: a fase de decisao nasce de um congelamento com Engine.time_scale
= 0 e o delta do _process chega zerado — igual a build_zone_relight_layer e ao
build_focus.

─── CONTADOR REGRESSIVO (2026-09-09) ───
A faixa "PREPARACAO" (título + barra + botão PRONTO) foi REMOVIDA de
turn_zero_screen (_build_prep virou um nó vazio). No lugar, _draw_prep_timer
desenha os segundos que faltam (TurnZeroSystem.prep_seconds_left, hoje 20s no
.tres) numa caixinha à DIREITA da placa, no mesmo halo, âmbar abaixo de
call_timer_warn_at. Só na fase "prep". Sem PRONTO a preparação sempre corre o
tempo cheio — no online os dois lados esperam.

O GRID AZUL da zona (build_zone_relight_layer) não acendia na preparação
porque _hold_armed() exigia turn_phase.planning_open() (que só abre na 1a
decisão). Corrigido lá: phase == "prep" acende a zona inteira, sem hover.

─── FAIXA SUL ───
_target_cells so pega as casas vazias das DUAS fileiras de construcao mais ao
sul (a faixa NORTE fica cortada pela borda de cima da camera larga — ver
tutorial.gd, `forced_rows`, mesmo motivo). A regua (lo/hi por time, pular
tower_footprint_owner) e a mesma de build_zone_relight_layer._build_cells; se
uma mudar, a outra tem que acompanhar. call_screen_nudge_y sobe a placa um
tico pra nao cair em cima do herói estacionado na fileira de baixo.
```

<a id="meio-da-tela"></a>
## `meio-da-tela` (2026-09-29)

```
Usuário: "deixe ele no meio da tela como estava antes". No mesmo dia os
heróis foram morar no vão da Forja (topo do meio) e a placa, ancorada na
cabeça do herói, subiu junto. Agora `call_screen_center` (true) centra o
CONJUNTO placa + contador na tela; false volta à âncora no herói.
Também saiu o `and not coach.start_film_active()` do alvo: ele escondia a
placa durante o filminho da abertura, e a janela preta do filme saiu
(start_film_window=false) — a placa volta a aparecer na abertura como no
print dele. Backup: ../backups/tirar-janela-filme-abertura-2026-09-29/
```
