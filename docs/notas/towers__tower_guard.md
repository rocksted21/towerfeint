# tower_guard.gd — a DEFESA EM PESSOA

<a id="cabecalho"></a>
## cabecalho

2026-09-29. Ele: "jogar o shield lá de longe tá muito simplório?... o ataque carregado é
TOTALMENTE PREMEDITADO... dá pro herói defensor chegar e defender bem no hit". E depois:
"o efeito de movimento daquela skill que tiramos [a investida do INTERROMPER] é muito bom...
usa esse movimento pro defender... vai ficar ÉPICO... pode usar colorrect como o shield".
E, no meio: "NÃO quero time stop, vai ficar muito longo o jogo".

Como ficou:
- Tocar DEFESA (carta, anel, IA, cliente — todos passam por `TowerHealth.try_shield`, que com
  `guard_enabled` manda pra cá): paga os 2 de mana e o herói sai na INVESTIDA do antigo
  INTERROMPER — linha reta, clones e risco na cor do herói — com o jogo RODANDO (0,3-0,8 s,
  os números do `hero_movement_tuning.tres`). A célula dele muda na hora (a regra sabe que ele
  está lá); o desenho alcança na corrida (`InterruptDash.draw_run` com o relógio da partida).
- Pousa na casa livre do lado da torre MAIS PERTO de quem vem bater (`_stand_cell`) e fica de
  GUARDA virado pro rival, com o escudo provisório na frente (placa de aço, borda na cor do time,
  `assault_charge_layer.gd`, camada sem shader).
- Na pancada (`TowerAssault._tick_charge`): com alguém de guarda do lado (`keeper_of`), NÃO entra
  dano — faíscas no escudo, som do impacto, escudo pisca branco (`on_block`).
- A guarda acaba sozinha quando o ataque acaba, ou se ele sai do lugar, leva outra ordem ou cai
  atordoado; aí ele fica ocioso e volta pra casa andando (`send_idle_hero_home`). Fora de casa a
  mana não enche — defender custa os 2 pips + o tempo longe.
- Só dá pra defender com o herói LIVRE (`hero_free`): sem obra, sem atacar, sem skill em campo,
  fora do ULT, de pé. Voltando pra casa conta como livre. Herói ocupado = a hora de atacar.
- Pode tocar do grito do rival até a pancada (`struck`): com a investida em ~0,5 s não precisa de
  folga de 1 s pra chegar.
- IA: a mesma entrada (ai_tower_shield → try_shield), e o LiveOrders não dá ordem nova pro herói
  vermelho de guarda.

Online: retrato `tg_b/tg_r` = [torre, pé, de onde saiu, viagem, pouso, segundos desde a saída] e
`tgk_*` = pancadas seguradas (o cliente pisca o escudo quando sobe). A célula viaja no retrato de
sempre. O som do "puxão" na saída só toca no host (pendência).

Chave: `tower_assault_tuning.tres → guard_enabled` (false = escudo arremessado de antes) e
`guard_shield_color`. Backup: `../backups/defesa-em-pessoa-2026-09-29/`. Não conferido rodando.

<a id="dbz"></a>
## Estilo Dragon Ball (2026-09-29, mesma tarde — substitui o "sai na hora" acima)

Ele testou e pediu: "tem que ser meio DRAGON BALL Z... o defensor tem 5 s pra clicar... depois
1 s sem NENHUMA ação... ele pode tá fazendo qualquer coisa (obra, upgrade, skill, ULT)... vai
calcular o momento certo de chegar bem na hora do impacto". E: "pode ser 4,5 s pra apertar".

Linha do tempo (carga de 6 s = `attack_seconds`; 4,5 s desde 2026-10-03, ver towers__assault_charge.md#carga-4-5):
- do grito do rival até `guard_click_cutoff` (1,5 s) antes da pancada: tocar DEFESA ARMA a defesa
  (paga os 2 de mana; escudinho pulsando na cabeça dele, `assault_charge_layer._draw_marks`). Vale
  com o herói fazendo qualquer coisa, MENOS atacando (ou indo atacar) e atordoado (`can_leave`).
- a `guard_lock_seconds` (1 s) da pancada: TRAVA (`locked`) — nenhuma carta acende (CardRules),
  ordem nova espera (LiveOrders azul e vermelho), skill e ULT recusam. Ele larga o que fazia: sai
  da skill/ULT em campo (`HeroLaneUnit.retire` — a ULT acaba), a ordem ativa cai; a OBRA fica
  esperando e ele volta pra ela depois (send_hero_back_to_active_project, travado enquanto isso).
- a saída é marcada pra `impacto - duração da investida` (mínimo 0,3 s): a corrida pousa NO
  quadro do impacto (o relógio da corrida é a hora planejada, não a do quadro em que o tick viu).
- pancada: quica no escudo (ver acima). Depois ele volta pra obra ou pra casa.
Desarma sozinha se o ataque sumir ou ele cair atordoado (a mana não volta).
Online: `tga_*` = [torre, travada] da defesa armada, além do `tg_*`/`tgk_*`.
Backup desta etapa: `../backups/defesa-dbz-2026-09-29/`. Não conferido rodando.

<a id="onde-pousa"></a>
## Onde ele pousa (2026-09-29, "no norte o filminho aconteceu fora da tela")

No mapa de lanes largas a zona do norte é a fileira 0/1, colada no topo; a primeira versão deixava
ele pousar EM CIMA da torre, fora do quadro. Agora (`_stand_cell`/`_best_stand`): flanco primeiro
(mesma fileira, até 2 casas, como o INTERROMPER), cima/embaixo custam +80 e a borda do mapa nem
entra; e soma o `RitualColumn.stand_cost` de sempre — que inclui `off_frame` (pixels do herói acima
do quadro da câmera). "Perto de quem bate" pesa só 10 por casa pra não passar por cima disso.

<a id="estouro"></a>
## Estouro da defesa (2026-09-29, junto do hit stop)

Pancada segurada: por `charge_hit_stop` (0,5 s, mínimo 0,35) o escudo incha 45%, treme e fica
branco; clarão 0,08 s, anel de choque branco + anel na cor do time, 8 raios dourados pro lado do
rival (`assault_charge_layer._draw_block_burst`). Relógio de parede (`block_age`), cliente dispara
pelo `tgk_*` de sempre. Não conferido rodando.

<a id="cara-a-cara"></a>
## Cara a cara (2026-09-29, substitui "Onde ele pousa" acima)

Ele: "mandei atacar uma torre no norte, carregou pra bater na direita, o defensor foi ao norte do
herói e saiu da tela". Regra nova (`_face_cell`): pousa na casa COLADA no atacante, na direção em
que ele mira a torre (eixo dominante, igual à pose de carga). Pode cair em cima da torre — é só o
instante da defesa, e a volta pra casa é `_manhattan_path` (atravessa torre). O flanco antigo
(`_best_stand`) só entra sem atacante ou com a casa fora do mapa.
Backup: `../backups/hit-stop-2026-09-29/tower_guard_antes_cara_a_cara.gd`. Não conferido rodando.

<a id="pousa-no-martelo"></a>
## Pousa no MARTELO (2026-09-29, ataque à distância)

Com a onda (`charge_wave_seconds`), o defensor sai pra pousar em `TowerAssault.slam_time` (o martelo
no chão), não no impacto da torre; a onda (`wave_of`) morre no escudo dele. Conferido rodando em
clone (bancada AssaultShot, só no clone): norte atacante 3 / defensor 2 / arte 1; sul 5 / 6 / 7.

<a id="animacao-de-defesa"></a>
## Animação de defesa (2026-09-29) — e o COLORRECT saiu

Ele: "tira todo colorrect". A placa de aço e o escudinho na cabeça não são mais desenhados; a
defesa é a POSE do herói: folha "guard" (7 quadros = referência + 6), padrão igual pros 4:
Gorlas escudo de madeira rebatendo (contato 5), Velara casulo de asas (4), Zarak capa + fogo (4),
Lumali parede de gelatina (4). `guard_frame`: sobe até o contato, CONGELA nele durante o estouro
(`block_span` = hit stop, 1 s) e termina. Estouro: halo/miolo ATRÁS do defensor, clarão + anéis +
12 raios na frente (`assault_charge_layer`). Regra das defesas: todo ataque chega em linha reta
na frente do defensor (nada do céu, nada brotando do chão), e o estouro é do ATAQUE.
Conferido rodando em clone (AssaultShot), norte e sul, 4 defensores.

<a id="barra-no-norte"></a>
## Barra no norte + ARMADA na carta + rebatida em pixel art (2026-09-29, noite)

- `covers_bar`: defensor de pé EMBAIXO da torre (lado norte) esconde a barra de vida dela até a
  guarda acabar ("tira a barra... depois volta"). No sul ele fica em cima, a barra não atrapalha.
- Sem escudinho na cabeça: a carta DEFESA escreve ARMADA (EN: ARMED) no lugar do custo e fica acesa
  com brilho cheio enquanto a defesa está armada ou de guarda (`card_rules.state`, `set_armed`).
- A rebatida virou PIXEL ART (PixelLab: pixen 64px + animate_image, 9 quadros):
  `FX/defesa/rebatida.png`, `block_fx_scale` 1,0, `block_fx_seconds` 0,6. Um quadro trazia um
  disco cinza no meio — os pixels cinza foram apagados na folha. `block_fx_sheet` vazio = volta o
  estouro por código.
