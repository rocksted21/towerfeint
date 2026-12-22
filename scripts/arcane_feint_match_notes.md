# arcane_feint_match.gd — notas de projeto

Blocos de comentário longos extraídos de `arcane_feint_match.gd` para enxugar o arquivo. Cada `## <ancora>` aqui corresponde a um `## ver arcane_feint_match_notes.md → <ancora>` no código, logo acima do `const`/`var`/`func` que ele explica.

---

## ROWS

2026-08-24: +1 fileira (de 7 pra 8) pra abrir a lane do topo (ver TOP_LANE)
— TODA fileira do jogo (zonas de torre, rotas centrais, rodapé) subiu 1
índice em relação ao numero antigo. ORIGIN.y desceu (ficou mais negativo)
na MESMA quantidade, então o mapa clássico (sem nenhuma lane extra) ocupa
exatamente os mesmos pixels de antes — só o índice numérico mudou, nada
visual, pra quem já jogava sem os flancos.

## TOP_LANE

Fileira 0 — a nova, criada em 2026-08-24 (pedido do usuário: "criar um novo
grid horizontal... vai ficar acima da primeira linha, perto do 3x"). Espelha
o rodapé: flanco que só a zona de CIMA alimenta, e só quando
MatchConfig.map_lanes == 3 (ver _apply_map_layout). Antes desta fileira só
existir, o vão azul acima da fileira 0 antiga era decoração pura — a arte
do chão (TileMapLayer "chao" em cena1.tscn) ainda não cobre essa área;
quem estende o piso é o usuário no editor (regra do projeto: usuário cria
a cena, Claude faz o código), o código já lê/desenha a fileira certa.

## FOOTER_FEEDER_ROW

Fileira 6 (a colada no rodapé, "grid 6" na contagem 1-based do jogador) —
só a torre cuja linha MIRADA (ver tower_feeder_row logo abaixo) é
exatamente esta alimenta e defende o rodapé (ver
tower_system._tower_reinforcement_lane_pool). A fileira 5 (a outra da
mesma zona) continua alimentando as rotas centrais, igual sempre foi.
Pedido do usuário 2026-08-24: ele queria decidir a lane NA HORA de
construir, clicando numa linha ou na outra da zona de baixo — não a zona
inteira empurrando pro rodapé de uma vez.

"Linha mirada" e "âncora" são a MESMA coisa pra melee_base/melee_especial
(1 célula de altura no nível 1 — a âncora delas é a própria linha
clicada). Alcance/especial já nascem com 2 células de altura e a ÂNCORA
delas sempre cola na linha de baixo da zona (ver
tower_system._tower_anchor_row), então usar a âncora faria as duas linhas
da zona se comportarem igual — por isso tower_feeder_row guarda a linha
mirada separada da âncora, e é ELA (não a âncora) que decide a lane. Vale
pras duas zonas, cima e baixo.

## neutral_tower_cell

Célula REAL da torre neutra do meio nesta partida. Igual a NEUTRAL_TOWER_CELL
no tabuleiro clássico; com lanes largas ela é reancorada junto com as torres
de abertura (ver _move_starting_towers_to_zone), então todo código de runtime
que procura a forja/Altar do meio em game.towers tem que ler ESTA, não a
constante — senão o .has() falha e a forja nunca acorda (achado 2026-08-29).

## wide_central_lane

Lanes LARGAS (cena2.tscn, 2026-08-26). Continuam sendo DUAS lanes, mas cada
uma passa a ocupar 2 fileiras em vez de 1 — o espaço vem das fileiras de
flanco (0 e 7), que deixam de existir como rota e são engolidas pelas zonas
de construção. Layout atual:

  fileiras 0-1 : zona de construção norte
  fileiras 2-3 : lane superior, id 2 (espalha pra 3)
  fileiras 4-5 : lane inferior, id 4 (espalha pra 5)
  fileiras 6-7 : zona de construção sul — o PÉ da torre para na 7
                 (ver tower_system._tower_anchor_row); a 6 é só reserva
                 pro nível 3 crescer pra cima
  fileira    7 : também o cantinho dos heróis (ver HERO_HOME_*). Herói e
                 pé de torre dividem a fileira; o herói tem z_index maior
                 pra desenhar por cima.

Cada lane tem UM id lógico só (combate/alvo/bloqueio continuam exatos, ver
TroopCombat._same_lane); a segunda fileira é espalhamento visual, decidido
por "wide_offset", que escorrega enquanto a tropa anda (ver
TroopMovement._drift_inside_wide_lane) e é lido por
_troop_visual_row. Fica no Inspector porque é escolha da CENA: cena1
continua com o tabuleiro clássico, cena2 nasce com as lanes largas.

## FIELD_LANE

CAMPO UNICO (2026-08-29, decisao do usuario: "esses 4 grids virarem uma lane
so de combate... as tropas andam e conseguem bater ate atras ou do lado dos
inimigos"). As duas lanes largas de 2 fileiras viraram UM campo de 4
fileiras (2,3,4,5) onde nao existe mais 'lane' como regra de combate.

Nao foi capricho: com pelotao desligado, cada corpo passou a ocupar espaco
proprio e a lane de 2 fileiras nao tinha pra onde escoar. Toda tentativa de
resolver por regra (teto de populacao, fila de espera) so escondia o aperto
em outro lugar. Com 4 fileiras a tropa tem pra ONDE DESVIAR — e a tropa que
desvia nunca precisa parar atras de ninguem, entao a fila (e o travamento
que ela causava) deixa de existir por construcao.

Implementado REUSANDO o que ja havia: todo mundo fica na mesma lane
(FIELD_LANE) e a altura de verdade continua sendo o `wide_offset` 0..1 da
tropa, so que agora ele estica por FIELD_SPAN fileiras em vez de 1. Assim
_troop_visual_row segue sendo o unico lugar que converte altura em pixel, e
_same_lane (igualdade de lane) passa a valer pra todo mundo sozinho — que e
exatamente o "bate em quem estiver perto, na frente, do lado ou atras".

## CAMERA_ZOOM_CLASSIC

Zoom da câmera (ver _ready). CAMERA_ZOOM_CLASSIC é o valor de sempre e
hoje é o ÚNICO — todo layout de mapa usa ele.
2026-09-01: existiu por algumas horas um CAMERA_ZOOM_BOTH_LANES := 1.75
que afastava a câmera nos mapas com os dois flancos abertos (pra tentar
caber a fileira extra). O usuário pediu pra tirar: afastar deixava tudo
pequeno demais e o jogo "não parecia mais o mesmo". Se a fileira de um dos
flancos voltar a ficar cortada, resolve MOVENDO a câmera (CAMERA_Y_*), não
mexendo no zoom.

## BEAT_PULSE_DURATION

REMOVIDA em 2026-09-06, junto com BEAT_PULSE_MAX_SCALE e beat_pulse_left.
Era o relógio do anúncio de virada, contado em `delta` — e a virada cai
dentro do congelamento dramático (Engine.time_scale = 0), onde delta é
zero: o contador não andava e o anúncio ficava preso no primeiro quadro.
O anúncio virou um cartaz com relógio de PAREDE próprio, disparado pela
borda de `beat`; ver scripts/ui/match_beat_flight.gd e
scripts/ui/beat_announce_tuning.gd (os números são editáveis no
Inspector, em tuning/beat_announce_tuning.tres).

## STARTING_GOLD

Ouro só entra na tesouraria quando uma nova batida começa. Isso cria
janelas reais de escassez: gastar agora significa abrir mão de respostas
até o próximo depósito.
2026-09-06: o número saiu daqui — virou `starting_gold` no
`res://tuning/economy_tuning.tres` (`const STARTING_GOLD := MATCH_TUNING.
starting_gold`), na mesma tabela que os preços que ele compra. Valor **40**:
com a torre base a 20, 30 forçava a mão; 40 abre a abertura num leque (2
bases, ou 1 elite + troco, ou segurar pro alcance, ou base + blefe).
2026-08-26 (histórico): caiu de 45 pra 35 junto com o mapa de abertura vazio
(ver `towers` abaixo). Com 35 a primeira compra JÁ é uma escolha: melee_base
cabe na virada 1 e ainda sobra troco; alcance custa esperar uma virada. É
isso que faz a torre avançada demorar de verdade em vez de ser a
abertura padrão. BLEFE (10) continua cabendo na virada 1 com folga — de
propósito: blefar tem que ser uma abertura viável.

## TURN_INCOME

─── ECONOMIA EM DEGRAU (2026-09-04) ───
TURN_INCOME e os custos de AÇÃO deixaram de ser `const`: os números moram em
res://tuning/economy_tuning.tres (ver EconomyTuning, que explica o porquê) e
são reescritos AQUI a cada virada por EconomySystem.apply_to_beat.

Continuam com nome de constante, em CAIXA ALTA, de propósito: são lidos como
`game.INTERRUPT_COST` em uns 30 lugares (order_planning, tower_context_menu,
net_match, ai_brain, tutorial, emote_system) e renomear tudo isso só pra
obedecer a convenção de minúsculas seria muito risco por nenhum ganho. O que
mudou pra quem lê é só uma coisa: o valor não é mais o mesmo a partida
inteira.

Estes valores iniciais são os da FASE 1 do tuning padrão; quem manda de
verdade é o .tres, aplicado já na primeira virada.

## _tutorial_starting_gold

Ouro inicial do TUTORIAL: a soma exata das três compras do roteiro (a torre
base + interromper + blefe), ver o bloco do tutorial em _ready.

2026-09-04: era a const 70, escrita à mão quando esses três preços eram
constantes. Com a economia em degrau eles moram no .tres (ver EconomySystem)
e um ajuste de tuning deixaria o roteiro sem dinheiro pro último passo sem
ninguém perceber. Agora é somado dos preços de verdade, já aplicados pela
economia quando isto roda (economy.apply_to_beat vem antes em _ready).

## ANTHEM_COST

HINO (2026-09-02, ver HeroAnthemSystem/scripts/rituals/order_planning.gd
ramo "hero_anthem"): custava 30 (igual capturar/profanar/interromper);
baixado pra 15 em 2026-09-03 a pedido do usuário — o hino é um buff de
marcha temporário, não uma ação-núcleo como os rituais de 30, e a esse
preço ele passa a caber numa jogada a mais por partida em vez de ser a
única coisa que dá pra fazer no turno.

## INTERRUPT_FREEZE_SECONDS

Congelamento dramático do INTERROMPER (ver ritual_system._begin_dramatic_freeze): o mundo
inteiro para no instante em que o ritual é cancelado.
Interromper é ação-núcleo do jogo — sem essa pausa o cancelamento passa
despercebido no meio da movimentação de tropa.

─────────────────────── O MAPA DA CENA (2026-09-05, 2ª passada) ───────────
A 1ª versão durava 2s e empilhava TUDO no frame do impacto: estalo, fala do
herói, clarão, cacos e o risco no rótulo saíam todos no mesmo instante
(0.70s). Queixa do usuário: "um monte de coisa acontecendo em 1,35" —
a cena passava sem dar tempo de ler nenhuma das partes.

Agora cada sub-evento tem seu PRÓPRIO atraso depois do impacto, e o único
instante que continua sendo um soco só é o golpe em si (projétil pousa +
estalo + clarão), porque isso É um evento único:

  0.00 - 0.35s  o mundo desliza até parar (ver CANCEL_SLOWMO_SECONDS)
  0.35 - 1.35s  PREPARAÇÃO: o herói golpeia e a barra treme, ainda inteira
  1.15 - 1.35s  silêncio absoluto (ver CANCEL_SILENCE_BEFORE_IMPACT)
  1.35         O GOLPE: projétil pousa + estalo + clarão branco
  1.48         a barra RACHA (ver CANCEL_SHATTER_DELAY) — os cacos caem
  1.58         a fala do herói (ver CANCEL_VOICE_DELAY)
  1.80 - 2.20s o risco vermelho cruza a palavra (ver CANCEL_STRIKE_DELAY)
  2.20 - 3.90s "CANCELADO" entra, sobe e some
  3.30         descongela (o rótulo termina com o mundo já andando)

O PREÇO saiu daqui em 2026-09-05 (pedido do usuário): eram 6 moedas
pipocando do herói aos 1.50s. Elas roubavam o fim da cena das outras partes
e o ouro já cai na hora no contador do dock — a informação nunca dependeu
delas. Ver o que foi removido junto: CANCEL_PRICE_*/CANCEL_COIN_* aqui,
CancelScene._draw_price, o campo `coins`/`price` da marca e a deixa de som
"CancelarMoedas".

## CANCEL_SHATTER_DELAY

Quanto os CACOS esperam depois do golpe pra começarem a cair (2026-09-05).
Existe pra separar duas leituras que estavam no mesmo frame: primeiro o olho
registra "ACERTOU" (clarão + estouro), só então "QUEBROU". O clarão ainda
está apagando quando a primeira lasca sai — a sobreposição de ~0.07s é de
propósito, sem ela vira um corte seco entre dois efeitos.

## CANCEL_WINDUP_SECONDS

Preparação (ver _draw_cancel_windup): quanto tempo a barra condenada treme
e pisca antes de quebrar, e o tamanho máximo do tremor em pixels. Todo o
resto do cancelamento (estilhaço, rótulo, preço) conta o tempo A PARTIR do
fim dela — é o instante do impacto.
Subiu de 0.7 pra 1.35 em 2026-09-05 (pedido do usuário: "tá muito rápido"):
o tremor agora dura 1 segundo cheio em vez de 0.4, e a piscada branca tem
espaço pra acelerar de 6/s até 18/s de forma legível.

## CANCEL_SILENCE_BEFORE_IMPACT

Quanto antes do impacto o zumbido é cortado (ver ritual_system._update_freeze). O
silêncio absoluto logo antes do estalo é o truque mais barato que existe
pra dobrar o tamanho de um impacto.
0.06 era curto demais pra ler como silêncio — passava como falha de áudio.
Com 0.20 ele vira um respiro de verdade (2026-09-05).

## CANCEL_STRIKE_DELAY

Rótulo do cancelamento (ver cancel_scene._draw_label): o "Capturando" do
inimigo não some junto com o ritual — ele é riscado na frente do jogador e
só então vira "CANCELADO". Dura mais que os cacos de propósito: o
congelamento acaba antes, e o rótulo continua um pouco depois pro jogador
conseguir ler o que morreu com o jogo já andando.
Quanto a PALAVRA fica de pé, intacta, depois do golpe, antes de alguém
riscar ela (2026-09-05). Sem esta espera o risco começava no mesmo frame do
estalo e disputava o olho com o clarão e com os cacos; agora ele entra
quando os cacos já estão visivelmente caindo, e vira o SEGUNDO ato da cena
em vez de mais uma coisa no primeiro.

## Taunts

Cancelar um BLEFE (feint) não desenha cacos: no lugar deles saem "K"s
dançando. A ideia é que o material conte a verdade antes do texto — ritual
de verdade quebra em caco, blefe vira risada. Ver _draw_bluff_laugh.
Este é o primeiro caso de PROVOCAÇÃO do jogo; a intenção é que vire uma
família (provocar ao cancelar, provocar ao emplacar um feint, etc).
Bancos de frase (BLUFF_CANCEL_TAUNTS/BLUFF_SURVIVED_TAUNTS) foram pro
próprio arquivo em 2026-08-21 (ver taunts.gd) — mesmos nomes de sempre,
só re-exportados.

## HERO_TAUNT_DURATION

Provocação espelhada (feint sobrevive, ver BLUFF_SURVIVED_TAUNTS): em vez
de um balão de alerta no meio do tabuleiro, a frase sai letra por letra
dançando em cima da cabeça do próprio herói que não caiu — como se ele
estivesse falando. Sem som aqui de propósito: isso dispara toda vez que um
feint termina sozinho, o que é bem mais comum que um cancelamento de
verdade, e o mesmo áudio toda hora enjoa rápido.

## HERO_TAUNT_DELAY

Atraso padrão ANTES da fala provocativa nascer (pedido 2026-08-21): ela
costumava aparecer junto com "TORRE CONSTRUÍDA!"/"TORRE NÍVEL 2!" etc e as
duas caixas se encavalavam bem na hora que mais precisavam ser lidas. Meio
segundo de espera é padrão pra TODA fala, mesmo quando nada mais aparece
junto — mais simples que só atrasar quando detecta colisão.

## HERO_MOVEMENT_TUNING

MOVIMENTO DO HERÓI — os números saíram daqui pro Inspector em 2026-09-05
(ver res://tuning/hero_movement_tuning.tres). O motivo está escrito lá em
cima do arquivo: no primeiro teste com outra pessoa, o novato gastou o turno
inteiro olhando o herói ANDAR e nunca chegava. O passo ficou ~3x mais rápido
(0.34 -> 0.113) e o INTERROMPER virou time stop no clique (ver
scripts/rituals/interrupt_dash.gd).
`var`, não `const`, só porque o valor vem de um Resource — todo mundo lá fora
continua lendo `game.HERO_STEP_TIME` igual sempre leu.

## HERO_WALK_ANIM_SPEED

Multiplicador SÓ da animação de caminhada do herói (pernas/ciclo do sprite),
aplicado sobre SPRITE_FPS em match_renderer._draw_character_frame. Não mexe
em HERO_STEP_TIME (quanto tempo ele leva pra cruzar uma célula, isso é
ritmo de jogo) nem na animação das tropas — 1.0 = igual a antes.
2026-09-01, pedido do usuário: "aumenta a velocidade de animação do
movimento dele".

## TOWER_UPGRADE_COST_BY_SLOT

2026-08-24: era 40/30/55 (torre nova / nv2 / nv3) — a curva DESCIA no nv2,
logo depois do conserto que fez o nível valer stats e leva de reforço.
2026-08-26: virou escada por SLOT (ver TOWER_COST_BY_SLOT), já que construir
também passou a custar diferente por tipo. A especial ganhou escada
própria (ver abaixo) — ela não ganha mais tropa por leva ao evoluir, só stats.
2026-08-30: usuário pediu escada de verdade na especial também — 45/50/55
(construir / nv2 / nv3).

## PROJECT_TICKS

Balanceamento 2026-08-21: passou por 3 (~30s com BEAT_LENGTH=10, lento
demais) e por 1 (rápido demais — INTERROMPER precisa que o herói ANDE até
ficar do lado do alvo antes de resolver, e com 1 turno só a torre
terminava antes do herói rival conseguir chegar, ver _resolve_interrupt_
order/ritual_system._try_resolve_interrupt). Voltou pra 2 (mecânica antiga: dá tempo
de reação/corrida de verdade), compensado por BEAT_LENGTH menor (7, não
mais os 5 originais) — ver ritual_system._advance_projects/_draw_project pra barra em
tempo real.
Deixou de ser `const` em 2026-09-06: o valor mora em
EconomyTuning.project_ticks (o .tres) e é escrito aqui por
EconomySystem.apply_to_beat, igual aos custos de ação. O comentário grande
acima é o histórico até 2026-08-21; a decisão atual (1 tick) e o porquê
estrutural dela estão no tuning.

## CAPTURE_COST

2026-08-21 (tarde): o recuo parcial (INTERRUPT_SETBACK_FRACTION, 20% da
barra) foi removido. Com PROJECT_TICKS = 2 ele tirava 0.4 de tick, ou seja:
o herói chegava, a tela dizia "interrompeu" e o ritual inimigo terminava
assim mesmo — parecia que o cancelamento só valia quando a barra enchia.
INTERROMPER voltou a ser resposta instantânea (magia instantânea): ao
chegar, apaga o ritual inimigo na hora (ver ritual_system._try_resolve_interrupt).

## CENTRAL_TOWER_ATTACK_BY_LEVEL

CONTROLE DA TORRE NEUTRA DO MEIO (2026-08-29, pedido do usuário: a disputa
do Altar central tinha que dar uma vantagem REAL de lane — mas SEM decidir o
jogo sozinha, é reforço, não juiz: nada de dano de núcleo). Quem segura
NEUTRAL_TOWER_CELL ganha, na lane inteira, um bônus que ESCALA com o nível
que o Altar atingiu evoluindo sozinho (ver NEUTRAL_TOWER_EVOLVE_BEATS):
  nível 1 -> x1.15 marcha
  nível 2 -> x1.20 marcha
  nível 3 -> x1.25 marcha
  (bônus de ataque zerado 2026-08-29 — ver a const abaixo)
Ver TroopCombat._central_tower_bonus_team / _central_tower_attack_bonus /
_central_tower_speed_mult.
2026-08-29: bônus de ATAQUE zerado em todos os níveis (a Forja virou "game
changer", não polegar na balança — com ataque base 1, um +1 já dobrava o dano
da lane inteira). Só a marcha (CENTRAL_TOWER_SPEED_BY_LEVEL) e a martelada da
forja ficam. Tabela mantida pra reativar fácil se o teste pedir.

## CENTRAL_TOWER_SPEED_BY_LEVEL

O nível 4 (virada 100, ver NEUTRAL_TOWER_EVOLVE_BEATS) é o único degrau
GRANDE da escada: 1.15 -> 1.20 -> 1.25 são passos de 5 pontos, e ele dá 15 de
uma vez. É de propósito — ele existe pra ser o prêmio de uma partida que
chegou perto do teto de tempo (ver scripts/match/match_time_limit.gd), então
precisa mudar a briga, não fazer cócegas. O ATAQUE continua zerado mesmo no
4: o Altar é reforço de lane, não juiz da partida (ver o comentário acima).

## NEUTRAL_TOWER_EVOLVE_BEATS

O Altar sobe de nível em TURNOS FIXOS. Índice 0 = turno em que passa de
nível 1 pra 2; índice 1 = de 2 pra 3; índice 2 = de 3 pra 4. Teto 4.
2026-09-01, 2ª passada (pedido do usuário: buffar a Forja de novo — ela
upava rápido demais no começo e ficava anos travada no 3 até a virada 100).
Agenda comprimida pra 15 / 25 / 35: conferido contra o apagão (BLACKOUT_*,
fixo em 20/32/44... com aviso nas 3 viradas antes) e fica sempre a pelo
menos EVENT_MIN_SPACING (3) viradas de distância das janelas de aviso do
apagão (15↔18 e 35↔32 = 3); relíquia/atributo se ajusta sozinha em torno
desta lista (ver MapEventSystem._shift_clear_of_reserved), então não há
conflito de dois eventos de palco na mesma virada.

## APAGAO_SILENCE_BEATS

APAGÃO TOTAL: turnos que as torres ficam sem atirar (só o tiro; reforço
segue).
2026-09-04, 1 -> 2 (pedido do usuário: "não tá valendo 1 turno de apagão,
2 turnos seria o justo, aí sim seria acirrada a disputa"). Desde que o
GERADOR entrou (blackout_shield.gd) o apagão deixou de ser só uma pausa
simétrica e virou um PRÊMIO disputado: o preço de ir buscá-lo é uma virada
inteira do herói longe da frente, e um único turno de silêncio não pagava
essa virada. Com dois, quem religa o gerador atravessa dois turnos atirando
contra um lado mudo — vale o desvio, e por isso vira briga.

## APAGAO_SILENCE_BEATS_COMEBACK

DEPOIS DA FAIXA DE VIRADA: o mesmo número, dois turnos. Este degrau existia
desde 2026-09-01 (base 1, faixa 2) pro apagão doer no fim de jogo; cheguei a
subi-lo pra 3 junto com a base, e o usuário cortou no mesmo dia — "dois
turnos". A const fica de pé porque o degrau pode voltar, mas hoje o apagão
dura o mesmo do começo ao fim da partida.

## HeroAvatarArt

Avatar de herói (SWORDSMAN_ART_TYPES/HERO_AVATAR_ART) — ver
hero_avatar_art.gd, mesmos nomes de sempre, só re-exportados. Estes três
moravam soltos LÁ EMBAIXO, no meio das funções de desenho; subiram pra cá
em 2026-08-21 junto com a extração do MatchRenderer (const entre funções
foi justamente o que quebrou aquela extração — ver REFACTOR_NOTES.md).

## CORE_POS_BLUE

Posição em mundo dos dois núcleos — o CENTRO da coluna de borda de cada
lado. Únicas duas consts: match_lighting_system precisa delas pra plantar a
luz de núcleo (ver lighting_system.sync_core_lights) no MESMO lugar que o
desenho (ver CoreGate.gate_world), sem duplicar o número mágico.

2026-09-06: eram (-24, 112) e (376, 112) — FORA do tabuleiro, e por isso
atrás dos docks laterais (o dock esquerdo cobre o mundo -64..-8, o direito
360..416). Entraram pra dentro, pro centro da coluna 0 e da coluna COLS-1:

  x = ORIGIN.x + (col + 0.5) * CELL  →  16 + 16 = 32  e  16 + 336 = 352

O y NÃO mudou, e não é coincidência: 112 já era o centro exato da faixa das
tropas (fileiras 2..5 do campo único ocupam y 48..176). O núcleo sempre
esteve na altura certa; só o x estava escondido.

## CORE_PULSE_DURATION

Os núcleos VOLTARAM a ter arte no mundo em 2026-09-06 — ver
scripts/rendering/core_gate.gd (o PORTÃO) e core_gate_tuning.gd, que conta a
história inteira. Resumo do vaivém, pra ninguém desfazer sem saber:

  2026-09-01 — SAÍRAM. Estavam em x = -24 / 376, atrás dos docks, invisíveis
  a partida inteira; o desenho procedural (match_renderer._draw_core) só
  escapava quando a faixa de virada afastava a câmera, e aí era um símbolo
  que ninguém tinha como reconhecer. Argumento certo, e continua certo: um
  elemento invisível 100% do tempo só confunde quando escapa.

  2026-09-06 — VOLTARAM, mas em outro lugar e com outra forma. Um jogador
  novo jogou uma partida inteira sem descobrir que o objetivo era fazer a
  tropa chegar do outro lado — a linha de chegada era imaginária e ficava
  atrás de um dock. Agora o núcleo é uma MURALHA na coluna de borda, dentro
  do tabuleiro, da altura da faixa das tropas e com a própria vida escrita
  nela. O que consertou o problema de 09-01 não foi tirar o desenho: foi
  ele estar num lugar onde não dava pra ver nem entender.

As cenas NucleoP1/NucleoP2 continuam sendo outra coisa — a torre de spawn da
faixa de virada, ver ComebackLaneSystem.PORTAL_SCENES.
Pulso da vida (2026-08-26, pedido do usuário): quanto tempo o "susto"
visual de um golpe no núcleo dura. Reiniciado a cada acerto — se vier
outro antes de zerar, o pulso só troca de tamanho (ver CORE_PULSE_HEAT_*),
nunca soma tempo.

## CORE_PULSE_HEAT_MAX

"Calor" acumulado por acerto consecutivo — não é dano, é CONTAGEM de
golpes recentes. Cada acerto soma 1, decai sozinho com o tempo
(CORE_PULSE_HEAT_DECAY por segundo). Uma wave inteira de 6 corpos
cruzando a borda quase junta empilha calor rápido; um só golpe isolado
nunca passa de 1 antes de decair.

## TURN_BAR_WIDTH

Largura útil da barra de virada sempre visível no topo (ver
TurnBarBg/TurnBarFill na cena) — mesma barra do leilão (TimerBarFill),
só que exposta o tempo todo pra marcar início/fim de batida. Pedido do
usuário 2026-08-26: "isso ficou mto bom, eu quero colocar essa barra no
próprio jogo".

## HERO_TROOP_ROSTER

Cada herói tem seu próprio exército de 4 tipos — mesmo papel (frente,
frente especial, alcance, especial), comportamento diferente. Montado em
_build_hero_troop_roster() a partir da escolha de MatchConfig
(player_hero pro time "blue", ai_hero sorteado pro "red" — ver
HeroSelect.tscn); os valores abaixo só entram se o autoload não tiver
nada configurado (ex.: testes que instanciam a cena direto).

## TROOP_VISUAL_SCALE

64px de origem -> 40px no tabuleiro (ver TROOP_DRAW_SIZE / SPRITE_FRAME_SIZE).
0.5 -> 0.625 (2026-08-26, pedido do usuario): com as lanes largas sobrou
espaco vertical, entao a tropa pode crescer ~25%. 0.625 e 5/8, ou seja
64 * 0.625 = 40px EXATOS -- escolhido no lugar de 0.65 (41.6px, quebrado)
justamente pra nao perder definicao no sprite.

## RANGED_PROJECTILE_TRAVEL_TIME

0.18 -> 0.24 -> 0.48 -> 0.4 (2026-08-22, pedidos do usuário): controlador
GLOBAL de velocidade — todo projétil "tempo fixo" do jogo usa esta mesma
constante (lança do goblin, tiro genérico de torre, caveira/bolinha do
vampiro, míssil/livro do Lich, Beholder...), então mexer aqui muda TODOS
eles de uma vez. 0.48 (metade da velocidade de 0.24, "tá rápido demais,
não dá pra ver nada") ficou lento demais; +20% de velocidade em cima
disso é tempo / 1.2 = 0.4. SHIELD_PROJECTILE_SPEED (escudo do Bastião) é
a única exceção — usa velocidade real em px/s, não tempo fixo, e não foi
tocado.

## SHIELD_PROJECTILE_SPEED

Escudo do Bastião (melee_base) e seu ricochete (ver
_fire_shield_projectile): diferente das
outras torres, que usam RANGED_PROJECTILE_TRAVEL_TIME (tempo FIXO — um
alvo longe "acelera" pra chegar no mesmo tempo que um perto, pedido
2026-08-21 pra corrigir), o escudo viaja a uma VELOCIDADE fixa, então o
tempo de voo varia com a distância de verdade. Os limites evitam um lance
instantâneo demais (alvo colado) ou arrastado demais (alvo no limite do
alcance). 260 -> 156 px/s e limites *1.67 (2026-08-22, pedido do usuário:
"quero que TODOS os projéteis fiquem mais lentos, não só um" — mesma
proporção de desaceleração aplicada em RANGED_PROJECTILE_TRAVEL_TIME
acima, já que este aqui não usa aquela constante).

## TroopBehaviors

Registro tipo de tropa -> script de comportamento (ver
scripts/troops/troop_behavior.gd/scripts/data/troop_behaviors.gd) —
Profundidade A do refactor de lógica (REFACTOR_NOTES.md): tropa especial
ganha um script próprio em vez de um "if" genérico espalhado pelas
funções de combate. Tropa sem entrada aqui não muda em nada.

## blue_hero_ultimate_used

ULTIMATE DE HERÓI (era "RECUAR" — escudo+recuo — até 2026-08-31: o usuário
considerou o efeito e a apresentação "lixo" e pediu algo visualmente
marcante: um golpe único por partida, diferente por herói, onde o herói
vai até a lane mais ameaçada e arrasa os inimigos ali. Ver
scripts/heroes/hero_ultimate_system.gd (motor: carga do botão, escolha de
lane, entrada dramática, relógio dos golpes) e scripts/heroes/ultimates/
*.gd (a receita de cada herói, ver scripts/data/hero_ultimates.gd pro
registro). Continua PURAMENTE DEFENSIVO no efeito — limpa a ameaça que ia
estourar o núcleo — só a apresentação virou o clímax visual da partida.
Um por time — a IA nunca usa (só dispara por clique de UI de verdade, ver
HeroUltimateSystem._try_ultimate), então `red_hero_ultimate_used` só
importa quando "red" é um CLIENTE ONLINE de verdade (feature 2026-09-03).

## blue_core_hit_amount

Quanto o ÚLTIMO golpe tirou, por lado. Só serve pra escrever o "-N" que sobe
do portão (ver CoreGate._draw_impact) — a mecânica já debitou o valor antes
de chegar aqui. Não entra no retrato de propósito: no cliente ele é deduzido
da queda do próprio blue_core/red_core (ver NetMatch, onde o pulso do
cliente também nasce), então os dois lados escrevem o mesmo número sem
campo novo trafegando.

## HERO_HOME_BLUE

"Cantinho" dos heróis: a fileira 7 (o rodapé, sem uso no tabuleiro de lanes
largas — não é zona de construção nem rota). Todo herói ocioso — sem ordem,
sem ritual pra segurar — anda de volta pra cá (ver
ritual_system._send_idle_hero_home). Azul mora perto da ponta esquerda,
vermelho perto da direita — uma coluna pra dentro (recuado da borda pra
caber o nome do herói acima da cabeça, pedido do usuário 2026-09-03).

## _grid_ref

Grade de referência (node "GridReferencia" da cena). Só liga no TOQUE, e aí
fica visível a partida inteira enquanto dá pra agir (não há hover pra
revelar a grade). No DESKTOP fica sempre desligada — lá a única grade que
aparece é a célula sob o mouse + as 4 vizinhas, desenhadas pelo renderer
(ver MatchRenderer._draw_grid_hover). Ligada por _update_grid_reference,
chamado todo frame por _redraw_world.

## blue_pending_interrupt

Balanceamento 2026-08-21: Interromper chegando andando (não mais no clique,
ver _plan_at) pode encostar no alvo ANTES do inimigo sequer ter começado a
canalizar ali (o inimigo também precisa andar até o próprio ritual). Um
slot separado (não usa blue_project/paused, pra não brigar com o ritual
que o próprio herói talvez esteja segurando) guarda a intenção — ver
ritual_system._execute_arrived_order/ritual_system._advance_projects — e tenta de novo toda batida até
o ritual inimigo aparecer ali, ou até o jogo desistir (ouro insuficiente).

## tower_certeiro_lock

cell -> Dictionary da tropa TRAVADA pela variante CERTEIRO (ver
TowerCombat._tower_fire_once, target_mode "threat"). Pedido do usuário
2026-08-31: "qnd ele pegar um alvo, ele vai ficar só nele! até um dos dois
morrerem" — sem isto ela recalculava a maior ameaça A CADA disparo, então
um exército com dois "especial" empatados em pontuação podia trocar de
alvo entre um tiro e outro sem nenhum morrer. Identidade por is_same (a
MESMA convenção de troop.attack_locked_enemy em troop_combat.gd — nunca
`==`, que compara conteúdo e bateria em dois grupos de stats iguais).

## red_opening_stage

Trava os 3 primeiros lances da IA numa sequência fixa (ver
ritual_system._choose_enemy_order): 0 = ainda não capturou a torre neutra
central, 1 = capturou e falta a melee base, 2 = tem a melee base e falta a
elite na zona de baixo, 3+ = abertura terminada, prioridade normal
(interromper/capturar/construir/evoluir/profanar). Reescrito 2026-08-26 a
pedido do usuário: o FEINT de abertura ("ela só fica fazendo feint")
virou uma captura de verdade, seguida de duas torres garantidas.

## red_last_tower_action

Última ação de torre que a IA ESCOLHEU: "build", "upgrade" ou "" (nenhuma
ainda). É só isso que faz ela INTERCALAR construir e evoluir (pedido do
usuário 2026-08-28: "ele só tá construindo lvl 1, manda upar algumas tb,
intercalando") — ver ritual_system._choose_enemy_order. Sem o latch, a
cadeia de prioridade era estática e o ramo de cima comia o ouro sempre.

## beat_pulse_left

REMOVIDO em 2026-09-06 — ver a nota de BEAT_PULSE_DURATION acima. Vinha
de "beat_banner_left" (2026-08-21) e passou a vida inteira contando tempo
pra efeitos que foram saindo um a um; no fim sobrou sem leitor nenhum,
ainda ocupando lugar no retrato de rede.

## freeze_until_ms

Congelamento dramático (ver ritual_system._begin_dramatic_freeze/ritual_system._update_freeze). Contado
em tempo REAL (Time.get_ticks_msec), não em delta: o congelamento usa
Engine.time_scale = 0, então delta vira 0 e um contador normal nunca
terminaria de contar. freeze_focus guarda a célula do cancelamento, pro
desenho saber onde está o "momento".

## speed_multiplier

Botão de velocidade no topo da HUD (ver _make_ui/_toggle_game_speed) —
1.0 = normal, GAME_SPEED_FAST = 3x. Guardado à parte de Engine.time_scale
porque o congelamento dramático (ver ritual_system._thaw) também mexe
nesse valor do motor; _thaw precisa saber pra QUAL velocidade voltar
depois de descongelar, não sempre 1.0 (senão o 3x "descolava" assim que
o jogador usasse INTERROMPER).

## interrupt_dash

INVESTIDA DO INTERROMPER em andamento (2026-09-05, ver
scripts/rituals/interrupt_dash.gd) — vazio = ninguém investindo. Guarda de
ONDE pra ONDE o herói está atravessando com o mundo congelado, mais a ordem
que vai ser resolvida no pouso:
  {team, from: Vector2i, to: Vector2i, target: Vector2i, order: Dictionary,
   travel: float, hold: float}
Mora AQUI e não dentro do InterruptDash porque três lugares diferentes
precisam dele todo frame: o desenho (HeroMotion/MatchRenderer), a lógica
(RitualSystem) e o retrato de rede (net_match). O TEMPO não está aqui de
propósito — o progresso sai do relógio do próprio congelamento
(freeze_started_ms/freeze_until_ms), que o cliente online já recebe ancorado
no relógio dele (ver NetMatch._apply_freeze_window).

## freeze_kind

Que CENA está congelada agora: "cancel" (INTERROMPER, o caso original) ou
"event" (a RELÍQUIA acendendo, ver map_event_system.gd). A pausa em si é a
mesma nos dois; o que muda é a trilha de som e o desenho por cima dela.
Sem isso, o marcador da relíquia herdaria o zumbido/estalo/moedas do
cancelamento e o jogador ouviria um ritual morrendo sem nenhum ritual ali.

## REVEAL_SECONDS

─── FASE DE REVELAÇÃO (2026-08-29, pedido do usuário) ──────────────────────
Depois da virada ~70 o usuário relatou "começo a perder o herói de vista,
não sei direito o que está acontecendo". A causa não é só velocidade: é
quantidade de coisa disputando o olho ao mesmo tempo (torres nos dois
lados, tropa em duas lanes, fogo/partícula/projétil). A resposta é uma
pausa no COMEÇO de cada virada em que o mundo inteiro para e ESCURECE, e só
as duas INTENÇÕES ficam acesas: linha tracejada até o alvo, anel no
destino, alvo piscando e o nome da ação ao lado do herói.

Isto NÃO é o banner com OK removido em 2026-08-18 (a "despoluição do
ritmo"): aquilo era popup pedindo clique pra contar algo que o jogador já
sabia. Aqui ninguém aperta nada — a pausa acaba sozinha e o que ela mostra
é justamente a informação NOVA da virada, a única que o jogador não tinha
como já saber.

Reusa o congelamento dramático de sempre (ritual_system._begin_dramatic_
freeze, kind="reveal"): Engine.time_scale = 0 para TUDO de uma vez — tween
de projétil e animação de sprite incluídos, que não passam pelo _process
daqui e continuariam deslizando sozinhos por cima de uma tela que deveria
estar imóvel.
SEMPRE 3s, em qualquer virada (2026-09-01, pedido do usuário). Entre
2026-08-29 e hoje a pausa CRESCIA no fim da partida (REVEAL_SECONDS_TURN_40
= 4s, REVEAL_SECONDS_TURN_60 = 5s, removidas): a ideia era dar tempo de ler
uma tela cheia de torre evoluída e evento, mas na prática o fim de jogo é
justamente onde a partida não pode ficar mais lenta. Se um dia a leitura
voltar a apertar, o remédio é cortar informação na tela, não esticar a pausa.

## REVEAL_SECONDS_QUIET

Nenhum dos dois heróis recebeu ordem NOVA nesta virada: não há texto novo
pra ler, só barras que continuam andando. A pausa encolhe pro tempo de
conferir e segue o jogo — sem isso a partida ganharia 3s parados por virada
mesmo quando não houvesse nada acontecendo, exatamente o "travado" que o
usuário odeia.

## reveal_pending_pause

Quando a virada começa com uma PAUSA já em andamento — congelamento de
EVENTO (aviso de Apagão/Relíquia/Célula de Força, kind="event", ver
map_event_system.gd / tower_system._tick_arcane_events) OU o modal de
confirmação dupla (game.dual_confirm_kind, ver MatchUI._begin_dual_confirm
— a EXPLICAÇÃO da 1ª relíquia/célula de atributo, que pausa via
Engine.time_scale sem passar por freeze_until_ms) — a revelação de ordens
(ver reveal_phase._begin_order_reveal) não pode começar em cima dela — duas
pausas competindo. Antes disso ficava perdida pra sempre: a virada
resolvia na mesma hora do aviso, cortando os REVEAL_SECONDS que avisam o
que o herói vai fazer (reportado pelo usuário 2026-08-31). Pior ainda com o
modal: como ele não usa freeze_until_ms, a revelação conseguia COMEÇAR por
cima dele e a própria _begin_dramatic_freeze (chamada por ela) tomava de
volta o Engine.time_scale que o modal tinha zerado — o jogo continuava
andando com o aviso "Imune por"/OK ainda aberto na tela (bug reportado
2026-08-31: "o jogo não está pausando"). Fica marcado aqui e o _process
tenta de novo assim que a pausa em curso termina (ver o bloco
`beat_resolve_pending and freeze_until_ms == 0 and dual_confirm_kind.is_empty()`).

## world_taunts

Provocação com posição FIXA no mundo, não presa a um herói (hoje só a
caverna do orc usa, ver _orc_cave_fire) — cada entrada já nasce com "pos"
própria, então o desenho (world_alert_overlay.gd::_draw_world_taunts, NÃO
aqui — precisa ficar acima do z_index das torres) não recalcula de onde
ela sai a cada frame.

## freeze_seq

Quantos congelamentos dramáticos já começaram nesta partida (ver
ritual_system._begin_dramatic_freeze). Serve de IDENTIDADE do congelamento
atual pro cliente online: sem isso ele não tinha como distinguir "o mesmo
congelamento, um retrato depois" de "um congelamento novo", e re-ancorava a
janela a cada retrato — ver net_match._apply_freeze_window.

## NET_FREEZE_GRACE_MS

CARÊNCIA DE REDE ANTES DE CONGELAR (achado 2026-09-03, com log de partida
real). A Fusion roda o `service()` dela dentro de um `_process` normal (ver
scripts/net/net_pause_guard.gd) — e `_process` recebe o delta JÁ ESCALADO
por Engine.time_scale. Com time_scale em 0, o delta é 0 e a Fusion **para
de escoar a fila**: o monitor "Fusion/Sent (Bps)" do host cai pra ZERO
durante toda pausa dramática, e o console do cliente não recebe UM retrato
sequer. Provado no log: 7 segundos de modal de LEILÃO = 7 segundos de
`Sent (Bps)=0` e zero `_fusion_snapshot` do lado de lá; o mesmo acontece na
revelação de TODA virada (3s).

Era a causa raiz de uma família inteira de bugs: janela de revelação que só
"pisca no fim", aviso de evento que nunca aparece pro cliente, zoom de
evento errado, e boa parte do engasgo por turno (a fila estoura de uma vez
quando o tempo volta).

A correção completa é não usar Engine.time_scale pra congelar (usar
get_tree().paused, que NÃO mexe no delta e deixa a Fusion viva — ela já
está em PROCESS_MODE_ALWAYS). Isso é refatoração grande e arriscada, e mexe
no solo também. Esta aqui é a parte barata e segura: antes de zerar o
tempo, o host MANDA UM RETRATO NA HORA e segura o congelamento por alguns
milissegundos, o bastante pra a Fusion escoar esse pacote. O cliente recebe
o anúncio COMPLETO da pausa (revelação, congelamento, aviso de evento) e
toca a pausa inteira no relógio dele — que é justamente como
NetMatch._apply_reveal_window/_apply_freeze_window já foram construídos.

O que isto NÃO resolve: ida-e-volta durante a pausa. O host também não
RECEBE nada enquanto está congelado, então o OK do cliente num aviso de
confirmação dupla só chega quando o tempo volta.
120ms = ~4 ciclos de envio da Fusion (RoomSendRate 30/s, ver o log de
conexão dela). Precisa ser folgado: o pacote é enfileirado dentro do
_process da PARTIDA e só sai no tick seguinte do nó da Fusion, que pode ser
no frame seguinte dependendo da ordem dos nós na árvore.

## cancel_marks

Tudo que fica na tela depois de um ritual ser cancelado (ver
ritual_system._mark_cancelled_ritual/_draw_cancel_marks): os cacos da barra e o rótulo
sendo riscado. Igual ao congelamento, a idade é contada em tempo REAL — os
cacos precisam cair DURANTE a pausa (são o único movimento na tela parada),
e com Engine.time_scale = 0 o delta do _process não serve pra nada.

## surrender_team

Partida ONLINE que acabou porque alguém DESISTIU (VOLTAR no menu de pausa,
ver scripts/net/net_surrender.gd): "blue"/"red" = quem jogou a toalha, ""
= a partida acabou de um jeito normal. Escrito só no host e mandado no
retrato (ver NetMatch.build_snapshot) porque quem lê é a tela de fim dos
DOIS lados — sem ele, o subtítulo diria "Núcleo destruído" pra uma
desistência.

## online_paused_by_peer

HOST online: true enquanto o CLIENTE está com o menu de opções aberto (ver
NetManager.send_pause_state / net_match._on_peer_pause_changed). Gate pro
HOST parar de simular sozinho enquanto o outro lado não pode ver nada —
sem isto o host seguia avançando turnos e tropas com o cliente parado no
menu, e ele voltava pra um tabuleiro bem diferente do que deixou
(desincronia relatada pelo usuário 2026-09-02: "aperto ESC no cliente e
o host não pausa"). Sempre false fora de partida online/host.

## online_local_menu_open

HOST online: true enquanto o PRÓPRIO host está com o menu de opções aberto.
Achado 2026-09-03 (investigação de "cliente pausado nunca destravou"): o
caminho de sempre pra pausa (options_screen.gd::get_tree().paused = true)
para a árvore INTEIRA — inclusive o _process() desta cena, que é quem chama
net_match.host_stream() lá embaixo. Ou seja, quando é o HOST que abre o
PRÓPRIO menu, ele fica mudo por completo (nem manda mais retrato nenhum)
até fechar — pior que o caso já corrigido de online_paused_by_peer (ali o
host continua rodando _process, só pula a simulação). set_online_local_menu_open()
(chamado por options_screen.gd só quando NetManager.is_host) usa esta
variável em vez de get_tree().paused, pra cair no MESMO gate de
online_paused_by_peer abaixo — simulação para, mas _process (e o
host_stream dentro dele) continua rodando. Sempre false fora de
partida online/host.

## order_planning

Bloco de INPUT DO JOGADOR / PLANEJAMENTO DE ORDEM (ver
scripts/rituals/order_planning.gd, refactor de lógica 2026-08-31) — nasce
em _ready(); MatchUI/tower_context_menu/match_renderer/testes/engine
chamam via os repasses de 1 linha _select_action/_cancel_targeting/
_plan_at/_is_valid_target_for_selected_action/_unhandled_input.

## comeback_lane_system

"Faixa de virada" (ver scripts/match/comeback_lane_system.gd, 2026-09-01) —
se a partida empatar por tempo demais, o mapa GANHA 2 fileiras novas de um
lado sorteado (fora do tabuleiro: negativas no norte, >= ROWS no sul) e a
câmera afasta pra mostrar. É mecânica do CAMPO ÚNICO (cena2) — em mapa
clássico ela não liga. Nasce em _ready(); quem decide QUANDO/SE abrir é
tick(), chamado todo _process.

## pause_clock

Desconta do relógio de parede o tempo parado num menu (ver
scripts/match/match_pause_clock.gd, 2026-09-05): sem isto, 7 min no menu de
opções envelheciam a partida 7 min de uma vez ao fechar — estourava o teto
acima e abria a faixa de virada sozinha. Alimentado por _process (gate de
menu) e pelo options_screen (parêntese do solo/cliente).

## skip_next_decision_window

PULA A PRÓXIMA JANELA DE DECISÃO. Ligado por TurnZeroSystem._finish()
(2026-09-06): a fase de PREPARAÇÃO do Turno Zero — onde o jogador posiciona
a torre inicial com o tabuleiro parado — já É a janela de decisão da virada
1. Sem isto o jogo abria uma segunda janela em cima dela, e o jogador que
acabara de decidir tinha que esperar mais 7 segundos parado antes de o herói
sair do lugar ("ao invés do herói ir logo lá colocar a torre, ele espera o
próximo turno ainda"). Consumido uma vez, em RevealPhase._begin_order_reveal.

## buffered_action

AÇÃO GUARDADA — o clique que o jogador deu no dock DURANTE o combate, quando
o dock ainda não estava valendo. {"kind": "action"|"tower"|"ultimate",
"value": <ação ou arquétipo>}; vazio = nada guardado. Aplicado sozinho no
quadro em que a janela de decisão libera o dock (ver
TurnPhase._on_planning_opened) e descartado ali mesmo — vale por UMA janela.
Só intenção sem alvo: ordem selada nunca passa por aqui.

## ai_brain

Cérebro da IA DIFÍCIL (ver scripts/rituals/ai_brain.gd, 2026-08-30). Só é
consultado quando MatchConfig.ai_is_hard() — na dificuldade FÁCIL quem
decide continua sendo a cadeia de prioridade de
ritual_system._choose_enemy_order, e este objeto fica parado.
Nasce em _ready() e vive a partida inteira de propósito: ele guarda o
temperamento sorteado e o que aprendeu sobre o jeito do jogador (quanto ele
blefa, quanto ele interrompe), e isso precisa atravessar as viradas.

## ai_interrupt_watch

O INTERROMPER dela DENTRO do combate (2026-09-06, ver
scripts/rituals/ai_interrupt_watch.gd). Existe separado do ai_brain porque a
pergunta é outra: o cérebro responde "vale a pena?", este responde "agora?".
Sem ele a IA parou de cancelar quando o compromisso mudou pro fechamento da
janela — o ritual do jogador ainda nem existe naquele instante.

## turn_zero_system

RELÍQUIA — evento aleatório de mapa (2026-08-26, ver map_event_system.gd e
GAME_DESIGN.md 9.1).
TURNO ZERO (2026-09-03, pedido do usuário) — a abertura da partida: splash
herói vs herói, o caça-níquel que sorteia a torre neutra e O EVENTO da run,
e a batida de preparação com timer curto. Ver
scripts/match/turn_zero/turn_zero_system.gd.

## turn_zero_event_id

O EVENTO SORTEADO desta run — a chave que liga UM sistema de evento e
desliga os outros. Valores: "celulas", "wave", "apagao" (ver
res://tuning/turn_zero_pool.tres) ou "all".

"all" é o MODO LEGADO, de antes do turno zero: os três eventos rodando
juntos a partida inteira. É o que o TUTORIAL usa e o que volta se o .tres
for desmarcado — ou seja, a feature inteira é removível sem quebrar a
partida. Começa em "all" de propósito: se o turno zero não rodar por
qualquer motivo, o jogo é o de antes, não um jogo sem evento nenhum.

Quem lê: MapEventSystem.setup() (relíquia e células de atributo) e
TowerSystem._tick_blackout() (apagão).
(Literal em vez de TurnZeroSystem.LEGACY_ALL de propósito: um `var` de
arquivo com valor vindo de outro class_name depende do cache de classes
globais do editor já ter varrido o arquivo novo — a mesma armadilha
documentada em net_pause_guard.gd. A constante existe lá e vale "all".)

## map_event

A relíquia viva agora, ou {} se não há nenhuma no mapa.
{cell, prize (uma entrada de MapEventSystem.PRIZES), born_beat}
Enquanto o herói vencedor caminha até ela pra comemorar (ver
scripts/events/event_grab.gd) ganha também "won_by" (time) e "won_beat" — a
recompensa de verdade só sai no fim da comemoração (_grant_apply).

## attribute_cell_next_beat

Agenda SEPARADA da relíquia comum (2026-08-28, pedido do usuário depois de
testar: "vamos espaçar mais o spawn das células, em janelas"). A célula de
atributo compete pelo MESMO slot (game.map_event/marcador) que ouro/torre/
wave, mas o QUANDO dela é sorteado numa agenda própria, em 3 janelas cada
vez mais tarde — ver MapEventSystem.ATTRIBUTE_WINDOWS/_schedule_next_
attribute_window. attribute_cell_stage começa como o índice da PRÓXIMA
janela a sortear (0/1/2); depois das 3 janelas fixas ele só serve de
contador que segue crescendo — a agenda NÃO acaba mais (2026-08-30), a
célula recicla numa janela lenta (ATTRIBUTE_REPEAT_MIN/MAX) e o atributo
dá a volta pela ordem embaralhada (stage-1 módulo 3).

## attribute_cell_order

Ordem embaralhada dos 3 atributos, uma partida = uma ordem só (sorteada em
MapEventSystem.setup, embaralhando ["forca","defesa","velocidade"]).
Corrige um bug visto 2026-08-28: cada janela sorteava o atributo de forma
totalmente independente das outras, então dava pra repetir (ex.: força,
defesa, força de novo) e nunca soltar velocidade nenhuma. Agora cada
janela consome o PRÓXIMO item desta lista (índice attribute_cell_stage-1,
já que o stage é incrementado ao AGENDAR a janela, antes dela nascer de
verdade — ver _schedule_next_attribute_window/_spawn_attribute_event) —
garante as 3 uma vez cada, só a ORDEM entre elas é sorteada.
Array simples (não Array[String]) de propósito: é escrita de fora, via
game.attribute_cell_order = [...] em map_event_system.gd — atribuição
POR FORA de um Array tipado em cima de um `game` tipado só como Node2D
não faz a conversão automática de array genérico pra tipado (erro visto
2026-08-28: "Invalid assignment... value of type 'Array'"). Sem tipo
específico aqui, a atribuição dinâmica funciona normal.

## hero_buff

Células de atributo carregadas (GAME_DESIGN.md §9.2.1, implementada
2026-08-28, redesenhada no mesmo dia pra permitir até 3 simultâneas).
"blue"/"red" -> {"forca": {"value": int}, "defesa": {"value": int},
"velocidade": {"value": float}} — cada chave presente é UMA célula sendo
carregada; até 3 ao mesmo tempo (uma por atributo), nunca duas do mesmo
(pegar de novo o mesmo atributo apenas RENOVA aquela entrada, não soma —
decisão do usuário 2026-08-28). Todas afetam o EXÉRCITO (tropas), nunca o
herói em si — lidas direto por troop_combat.gd (_hero_buff_value pra
força/defesa, _hero_velocity_scale pra velocidade); nenhum dos dois
precisa saber COMO o buff foi conseguido, só que ele existe.

## variant_debris

Entulho no chao da variante ENTULHO do Bastiao (ver TowerVariantEffects,
2026-09-02): {x, lane, team, radius, until}. NAO e tropa — nao tem vida,
nao e alvo, nao conta pra lotacao da lane; so a marcha inimiga le esta
lista (TroopMovement._movement_is_blocked). Expira sozinho: quem varre e a
propria consulta (debris_blocks), entao nao existe tick pra isto.

## troop_body_layer

Camada Y-ordenada dos corpos vivos e das torres (ver add_child em
troop_spawn._instantiate_troop_body e tower_nodes._sync_tower_node). Antes
cada corpo era ordenado só contra outras tropas, e a torre usava z absoluto
1; por causa do mapa em z=-3, a tropa ficava efetivamente em -1 e a torre
sempre cobria o corpo. Agora ambos entram no mesmo plano relativo (efetivo
-1) e o pé decide a ordem: quem está mais embaixo na tela desenha na frente.
Um invólucro mantém o Y-sort da tropa no chão enquanto a arte recebe offsets
de pulos/voos. A torre também usa o pé como referência.

## blackout_intro_modal

AVISO DO APAGÃO / GERADOR (ver BlackoutIntroModal em MatchHUD.tscn,
2026-09-04). Mesmo padrão dos dois de cima e pelo mesmo motivo (queixa do
usuário: "não está tendo o aviso que o evento apareceu pra ser interagido,
ele simplesmente acontece"): o apagão parava o mundo por 1,5s com um
letreiro flutuante e nada mais — nunca ENSINAVA que a célula tinha virado
clicável. Agora a primeira janela de aviso da partida abre o modal, no
lugar do congelamento, exatamente como a célula de atributo faz (ver
MapEventSystem._announce_prize pro porquê de ser NO LUGAR e não junto).
Da segunda em diante volta a ser só o congelamento — a regra já foi
ensinada, e o tile do GERADOR fica no tabuleiro dizendo o resto.

## dual_confirm_kind

Confirmação DUPLA dos dois avisos-modal acima (2026-08-28, pedido do
usuário): nenhum modal fecha só com o clique de um lado — precisa dos
dois OK OU o cronômetro de DUAL_CONFIRM_SECONDS zerar, o que vier
primeiro (ver MatchUI._begin_dual_confirm/_confirm_dual_ok/
_update_dual_confirm_timer). "" = nenhum modal esperando confirmação
agora; "contest"/"attribute_cell" = qual está. dual_confirm_red_ok é
marcado sozinho assim que o modal abre — hoje o vermelho é sempre
IA/local, sem alguém de verdade pra confirmar; o campo já existe pronto
pra quando o vermelho for um jogador online de verdade.

## towers

2026-08-26: os dois lados agora ABREM VAZIOS. As torres fixas em (2,2)
"blue" e (8,2) "red" saíram — onde plantar a primeira torre virou a primeira
decisão da partida, em vez de vir pronta de fábrica.

A torre NEUTRA do meio ficou de propósito, e é a única exceção: ela é o alvo
de CAPTURAR / PROFANAR / BLEFE DE CAPTURA (ver ritual_system._choose_enemy_order,
que mira _starting_tower_cell(5) na abertura). Sem ela o meio do mapa perde
o prêmio e o blefe perde a isca — o núcleo do jogo iria junto.

O tabuleiro não fica parado esperando a primeira torre: o núcleo de cada
lado spawna 1 tropa por batida mesmo sem torre nenhuma (ver
_spawn_base_reinforcements).

Ela fica ancorada na linha 1 — a linha colada nas rotas, o mesmo lugar onde
uma melee plantada pelo jogador para (ver _tower_anchor_row). Ancorá-la na
linha 0 a desenhava uma célula acima do resto e a fazia pular de lugar ao
evoluir.

## first_blue_tower_cell

Célula da PRIMEIRA torre que cada time constrói na partida (ver
ritual_system._complete_project, ramo "tower") — Vector2i(-1,-1) enquanto
não construiu nenhuma. Só serve pro aviso "EVOLUÍVEL" (ver
MatchRenderer._draw_first_tower_upgrade_hint, pedido do usuário
2026-09-05: "coloca esse mesmo tipo de aviso [da Forja] na primeira torre,
pode ser de qualquer player"): mira sempre a mesma torre até ela evoluir,
não a torre mais nova.

## has_shown_schedule_hint

Aviso extra (uma segunda linha) que aparece só na PRIMEIRA vez que a placa
"AGENDADA: N Turnos" desenha pro time local (ver
MatchRenderer._draw_premeditated_order_marker, mesmo pedido do usuário
2026-09-05: explicar "agendar ação" sem repetir feito o aviso da Forja, que
fica a partida toda — este dá a explicação 1x e não incomoda de novo).

## tower_feeder_row

cell (âncora) -> fileira que o jogador/IA MIROU ao construir, ANTES de
_tower_anchor_row ajustar a âncora. Existe só pra decidir a lane de
reforço (ver tower_system._tower_reinforcement_lane_pool) — pra torre de 1
célula (melee) é sempre igual à âncora, mas pra alcance/especial (2
células de altura) a âncora SEMPRE cai na linha de baixo da zona, então
sem isso essas duas nunca saberiam se o jogador mirou a linha de cima ou a
de baixo (2026-08-24: sem essa distinção, construir alcance/especial em
qualquer uma das duas linhas da zona de baixo sempre ia pro rodapé, sem
dar a mesma escolha que a melee tem). Célula sem entrada aqui (torres de
abertura do mapa, testes antigos) cai no fallback = a própria âncora.

## tower_footprint_owner

cell -> célula-âncora (topo-esquerda) da torre cujo footprint cobre essa
célula. Toda célula de uma torre entra aqui, inclusive a própria âncora
(tower_footprint_owner[anchor] == anchor). Usado pra: (1) bloquear
construção em qualquer célula já coberta por outra torre, e (2) resolver
clique em qualquer célula do footprint pra sempre mirar a torre de verdade.

## capture_flag_flashes

Idade restante (segundos, decai até 0 e some) do "estouro" da bandeirinha
quando uma torre é capturada — cell -> segundos. Substitui o aviso de
texto "TORRE CAPTURADA!" (removido a pedido do usuário 2026-08-28: "quero
que o player saiba só de olhar, não ficar lendo"). Ver
TowerHintChips._draw_forge_marker (lê isto pra animar tamanho/brilho) e
ritual_system._complete_project, caso "capture" (quem seta).

## tower_grow_preview_blue

Prévia da torre CRESCENDO junto com a barra do ritual (0% -> chão, 100% ->
tamanho normal) — pedido do usuário 2026-08-28: o crescimento tem que
acontecer DURANTE o cast (é aí que rola o mind game: o rival vê o tamanho
subindo e decide se interrompe), não de repente quando termina. Ver
RitualSystem._sync_tower_grow_previews. Cobre "tower" (torre real) e
"feint" com "slot" (blefe de construção) — os dois usam a MESMA cena/
crescimento, de propósito, pra não dar pra diferenciar um do outro só
olhando. tower_grow_slot_blue/red guarda o arquétipo atual pra saber
quando precisa recriar o nó (trocou de projeto).

## disabled_tower_span

cell -> DURAÇÃO TOTAL do selo (PROFANAR_BEATS ou SURTO_PROFANE_BEATS),
gravada no instante em que a torre é selada e apagada junto com disabled_
towers. Só serve pro renderer mostrar o contador "n/N" que sobe a cada
turno (ver match_renderer._draw_seal_countdown) — disabled_towers sozinho
só sabe quanto FALTA, não de quanto partiu.

## capture_immune_towers

cell -> batidas restantes de PROTEÇÃO ANTI-CAPTURA (ver
tower_system._is_capturable_tower / _tick_capture_immunity): logo depois de
uma torre neutra/relíquia mudar de dono, ela fica IMUNE a uma nova captura
por CAPTURE_IMMUNITY_BEATS turnos — pedido do usuário 2026-08-31, pra evitar
o cabo de guerra de "captura, o rival recaptura no turno seguinte, eu
recaptulo de novo" em cima da mesma torre.

## arcane_blackout_beats

EVENTOS ARCANOS (2026-08-29). Agenda FIXA e alternada, pedido do usuário:
Surto no turno 20, Apagão no 30, Surto no 40, Apagão no 50, e assim por
diante (ARCANE_EVENT_FIRST_BEAT + múltiplos de ARCANE_EVENT_INTERVAL;
múltiplo par de 2×intervalo = Surto, ímpar = Apagão). Aviso 1 turno antes.
- arcane_blackout_beats: turnos restantes de APAGÃO TOTAL. > 0 = nenhuma
  torre atira (os reforços continuam saindo — só o tiro cala). Ver
  tower_system._update_tower_attacks.
- arcane_surto_pending: as torres que o SURTO vai selar no próximo turno
  (marcador de aviso). Some quando o surto resolve.

## arcane_blackout_total_beats

Duração total (em turnos) do apagão em vigor, travada no instante em que
ele dispara (ver TowerSystem._tick_blackout) — arcane_blackout_beats por si
só só diz "quanto falta", não "quanto era o total", e o aviso no tabuleiro
precisa dos dois pra desenhar a barra regressiva (ver MatchRenderer
._draw_blackout_active_notice). Muda de partida pra partida por causa da
FAIXA DE VIRADA (ver _apagao_silence_beats), então não dá pra usar uma
const direto no desenho.

## BLACKOUT_SCENE

BLACKOUT / APAGÃO TOTAL — "O EVENTO" do mapa (2026-08-30). blackout.tscn
fica na célula blackout_cell — que é a MESMA célula de evento da relíquia e
da célula de atributo (ver o _ready) — e conta pra baixo até
zerar; ao zerar, NENHUMA torre atira pelos turnos de _apagao_silence_beats()
(reforço continua), todas ficam apagadas com um X, e o contador volta pro
topo. blackout_flash (0..1, decai em _process) é o "estouro" branco do
instante em que dispara. Ver TowerSystem._tick_arcane_events e
MatchRenderer._draw_blackout_marker.

Bug corrigido em 2026-08-30 (queixa do usuário: "tô vendo esse número de
contagem regressiva logo no começo do jogo, no turno zero"): o contador
nascia com BLACKOUT_CYCLE_TURNS (3) e já aparecia desenhado na virada 0,
disparando o primeiro apagão na virada 3 — antes de qualquer um dos dois
ter torre pra ser desligada. Agora são TRÊS números diferentes:
  - BLACKOUT_FIRST_BEAT: a contagem do começo da partida, longa o bastante
    pros dois já terem defesa de pé quando o primeiro apagão cair;
  - BLACKOUT_CYCLE_TURNS: o intervalo entre um apagão e o seguinte;
  - BLACKOUT_WARNING_TURNS: só nos últimos N turnos o marcador e o número
    APARECEM no tabuleiro (ver MatchRenderer._draw_blackout_marker) — fora
    dessa janela não há número nenhum na tela, que era a queixa.
Cena do marcador (2026-08-30, feita pelo usuário): scenes/events/apagao.tscn.
O número da contagem NÃO é um Label da cena — é desenhado por código em cima
do Area2D "contagem" que o usuário posicionou lá dentro (ver
MatchRenderer._draw_blackout_marker / BLACKOUT_COUNTER_NODE), pra ele poder
mover o número só arrastando o nó no editor.
A blackout.tscn antiga (Sprite2D "Icon" vazio) ficou sem uso.

## BLACKOUT_FIRST_BEAT

2026-08-30, 2ª passada (usuário: "o black tem que ser mais pra frente, não no
começo do jogo"). Primeiro apagão na virada 20, e daí a cada 12 — ou seja
20, 32, 44, 56... O marcador só aparece na virada final de cada contagem,
então o tabuleiro fica limpo entre um apagão e outro.
(Este é o turno ALVO: se uma relíquia estiver acesa na virada em que o
apagão fala, tudo escorrega uma virada — ver TowerSystem._tick_blackout.)

## BLACKOUT_WARNING_TURNS

2026-09-04 (pedido do usuário): a janela de aviso de 3 turnos era resto de
um design antigo que o jogo não usa mais — "o evento vai aparecer e no
turno seguinte dá o blackout". GERADOR (blackout_shield.gd) nasce, o
jogador decide na hora se manda o herói se defender ou não (igual WAVE
GRÁTIS/célula de atributo) e o apagão cai logo depois, sem contagem longa
pra decorar.

PERMANECE 1 (2026-09-05, bug real relatado pelo usuário: "clico no evento,
mas meu herói fica ali castando por 1 turno enquanto o apagão JÁ rolou" —
e, quando a correção virou 2 turnos: "não quero cortar o cast, quero tirar
o tempo que ele fica PARADO lá no turno seguinte, são 20 segundos"). O
culpado nunca foi o número de turnos de aviso — era A HORA, dentro do
turno seguinte, em que o apagão checava a defesa: TowerSystem
._tick_arcane_events rodava no COMEÇO da virada (antes de o herói sequer
começar a andar pro gerador), então a imunidade nunca podia ter sido
concedida ainda. Dobrar o aviso pra 2 "resolvia" trocando o turno adiado
pelo herói ficar uma virada inteira parada só esperando o relógio — o
desperdício que o usuário apontou. A correção de verdade não mexeu no
número de turnos: moveu O CRITÉRIO da imunidade de "quem chegou" pra "quem
foi MANDADO" (ver MapEventSystem.on_orders_committed, 2026-09-05, mesmo
pedido do usuário generalizado pra célula/relíquia/hino também) — decidido
já no início da virada em que a ordem sai da fila, sem esperar o desenho
da caminhada terminar. Ver TowerSystem._deploy_blackout_if_due, chamada em
arcane_feint_match._start_beat logo após on_orders_committed. Continua
existindo UMA única virada de aviso, exatamente como antes deste bug.

## blackout_deploy_pending

O contador zerou mas o GERADOR ainda pode estar em disputa (herói a
caminho ganhando a virada de folga, ou leilão que só fecha na virada
seguinte — ver blackout_shield.gd). Fica true entre o instante em que o
contador bate 0 e o instante em que dá pra saber, de fato, quem escapa —
ver TowerSystem._deploy_blackout_if_due.

## event_stage_beat

Virada em que ALGUM evento de palco já aconteceu (apagão, aviso do apagão ou
auto-evolução da Forja). A relíquia/célula de atributo não nasce numa virada
já marcada aqui — pedido do usuário 2026-08-30: "esses eventos não podem
coincidir no mesmo turno de evolução automática da torre neutra". Ver
TowerSystem._tick_arcane_events e MapEventSystem.on_beat_start.

## neutral_tower_next_evolve_beat

TORRE NEUTRA DO MEIO — evolui SOZINHA (pedido do usuário 2026-08-29: ninguém
gastava ouro/tempo evoluindo uma torre que o rival pode capturar depois).
Agenda fixa agora (ver NEUTRAL_TOWER_EVOLVE_BEATS) — o próximo turno é
decidido pelo nível atual do Altar, não por esta var. Mantida só como
fallback histórico.

## tower_support_round_robin

cell -> próximo índice (na lista ordenada de aliados no alcance) que a
torre de suporte (melee_base/melee_especial) deve mirar. Sem isso,
"nearest"/"unshielded" sempre recaía no mesmo aliado (o mais perto, ou o
que está brigando e por isso sempre "sem escudo"), ver
_tower_support_fire — pedido de 2026-08-21 foi pra rodar entre os alvos
disponíveis a cada disparo em vez de fixar em um só.

## match_started_ms

Cronômetro da partida (pedido do usuário 2026-08-30: "não sei se tá
demorando muito a partida"). Tempo de PAREDE (Time.get_ticks_msec), não
delta — a ideia é medir quanto uma partida real dura, então o 3x e o
congelamento dramático contam do mesmo jeito. `match_started_ms` é fixado
em _ready; `match_ended_ms` congela o relógio no fim (ver
troop_movement._move_troops). Desenho: scripts/ui/match_clock_dock.gd.

## _apply_debug_start_beat

Segundos decorridos desde o início da partida (congela no fim).
Atalho de TESTE da tela de herói (ver MatchConfig.debug_start_beat): começa
a partida como se N viradas já tivessem passado. Adianta as três coisas que
definem "que altura da partida é esta", pra não sobrar um estado meio-termo
que não existe em jogo nenhum:
  • a virada (game.beat), que é o número na tela e o que as mecânicas por
    turno leem;
  • o relógio de PAREDE (match_started_ms recuado N * BEAT_LENGTH), que é o
    que a faixa de virada usa como gatilho — sem isso o atalho mostraria a
    virada 60 e ainda faria esperar os 8 minutos;
  • o ouro dos dois lados (a renda de turno que teria pingado), senão a
    "virada 60" abre com o bolso da virada 1 e não dá pra fazer nada nela.

O que ele NÃO faz é simular a partida: ninguém construiu torre, ninguém
capturou nada. É um pulo de relógio pra testar mecânica de fim de jogo, não
uma partida em andamento — e por isso os eventos de mapa agendados por
virada (relíquia, evolução do Altar) disparam logo nas primeiras viradas.

## nota-101-displayserver-is-touchscreen-ava

DisplayServer.is_touchscreen_available() sozinho falsdetecta desktop: no
macOS ele volta true por causa do trackpad multitoque (sem tela de toque
nenhuma), o que travava a grade das zonas de construção sempre acesa e
desligava o hover do mouse (_draw_grid_hover). Só confiar nele nas
plataformas onde toque é o único jeito de jogar.

## nota-102-turno-zero-antes-do-mapeventsyst

TURNO ZERO antes do MapEventSystem, e isso é obrigatório: é aqui que O
EVENTO da run é sorteado (turn_zero_event_id), e map_event_system.setup()
logo abaixo já lê esse id pra decidir QUAIS agendas de evento sequer
nascem. Invertendo a ordem, a partida agendaria os três eventos e só
depois descobriria qual deles era pra rodar.

## nota-103-blackout-mora-na-mesma-c-lula-da

BLACKOUT: mora na MESMA CÉLULA da relíquia/célula de atributo (2026-08-30,
pedido do usuário: "ele era pra ocupar ali o lugar do evento"). Estava no
meio do tabuleiro, o que o fazia parecer outra coisa qualquer em vez de um
dos três eventos de mapa — e, dividindo a célula, fica impossível dois
eventos aparecerem juntos, que era a outra queixa (a foto com APAGÃO e
WAVE DUPLA na tela ao mesmo tempo). O nó é instanciado uma vez e nunca
removido; quem liga/desliga é o renderer, por game.blackout_turns_left
(ver _draw_blackout_marker).
(NÃO EXISTE MAIS PROMESSA DO EVENTO NO MAPA. Até 2026-09-05 a cena do
evento sorteado ficava plantada na célula desde a abertura, translúcida,
ficando mais sólida conforme a batida chegava. O usuário cortou: "tá
confuso esse evento que fica translúcido". Quem ensina o QUAL é o Turno
Zero, na tela; no tabuleiro só aparece o evento de verdade, quando nasce.)

## nota-104-o-n-do-apag-o-n-o-nasce-mais-aqu

O NÓ DO APAGÃO NÃO NASCE MAIS AQUI — ver _ensure_blackout_node() logo
abaixo. Ele era instanciado em toda partida, e a cena nasce VISÍVEL: a
única coisa que mexe no `.visible` dele é
MatchRenderer._draw_blackout_marker, então até aquela função rodar pela
primeira vez o marcador ficava aceso no meio do tabuleiro — inclusive na
PREPARAÇÃO, e inclusive em runs onde o apagão nunca ia disparar (achado do
usuário 2026-09-03: "remova esse tile do blackout, não sei por que ele
está lá").

## camera_y

x=192: a REGRA não mudou — a câmera senta no meio dos dois núcleos (ver
CORE_POS_*, e (32+352)/2 = 192). O que mudou foi onde os núcleos moram:
eles entraram pro tabuleiro em 2026-09-06 e o antigo x=176 era a média
dos lugares velhos (-24 e 376), fora da grade.

O ganho é maior que "os núcleos aparecem". O tabuleiro tem 11 células ×
32 × 2 (zoom) = 704px de tela, e o vão entre os docks é 848-112 = 736 —
ou seja, ele cabe com 32px sobrando. Com a câmera em 176 essa folga saía
torta (48px à esquerda e -16 à direita: a coluna 10 era comida pelo dock
direito). Em 192 ela vira 16px de cada lado e as duas colunas de borda
ficam inteiras na tela — que é o mínimo pra um portão desenhado nelas não
nascer cortado.
y=89: o herói desenhado numa torre da fileira 0 e o rótulo "CASTANDO
TORRE" acima dele saem pra fora da célula (topo em y≈-48) — subir o
centro da câmera até aqui mostra esse aviso quase inteiro e ainda cobre
o tabuleiro inteiro até a última fileira (y=224).
Com o rodapé aberto o tabuleiro cresce uma fileira pra baixo (pé em
y=240 contando o corpo da tropa, não só a célula). CAMERA_Y_FOOTER desce
o enquadramento pra caber esse pé; o preço é cortar um pedaço do topo do
rótulo "CASTANDO TORRE" de uma torre da fileira 1. Com os dois flancos
abertos (topo E rodapé) o tabuleiro cresce dos dois lados — usa
CAMERA_Y_BOTH_LANES em vez de escolher só um dos outros dois.

## nota-106-camada-s-do-her-i-ver-hero-layer

Camada só do herói (ver hero_layer.gd) — z_index acima de torre (1),
tropa (2) e projétil (3), e agora TAMBÉM acima do selo de torre (4, ver
abaixo). Subiu de 4 pra 5 em 2026-08-27: o herói estacionado divide a
fileira 7 com o pé das torres da zona sul e precisa aparecer sempre por
cima delas.

## nota-107-camada-do-n-cleo-ver-core-gate-l

Camada do NÚCLEO (ver core_gate_layer.gd). z_index 6: ACIMA da tropa (2)
e do herói (5), porque o "-N" do golpe no núcleo não pode nascer atrás do
pelotão que acabou de bater. A ARTE do núcleo escapa desse z por conta
própria (z_as_relative off, z 1, ver CoreGate._ensure_node) — ela precisa
ficar ABAIXO da tropa pra a chegada ler como "entrou dentro".

## nota-108-camada-s-dos-selos-de-buff-da-to

Camada só dos selos de buff da torre (ver tower_badge_layer.gd) —
z_index acima de torre (1), tropa (2) e projétil (3), abaixo do herói
(5) e dos avisos flutuantes (10). Pedido do usuário 2026-08-26: o ícone
na base da torre estava saindo atrás da arte dela, porque era desenhado
no _draw() do tabuleiro (z_index -1). Descido de 6 pra 4 em 2026-08-31
(pedido do usuário, print): o rótulo "PROFANADA N" nascia em cima da
cabeça do herói parado na torre — agora ele fica atrás do herói, na
frente só da arte da torre.

## nota-109-camada-s-das-bandeirinhas-de-tor

Camada só das bandeirinhas de torre neutra/capturada (ver
tower_flag_layer.gd) — acima do badge (6) e de tudo mais do tabuleiro,
só abaixo dos avisos flutuantes (10). Pedido do usuário 2026-08-28: a
bandeira ficava atrás do anel do ritual (CastRing, z_index 0), agora
desenhada aqui em vez do _draw() do tabuleiro (z_index -1).

## nota-110-camada-y-ordenada-dos-corpos-de

Camada Y-ordenada compartilhada por corpos de tropa e torres (ver var
troop_body_layer). O z_index 2 relativo ao mapa -3 dá o mesmo plano efetivo
-1 para os dois. `y_sort_enabled` põe na frente o pé mais baixo na tela,
independente da ordem em que torre ou tropa nasceu. Adicionada DEPOIS de
fallen_troop_layer para a morte continuar atrás dos atores vivos. Cada corpo
usa um invólucro no pé como ponto de Y-sort, separado dos offsets visuais.

## nota-111-camada-s-das-barras-de-vida-das

Camada só das barras de vida das tropas (ver troop_hp_bar_layer.gd) —
desenhá-las no _draw() do tabuleiro (z_index -1) deixava a barra atrás da
torre (1) e do corpo da tropa (2); a barra do elite, logo acima de um
corpo grande, sumia inteira atrás dele (só a moldura no topo escapava).
z_index 8: acima de torre/tropa/herói/badge/bandeira, abaixo dos avisos
flutuantes (10).

## tutorial_gold

O tutorial ignora STARTING_GOLD: com 35 o roteiro não fecha (torre +
interromper + blefe, ver _tutorial_starting_gold) e o jogador ficaria
parado num passo esperando a renda pingar, olhando um botão que não
acende. A lição é a mecânica, não a escassez — essa ele aprende na
partida de verdade.

## _apply_veteran_handicap

HANDICAP DO VETERANO (2026-09-03): numa sala mista — um jogador experiente
contra um que ainda está aprendendo —, o experiente começa com menos ouro.
Pedido do usuário junto com a partida simplificada (ver
MatchConfig.simplified_run): tirar evento e variante emparelha a INFORMAÇÃO,
mas não emparelha a MÃO de quem já jogou cem partidas.

De que lado descontar vem pronto do lobby (MatchConfig.veteran_handicap_team)
e viaja no payload — as duas máquinas TÊM que descontar do mesmo time, senão
o host e o cliente simulariam partidas diferentes desde a primeira virada.

Piso em zero: ouro negativo quebraria toda a checagem de "posso comprar".

## _pick_taunt

Mesma resolução de _tower_scene_roster_for_team, mas devolve só o id do
herói — usado pelos branches "isso é uma torre do vampiro?" em
_tower_stats/_tower_fire_once/_tower_support_fire. "neutral" (torre ainda
sem dono) ou qualquer time fora de blue/red cai em "" — nunca é "vampire",
então sempre segue o fluxo genérico.
Sorteia uma frase do banco sem repetir a última escolhida deste MESMO
banco (compara "last" por referência de Array, não por conteúdo — os dois
bancos nunca se confundem). Atualiza "last" na mão porque GDScript não tem
parâmetro de saída; o chamador reatribui a própria var de estado.

## _hero_button_icon

Ícone do botão da UI pro herói de QUEM ESTÁ OLHANDO ESTA TELA.
`arq`: "" = arquétipo base, "_arq1"/"_arq2" = variante. `fallback` = ícone
bárbaro genérico. Ver TowerStats.hero_button_icon / SLOT_ICON_STEM.

Era `_hero_id_for_team("blue")` fixo — verdade no solo, onde o jogador é
sempre o azul, mas ERRADO no cliente online, que joga de vermelho: o dock
dele mostrava os ícones do herói do HOST (relatado pelo usuário 2026-09-03:
"se eu tô de orc no host e infernal no client, os botões da dock são do
orc"). _local_build_team() devolve "blue" fora do online, então nada muda
em solo/IA.

## set_match_paused

Chamado por options_screen.gd (_ready/_exit_tree, via get_tree().current_scene
+ has_method) em TODO modo — é o parêntese explícito que o pause_clock precisa
no solo e no cliente, onde get_tree().paused = true mata este _process e ele
não teria como ver a pausa começar. Idempotente com o gate de _process (ver
pause_clock.set_paused). Ver scripts/match/match_pause_clock.gd.

## nota-117-turno-zero-no-host-segura-a-part

TURNO ZERO no HOST: segura a partida inteira até a abertura acabar.
Mesmo formato do gate de pausa de menu logo abaixo, e pelo mesmo motivo:
NADA de Engine.time_scale = 0 aqui (mataria a Fusion — ver
net_pause_guard.gd), então o corte é este `return`, que para a simulação
mas deixa a HUD, o desenho e principalmente o host_stream continuarem —
é o host_stream que leva a fase da abertura pro cliente.

Fica ACIMA do tick da faixa de virada e do teto de tempo de propósito:
os dois contam relógio de PAREDE, e a partida não pode envelhecer
enquanto ninguém jogou uma batida sequer.

## nota-118-ilumina-o-pelo-mesmo-motivo-e-co

ILUMINAÇÃO, pelo mesmo motivo (e com o mesmo par de linhas) da pausa
dramática logo abaixo: as luzes de herói/torre são reposicionadas
dentro de lighting_system.tick, que mora LÁ EMBAIXO no _process — do
outro lado deste `return`. Sem isto elas ficam paradas onde o setup()
as criou enquanto o resto do mundo já é desenhado no lugar certo, e o
resultado é uma bola de luz solta no campo, sem nada embaixo (achado
do usuário 2026-09-03 na tela de PREPARAÇÃO: "tem uma luz explodindo
à esquerda").

## nota-119-o-tabuleiro-fica-clic-vel-pra-a

O tabuleiro fica clicável pra a PRIMEIRA torre durante a abertura (ver
TurnZeroScreen), então o fantasma preso ao mouse tem que seguir aqui
também — sem isto a torre só grudava no cursor depois que a partida
destravava (achado do usuário 2026-09-05: "no turno zero a torre não
vem na ponta do mouse"). O cliente já faz isso por client_process.

## _online_menu_gate

Achado 2026-09-03 ("cliente pausa, desincroniza tudo"): estes dois usam
relógio de PAREDE de propósito, pra continuar rodando durante uma batida
PARADA (congelamento dramático — ver os comentários originais abaixo) —
mas isso também os deixava correndo escondido durante uma pausa de
MENU (online_paused_by_peer / online_local_menu_open), que É pra
realmente parar tudo pro outro lado não ver o relógio da partida e a
lane de virada terem corrido um tempo real inteiro enquanto ele/ela
esteve no menu. Só pula os dois quando o gate de pausa de menu está de
fato ativo (freeze_until_ms == 0 — uma batida já parada continua tendo
prioridade, sem mudança nenhuma nesse caso).

## nota-121-congela-o-rel-gio-de-parede-da-p

Congela o relógio de PAREDE da partida enquanto um menu segura o jogo — nos
casos em que _process ainda roda (host no próprio menu, o outro lado no
menu, confirmação dupla). O solo/cliente (get_tree().paused mata o _process)
é bracketeado pelo options_screen. set_paused é idempotente, as duas fontes
podem se sobrepor. Ver scripts/match/match_pause_clock.gd.

## nota-122-ultimate-de-her-i-a-encena-o-del

ULTIMATE DE HERÓI — a ENCENAÇÃO dele (câmera, tremor, tarjas, faixa com o
nome do golpe, ver hero_ultimate_stage.gd). Fica AQUI em cima, junto do
zoom da relíquia e antes do corte por congelamento, e não lá embaixo com
hero_ultimate_system._process_ticks: a entrada do golpe acontece
justamente com o mundo PARADO (Engine.time_scale = 0, delta zerado), e é
o único pedaço do ultimate que precisa continuar andando ali. O relógio
dos GOLPES continua embaixo, no tempo do jogo.

## nota-123-host-online-achado-2026-09-03-te

HOST online (achado 2026-09-03, "tela de fim de partida não aparece
pro cliente"): sem isto, o `return` corta ANTES de host_stream() lá
embaixo — o host para de mandar retrato PRA SEMPRE assim que
game_over vira true. O pacote que carrega game_over=true só sai UMA
vez (o frame exato da transição); o canal é unreliable_ordered, e
sem keyframe nenhum depois pra autocorrigir, se ESSE pacote
específico se perder o cliente fica travado sem nunca saber que a
partida acabou. Mesmo padrão do bug já corrigido de host_stream
ficar mudo durante congelamento dramático/pausa de menu — manter
mandando (barato, o jogo já acabou) até o menu de fim de partida ser
fechado garante que um keyframe de correção sempre chega depois.

## _online_dual_confirm

CLIENTE pausou o próprio jogo (menu de opções/ESC) — ver
online_paused_by_peer acima — OU o próprio HOST abriu o menu dele (ver
online_local_menu_open acima, achado 2026-09-03). Mesmo gate pros dois:
só entra aqui SEM um congelamento já em andamento (freeze_until_ms == 0):
uma revelação/relíquia/INTERROMPER que já começou termina normalmente
sozinha (poucos segundos) em vez de arriscar deixar Engine.time_scale
preso no meio da rampa por causa de um `return` cortando ANTES de
ritual_system._update_freeze() rodar de novo.
AVISO DE CONFIRMAÇÃO DUPLA entra neste mesmo gate quando a partida é
online (ver MatchUI._begin_dual_confirm): ele é a única pausa que precisa
de resposta do outro lado ENQUANTO está de pé, e congelar por
Engine.time_scale mataria a Fusion justamente aí (ver
begin_net_freeze_grace). Aqui a simulação para do mesmo jeito, mas
_process continua rodando — e com ele o host_stream logo abaixo, que é o
que deixa o OK ir e voltar.

## nota-125-recuo-pra-base-ver-scripts-ritua

RECUO PRA BASE (ver scripts/rituals/hero_retreat.gd): o passo dos
heróis OCIOSOS é o terceiro movimento permitido no mundo parado,
ao lado dos cacos e das deixas de som — e pelo mesmo motivo, conta
tempo de PAREDE (ele mede o próprio; o `delta` daqui já vem
multiplicado pelo time_scale zerado). Tropa, torre e barra de
ritual continuam paradas: a janela segue sendo pausa de verdade.

## nota-126-esmaecimento-das-torres-do-apag

Esmaecimento das torres do APAGÃO TOTAL (2026-08-30): o momento
mais importante dele é justamente esta pausa dramática, e o resto
de _process (onde esta função mora normalmente) não roda aqui.
É sincronização puramente visual — com o relógio parado ela
aplica um estado fixo, sem animar nada.

## nota-127-host-online-sem-isto-o-host-para

HOST online: SEM ISTO o host para de mandar retrato pro cliente
durante TODA pausa dramática (revelação — 3s TODO turno —, relíquia,
feint flagrado, INTERROMPER) porque o `return` acima corta antes de
chegar no net_match.host_stream() lá embaixo. O canal é
unreliable_ordered: se o ÚNICO retrato que anunciou a pausa se
perder, o cliente fica travado mostrando o estado de ANTES dela até
ela acabar — parece "cliente pausado sem ver nada do que o host fez"
(relatado pelo usuário 2026-09-02). `delta` aqui já vem escalado por
Engine.time_scale (== 0 nesta pausa) — host_stream() não usa mais
`delta` pro ritmo de envio por causa disso (ver net_match._last_send_ms),
só relógio de parede, então chamar com este `delta` quase-zero
continua mandando no ritmo certo em vez de nunca acumular nada.

## nota-128-ainda-descendo-a-rampa-da-c-mera

Ainda descendo a rampa da câmera lenta: o mundo segue rodando
normalmente, só que devagar (o delta já vem multiplicado pelo
Engine.time_scale) — se cortasse aqui, a rampa não apareceria.
Descongelou (ou nunca congelou): se a virada estava partida no meio pela
revelação, a metade de baixo dela roda AGORA, antes de qualquer tropa
andar neste frame. `freeze_until_ms == 0` é obrigatório no teste — durante
os 0.3s de rampa da câmera lenta o time_scale ainda é > 0 e o código
chegaria aqui com a pausa mal começada.
comeback_lane_system.holding_time(): a FAIXA DE VIRADA segura o tempo em
Engine.time_scale = 0 SEM passar por freeze_until_ms (igual o modal de
confirmação dupla ao lado) — durante o aviso e durante a revelação. Sem
este gate a metade de baixo da virada resolveria no meio do evento, com o
mundo parado na tela.

## nota-129-a-janela-de-decis-o-fechou-aqui

A janela de decisão fechou: é AQUI que a ordem selada nela vira ação
(ver _commit_orders e o comentário da CONCLUSÃO em _start_beat). Até
2026-09-06 esta linha chamava _resolve_beat, porque a virada resolvia
depois da janela e o compromisso vinha só na virada seguinte — era a
"esteira" que fazia o herói ficar um turno parado.

## nota-130-comemora-o-de-conquista-de-event

COMEMORAÇÃO DE CONQUISTA DE EVENTO (ver scripts/events/event_grab.gd):
depois de _move_heroes() as células dos heróis já estão atualizadas neste
frame, e estamos fora de qualquer congelamento (o gate lá em cima já
retornou) — é a hora segura de detectar a chegada do vencedor e disparar
o time stop da comemoração.

## nota-131-o-interromper-da-ia-ver-scripts

O INTERROMPER da IA (ver scripts/rituals/ai_interrupt_watch.gd). Aqui e
não lá em cima com _commit_orders de propósito: cancelar é verbo de
BATALHA pros dois lados, e este ponto do _process é exatamente "o mundo
está rodando" — fora de congelamento, fora da janela de decisão e fora do
cliente online, que já retornaram antes. Depois de _move_heroes/map_event
porque a decisão dela lê posições de herói já atualizadas neste quadro.

## nota-132-por-que-sair-da-partida-n-o-der

─── POR QUE SAIR DA PARTIDA NÃO DERRUBA MAIS A SALA (2026-09-04) ───
Uma versão anterior chamava NetManager.stop() aqui, pra cobrir o VOLTAR
do menu de pausa. Isso está errado no fluxo que o usuário pediu: a sala
TEM que sobreviver ao fim da partida — os dois jogadores vão sozinhos
pra tela de personagens e recomeçam ali mesmo, sem tela de conexão de
novo (ver net_endgame.gd e hero_select_online_sync.gd). Derrubar a
conexão em toda troca de cena matava exatamente esse fluxo.

E o VOLTAR do menu de pausa deixou de ser uma saída: virou DESISTIR (ver
scripts/net/net_surrender.gd), que acaba a partida pra valer nos DOIS
lados sem tocar na sala. Hoje só três lugares derrubam a sessão de
verdade, todos por escolha explícita do jogador: "Sair do Jogo" na tela
de fim (net_endgame), VOLTAR na tela de personagens
(hero_select_online_sync.leave_session) e VOLTAR no lobby.

## _consume_blue_queued_order

Tenta tirar `queued_order` da fila e pôr o herói AZUL a caminho dela agora
mesmo. Chamada duas vezes por virada (ver os dois pontos de chamada):

1) No TOPO de _start_beat, igual sempre foi — cobre toda ordem comum
   (feint/capturar/profanar/mover/segunda torre depois que a primeira já
   tinha acabado numa virada anterior).

2) Em _resolve_beat, logo depois de ritual_system._advance_projects()
   completar um projeto — ESTE é o pedido do usuário (2026-09-01): antes,
   uma torre pré-agendada só virava ordem ativa na chamada (1) da virada
   SEGUINTE à que terminou a torre atual, deixando o herói plantado ali
   parado por 1 virada inteira sem motivo nenhum, só porque a chamada (1)
   já tinha passado quando o projeto completou mais tarde na mesma
   virada (a virada é dividida em "decide ordens" / "resolve tabuleiro",
   ver o comentário de corte em _start_beat). Chamando de novo aqui, se a
   torre atual acabou de completar E já havia uma próxima selada com ouro
   de sobra, o herói sai andando pra ela NA MESMA virada — zero turno de
   espera à toa.

TRAVA DE AÇÃO PACÍFICA (pedido do usuário 2026-09-01, mais cedo no mesmo
dia): enquanto há um projeto pacífico (tower/upgrade) em andamento —
`blue_active` já está vazio nessa hora, quem carrega o progresso é
blue_project, não blue_active (ver ritual_system._clear_active_order,
chamado assim que o herói CHEGA e começa a erguer) — uma próxima ordem
também pacífica (tower/upgrade) fica selada em vez de tirar o herói do
lugar. Sem isto ela mandaria o herói andar pra torre nova já na PRÓXIMA
virada (ainda com a atual em progresso), CONGELANDO (não perdendo, ver
ritual_system._heading_to_tower_work) o progresso da atual até o herói
voltar sozinho — o que na prática só acontece depois de terminar a nova,
empacando a primeira torre sem o jogador ter pedido isso. Qualquer outra
ordem (feint/capturar/profanar/interromper/mover) continua cortando na
frente na hora, como sempre foi.

Devolve {} quando não havia nada a consumir agora; senão
{"blocked": bool, "status": String} — `blocked` true só quando o herói
não achou espaço livre pra cumprir a ordem (ver ritual_system._begin_order)
e o ouro já foi estornado; `status` é a mensagem pronta pro chamador
decidir onde plugar (order_blocked_by_space/no_space_status em
_start_beat, reveal_order_blocked/reveal_no_space_status em _resolve_beat).
Um resultado não-vazio com `blocked: false` significa "consumiu de
verdade" — quem chama de dentro de _resolve_beat usa isso pra decidir se
abre um anúncio de 3s próprio (ver o comentário grande lá).

## nota-134-trava-de-fronteira-de-virada-rem

TRAVA DE FRONTEIRA DE VIRADA — REMOVIDA em 2026-09-06.

Ela existia (desde 2026-09-04) porque a ordem era consumida no TOPO da
virada seguinte, e um clique dado no último instante do combate podia
cair em cima do _start_beat e ser consumido na hora, parecendo que pulou
um turno. O carimbo `sealed_beat` barrava qualquer ordem selada na virada
corrente.

Com o compromisso movido pro FECHAMENTO DA JANELA (ver _commit_orders), a
corrida deixou de existir: o fechamento é um instante bem definido, no
meio da virada, longe da fronteira. Pior, a trava passou a barrar TUDO —
toda ordem é selada dentro da janela da virada corrente, então
`sealed_beat == beat` sempre, e nada mais seria consumido.

O carimbo continua sendo escrito por order_planning/hero_ultimate_system:
é informação honesta sobre a ordem e não custa nada. Só não é mais um
portão. Continua sendo apagado aqui pra não viajar no retrato de rede
dentro de blue_active/blue_revealed.

## queued_targets_current_project

FEINT DE UPGRADE NA MESMA TORRE conta como "pacífico" também (pedido do
usuário 2026-09-01, "esquecemos o Feint no menu de agendamento, é o
núcleo do jogo"): tower_context_menu agora oferece "Upgrade Feint" pra
uma torre que ainda está construindo/evoluindo DE VERDADE, exatamente
como já oferecia pra uma torre pronta. Sem esta linha, agendar o blefe
não ficaria esperando o real terminar — ele preemptaria na hora
seguinte (blue_active vazio durante o cast, igual o bug original de
tower/tower), e pior: como "feint_upgrade" não é "tower"/"upgrade" pra
ritual_system._execute_arrived_order, a torre DE VERDADE ainda em
obras seria empurrada pra pausa SEM a proteção de _frozen_pause (essa
só cobre order.type "tower"/"upgrade") — decairia à toa. Só conta como
pacífico quando mira a MESMA célula do projeto atual; um feint de
upgrade em OUTRA torre continua cortando na frente na hora, como
qualquer feint sempre fez.

## nota-136-blefe-de-constru-o-com-slot-ver

Blefe de construção (com "slot", ver ramo "feint_tower" em
order_planning._plan_at) usa o mesmo fantasma congelado da torre
real — precisa sumir aqui igual a ela, senão fica preso na tela
pro resto do blefe. Fantasma de confirmação (ver tower_system.
_confirm_tower_ghost) só servia até esta chamada consumir a ordem
— a partir daqui o herói sai andando de verdade, e quem mostra
"tem obra ali" passa a ser o anel de ritual (ver ritual_system.
_sync_cast_rings / CastRing.tscn).

## result

HINO (reescrito — pedido do usuário: "eu só queria tunar o hino que nós já
temos"). De 2026-09-05 até aqui ele resolvia NA HORA, com o herói parado.
Agora volta a ser um ritual normal (`_is_ritual_order`): o herói ANDA até
a célula do evento, e lá canta + dança com a dupla de tocando.tscn por
HeroAnthemTuning.hold_beats turno(s) (ver RitualSystem._start_project /
_advance_projects). A trilha/nome/dupla disparam na CHEGADA, não aqui.
O botão do HINO já nasce apagado quando há evento no centro (ver
EmoteSystem._anthem_available), então este caminho só roda com o centro
livre.

## nota-138-aten-o-o-dep-sito-do-turno-n-o-a

ATENÇÃO: o depósito do turno NÃO acontece mais aqui em cima — ele foi pro
FIM desta função (ver _deposit_turn_income lá embaixo). Motivo (pedido do
usuário 2026-08-25): depositando antes de escolher/revelar ordens, a IA
decidia com o dinheiro que acabara de cair NESTA virada, enquanto o
jogador precisa ter o ouro na mão ANTES da virada (o clique dele é
validado e selado durante o turno anterior). Na prática a IA com 25 de
ouro mandava o herói INTERROMPER no instante em que os 30 pingavam. Com
o depósito no fim, os dois lados agem com o ouro fechado no turno
anterior — "só dá pra usar ação se já tiver o ouro".

## nota-139-rel-quia-antes-de-tudo-nesta-vir

RELÍQUIA antes de TUDO nesta virada (ver map_event_system.on_beat_start):
se ela acender agora, o congelamento dramático precisa pegar o tabuleiro
ainda parado — pedido do usuário 2026-08-26, "o tempo para bem no início
do turno". Rodando depois das ordens, a pausa cairia com os dois heróis
já andando e o momento se perderia no meio do movimento.
Desligada no TUTORIAL (2026-08-26, pedido do usuário: "atrapalhou" — a
relíquia acendia no meio da lição e o congelamento dela competia com a
faixa de instrução). O sistema continua existindo e configurado (ver
_ready), só este gatilho por turno é pulado.

## nota-140-leil-o-de-rel-quia-e-leil-o-de-t

Leilão de RELÍQUIA e leilão de TORRE compartilham o dicionário e o
painel da HUD, mas não a resolução: o da torre mexe em blue_project/
red_project (mantém o ritual do vencedor, apaga o do perdedor) e na
relíquia não existe ritual nenhum pra mexer. A chave "map_event" é
quem separa os dois caminhos.

## nota-141-1-conclus-o-2026-09-06

─────────────────── 1. CONCLUSÃO (2026-09-06) ───────────────────
O que o jogador mandou fazer na virada PASSADA fecha AQUI, no topo desta,
ANTES de a janela de decisão abrir. Torre nasce, evolução aplica, renda
cai, tropa sai.

Até hoje esta metade rodava DEPOIS da janela, e a virada era uma ESTEIRA:
você escolhia uma coisa e assistia outra (a escolhida na janela anterior).
Enquanto o herói sempre tinha algo em andamento, ninguém reparava. Com o
ritual fechando em uma virada (ver EconomyTuning.project_ticks) ele fica
livre a cada duas, e a esteira mostrou o buraco dela: o usuário respondia
"qual sua próxima ação" e a próxima ação era FICAR PARADO um turno inteiro.
Nas palavras dele: "pq eu preciso ter que ficar um turno parado sem fazer
porra nenhuma?".

A virada agora é o que ele descreveu, três tempos e nenhum vazio:
  1. CONCLUSÃO  — fecha o que foi mandado antes (aqui)
  2. DECISÃO    — "qual sua próxima ação?" (a janela, mundo parado)
  3. BATALHA    — o herói SAI FAZENDO o que acabou de ser mandado, e é
                  nela que o INTERROMPER do rival acontece
O compromisso mudou de lugar junto: ver _commit_orders, que roda no
FECHAMENTO da janela em vez de no topo da virada seguinte.

## nota-142-aqui-a-virada-se-parte-em-duas

─── AQUI a virada se parte em duas (2026-08-29, ver REVEAL_SECONDS) ───
Tudo acima decidiu O QUE cada herói vai fazer; nada disso ainda mexeu no
tabuleiro além de pôr os dois a caminho. Tudo abaixo (relíquia, barras de
ritual, spawn de torre, renda) é a RESOLUÇÃO — e ela agora espera os
segundos da revelação, pro jogador conseguir ler as duas intenções antes
de o turno inteiro acontecer em cima dele.
Sem pausa (tutorial, cliente online, congelamento já rolando, testes) a
resolução acontece na mesma chamada, exatamente como sempre foi.

## nota-143-n-o-conseguiu-come-ar-a-revela-o

Não conseguiu começar a revelação AGORA porque outra pausa já estava
rolando — um congelamento de EVENTO (Apagão/Relíquia/Célula de Força) ou
o modal de confirmação dupla (game.dual_confirm_kind, ver
MatchUI._begin_dual_confirm). Não é caso de resolver na hora: a
revelação tenta de novo assim que a pausa em curso terminar (ver o
bloco em _process, `reveal_pending_pause`).
"dash" entra junto com "event" aqui (2026-09-05): quando a ordem do
inimigo É um INTERROMPER, o herói dele já saiu voando com o mundo parado
(ver scripts/rituals/interrupt_dash.gd) — a revelação não consegue
começar por cima dessa pausa e, sem este caso, a virada resolvia INTEIRA
ali mesmo e o jogador simplesmente perdia a revelação daquele turno. Com
ele a ordem fica: investida -> cena de cancelamento -> revelação das duas
ordens -> resolução, cada coisa no seu tempo.
"cancel" entrou nesta lista em 2026-09-06 (2ª passada), junto com o
INTERROMPER REATIVO da IA (ver scripts/rituals/ai_interrupt_watch.gd).
A cena de cancelamento passou a poder estar de pé na virada do turno — coisa
que não acontecia desde que a IA parou de cancelar, em 2026-08-28. Sem ela
aqui, `_begin_order_reveal` devolvia false (ele recusa abrir por cima de
qualquer congelamento, ver o gate de freeze_until_ms lá) e a virada caía
direto no `_commit_orders()` do fim: as ordens eram comprometidas com o
mundo parado na cena de cancelamento e o jogador PERDIA a janela de
decisão daquela virada inteira. Agora ela espera a cena acabar e abre
normalmente, como já fazia com relíquia e investida.

## _commit_orders

─────────────── 2 -> 3: O COMPROMISSO (2026-09-06) ───────────────
Roda no FECHAMENTO da janela de decisão — não mais no topo da virada
seguinte. É isto que tira a esteira: a ordem que o jogador acabou de selar
com o tempo parado é consumida agora, e o herói sai fazendo no combate que
começa em seguida. Ver o comentário da CONCLUSÃO em _start_beat.

A IA escolhe AQUI também, e isso é de propósito: antes ela decidia no topo
da virada, com uma janela inteira de antecedência sobre o jogador. Agora os
dois comprometem no mesmo instante, sem nenhum ver a escolha do outro — que
é a forma que um jogo de blefe pede. (Ela nunca leu game.queued_order, então
mover a chamada não lhe dá informação nova.)

Chamada de dois lugares, como a antiga _resolve_beat era: do próprio
_start_beat quando não houve pausa (tutorial, cliente online, testes) e do
_process no quadro em que a janela descongela.

## nota-145-a-virada-deixou-de-estar-penden

─── A VIRADA DEIXOU DE ESTAR PENDENTE (correção 2026-09-06, 2ª passada) ───
Sem esta linha, `beat_resolve_pending` só voltava a false no TOPO da virada
seguinte (_conclude_beat) — herança de quando quem o baixava era a metade
de baixo da virada, que rodava logo depois da janela. Com o compromisso
aqui, a flag ficava DE PÉ durante a fase de COMBATE inteira, e isso quebrou
duas coisas de uma vez:

  1. O gate de _process que chama esta função é `beat_resolve_pending and
     freeze_until_ms == 0` — com a flag presa em true e o mundo já
     descongelado, ele reentrava A CADA QUADRO. A IA reescolhia ordem
     quantas vezes o herói dela ficasse livre no meio da luta, e a relíquia
     era redecidida junto (ver map_event_system.on_orders_committed).
  2. A FAIXA DE VIRADA nunca mais abriu: ComebackLaneSystem._should_trigger
     desiste enquanto a virada está "partida ao meio", e pra ela a virada
     passou a estar partida o tempo todo.

O compromisso é, por definição, o fim da pendência: baixar aqui, na
primeira linha, cobre também os caminhos que saem no meio.

## enemy_order

HOST online: a ordem do "red" vem do celular, não da IA (ver
net_match.host_enemy_order). No modo AI/Tutorial nada muda.
Leilão ABERTO (não o que acabou de resolver acima — aí capture_contest já
está vazio) congela os DOIS lados: o herói "blue" já é barrado no gate de
`capture_contest.is_empty()` mais abaixo, mas o "red" não era — a IA (e o
jogador remoto) conseguia escolher e executar outra ordem no meio da
aposta. Agora ela fica igualmente parada até o leilão fechar.

## blue_consume

ULTIMATO DE HERÓI ignora o "blue_active vazio" (pedido do usuário
2026-08-31, bug real): sem esta exceção, selar o Ultimato enquanto o
herói ainda está a caminho de construir/capturar/profanar uma torre
(blue_active não vazio nessa hora) deixava a ordem PRA SEMPRE presa em
queued_order — este bloco nunca rodava, o Ultimato nunca disparava
("não faz o ult"), e como order_sealed continuava true nenhuma ordem
nova conseguia ser dada depois (herói "travado"). O Ultimato é o botão
de pânico do jogo — precisa poder cortar na frente de qualquer coisa
que o herói esteja fazendo. A ordem antiga que ele estava cumprindo é
descartada (blue_active sobrescrito abaixo); o ritual em canalização
que ela deixar pra trás vira pausa recuperável, não fica órfão (ver
ritual_system._maybe_abandon_departed_project).
TRAVA DE AÇÃO PACÍFICA (pedido do usuário 2026-09-01) + LARGADA NA MESMA
VIRADA (pedido do usuário logo em seguida, mesmo dia): tudo isso mora em
_consume_blue_queued_order agora, porque é chamada duas vezes — aqui
(início da virada) e de novo em _resolve_beat logo depois de
ritual_system._advance_projects completar um projeto pacífico. Ver o
comentário grande na função pra entender as duas metades do problema.

## nota-148-eventos-de-mapa-c-lula-rel-quia

EVENTOS DE MAPA (célula/relíquia/gerador) + APAGÃO: agora que
blue_active/red_active desta virada estão prontos — mas ANTES de o
herói dar o primeiro passo visual —, ver quem MANDOU o herói pra cá
(2026-09-05, pedido do usuário: "não quero esse turno adicional do
herói parado ali"; ver a decisão 2 no topo de map_event_system.gd).
_deploy_blackout_if_due logo depois porque o apagão pode estar esperando
EXATAMENTE esta decisão (ver tower_system._tick_blackout/game.
blackout_deploy_pending) — se o gerador acabou de resolver (ou nunca
esteve aberto), o apagão já pode cair na mesma virada, sem esperar
_resolve_beat.

## _conclude_beat

Metade de baixo da virada — ver o comentário do corte em _start_beat.
Chamada ou na hora (sem pausa) ou pelo _process no frame em que a
revelação descongela.
─────────────────── 1. A CONCLUSÃO DA VIRADA ───────────────────
Junção das antigas _resolve_beat + _resolve_beat_tail (2026-09-06). As duas
existiam separadas por causa de uma SEGUNDA pausa que podia abrir no meio
delas; essa pausa foi removida e a divisão perdeu o motivo.

Roda no TOPO da virada, antes da janela de decisão: fecha o ritual que
estava em andamento, solta a tropa das torres e deposita a renda. Nada aqui
escolhe ordem nenhuma — escolher é trabalho de _commit_orders, do outro
lado da janela.

## nota-150-ordens-que-j-est-o-ao-lado-do-al

Ordens que já estão ao lado do alvo resolvem antes da barra avançar.
Assim uma interrupção tardia ainda funciona, mas nunca à distância.
_advance_projects devolve true se ela mesma abriu um leilão agora
(barra de algum lado bateu perto de 100% em disputa) — só aqui é
que sabemos disso, então o tutorial de leilão (contest_intro_shown)
só pode ser disparado depois desta chamada.

## nota-151-spawna-depois-de-advance-project

Spawna DEPOIS de _advance_projects: uma torre que termina de construir
ou evoluir nesta mesma virada (_complete_project lá dentro) já entra
registrada em game.towers/game.tower_levels a tempo de soltar tropa
JÁ nesta virada, em vez de pular uma virada inteira (pedido do usuário
2026-08-25 — antes, o spawn rodava antes da torre existir de verdade).

## nota-152-renda-na-conclus-o-ou-seja-antes

RENDA na CONCLUSÃO, ou seja ANTES da janela de decisão (mudou em
2026-09-06). O motivo antigo pra ela cair no fim era simetria: a IA
escolhia no topo da virada e o jogador na anterior, então depositar cedo
dava à IA um ouro que o jogador ainda não tinha. Isso acabou — os dois
agora comprometem no mesmo instante (ver _commit_orders), com exatamente
o mesmo ouro na mão. E ver a renda cair e só então decidir é o que o
jogador espera: escolher uma ação que você não pode pagar, sem saber
disso, era metade da confusão dos prints de 2026-09-06.

## AI_INCOME_BONUS

Empurrão de recurso que só valia no Muito Difícil (dificuldade removida em
2026-08-28 — agora é a IA única, então o bônus é sempre ativo). No mapa de
lanes largas ele continua desligado: ali a força da IA vem de jogar melhor
o tabuleiro (plantar na zona que alimenta a lane sob pressão, abrir com a
especial que alcança as duas rotas — ver TowerSystem._wide_ai_tower_foot_rows
e ritual_system._choose_enemy_order), não de receber ouro extra. No mapa
clássico o empurrão continua valendo, porque lá a IA não tem essa escolha
de zona pra fazer diferença.

## REVEAL_VERBS

─── FASE DE REVELAÇÃO ─────────────────────────────────────────────────────
O verbo GRANDE que aparece do lado do herói. Um FEINT lê exatamente igual à
ação de verdade — não é descuido, é o coração do jogo: os segundos em que o
jogador olha "CAPTURAR TORRE" na tela e tem que decidir se acredita. Mesma
regra que ritual_system._public_project_name já aplicava no texto da HUD.
A única exceção está em _reveal_entry: o blefe do herói AZUL (o do próprio
jogador) aparece marcado, porque ninguém precisa blefar contra si mesmo.

## central

O núcleo de cada lado mantém a pressão mínima da partida, mesmo sem torre.
Fixo em uma unidade por batida — NUNCA escala com o número da batida.
Partidas não são longas por design; um núcleo que spawna mais quanto mais
a partida avança vira uma enxurrada de trashmob e apaga o peso de cada
tropa individual (e some com o motivo de construir uma torre, já que ela
também só soma +1 fixo). Todo crescimento real de exército deve vir de
escolha do jogador: construir torres ou comprar uma wave.
CENTRAL_LANES, não troop_lanes: o núcleo alterna só entre as duas rotas
centrais mesmo no mapa de 2 lanes. A lane do rodapé é território de quem
CONSTRUIU embaixo (ver tower_system._tower_reinforcement_lane_pool) —
se o núcleo mandasse tropa pra lá de graça, o flanco viraria só mais uma
rota automática em vez de uma decisão de tabuleiro.
Continua alternando entre as DUAS rotas centrais — só os ids mudam quando
as lanes são largas (ver WIDE_CENTRAL_LANES).
Campo unico (ver FIELD_LANE): nao ha mais duas rotas pra alternar. O
reforco do nucleo entra sempre no campo; o que varia agora e a ALTURA,
resolvida no proprio nascimento pela separacao (_apply_wide_separation).

## slot

Balanceamento 2026-08-21: sempre melee_base, nunca mais melee_especial.
Alternar os dois aqui apagava a diferença de construir uma torre
melee_especial de verdade — o jogador não conseguia perceber o que ela
tinha mudado, porque o núcleo já mandava aquela tropa sozinho. Agora
melee_especial só nasce de uma torre construída (ver
_spawn_tower_reinforcements).

## remaining_fallen

O frame de MARCHA das tropas (ver troop_visuals._troop_member_frame,
animation == "walk") saiu daqui em 2026-09-02: era um contador
("walk_frame"/"walk_frame_clock") persistido em cada tropa e avançado
frame a frame igual o resto deste laço — agora é calculado na hora, só
a partir de `animation_clock`, sem estado nenhum pra manter (mesma
lógica que "idle"/"attack" já usavam). Motivo: na partida online, esse
contador era um campo de tropa simulado tanto pelo HOST quanto pelo
CLIENTE (que rodava a mesma conta sozinho pra não travar entre
retratos) — cada retrato novo "atropelava" o valor local e vice-versa,
deixando a marcha travada/presa nos primeiros frames no cliente
(relatado pelo usuário). Ver troop_movement.gd — os campos "walk_frame"/
"walk_frame_clock" também saíram do dicionário de nascimento da tropa.

## hold

ENTULHO (2026-09-02): cadáver de tropa que deixa entulho (ver
TroopMovement._queue_troop_death/TowerVariantEffects.variant_debris)
segura pelo menos o tempo do próprio bloqueio, senão o corpo some e
o entulho continua barrando invisível — o usuário via os inimigos
desviando de "nada" na pista.

## WEAPON_EFFECT_NODE_NAME

Nome fixo do nó da espada persistente (ver WEAPON_BUFF_EFFECT_SCENES) — usado
para consultar e atualizar o item visual equipado e animá-lo junto do ataque
normal (troop_combat._land_weapon_attack). A torre Orc mantém uma espada por
tropa; ela não é destacada nem consumida no golpe.

## nota-160-campo-unico-o-campo-field-lane-r

Campo unico: o campo (FIELD_LANE) responde por TODA fileira do tabuleiro,
menos as da faixa de virada. NÃO dá pra deixar o "mais perto" genérico
decidir aqui: a faixa nasce colada na zona de construção da borda (ver
comeback_lane_system.gd), então uma torre plantada na fileira 0 (ou 7)
ficaria mais perto DELA que do campo e passaria a mirar/alimentar pra
trás, de costas pro jogo.

## _ensure_blackout_node

Cria o marcador do APAGÃO na primeira vez que ele for realmente aparecer, e
devolve o nó (null quando esta run não tem apagão). Chamado por
MatchRenderer._draw_blackout_marker.

SOB DEMANDA e não em _ready por causa do ONLINE: lá o CLIENTE ainda não sabe
qual evento o host sorteou (o id chega no primeiro retrato, ver
TurnZeroSystem.apply_net), então decidir no _ready criaria o nó no host e não
no cliente — ou o contrário. Adiando pro primeiro desenho, os dois lados
decidem já com o id certo, e a decisão se corrige sozinha se ele mudar.

## _resolve_cell

Qualquer célula do footprint de uma torre resolve pra célula âncora dela —
é assim que um clique em qualquer parte do "corpo" de uma torre grande
(ranged/especial) consegue abrir o menu ou mirar uma ação nela.

tower_footprint_owner só ganha essas células em ritual_system._complete_project (torre
pronta) — enquanto o ritual de construção ainda está rolando, o footprint
final já existe (a arte reserva as 2 fileiras desde o início), mas clicar
nele não resolvia pra âncora até a torre terminar. Isso fazia o menu (ex.:
INTERROMPER) só abrir perto do fim do cast, quando por acaso o clique caía
bem na célula-âncora. Aqui a gente também confere os rituais "tower" ainda
em andamento (dos dois lados) usando o mesmo footprint que a torre final
vai ter.

## nota-163-o-blefe-de-constru-o-conta-igual

O BLEFE DE CONSTRUÇÃO conta igual (2026-09-05, bug real relatado no passo
final do tutorial): um "feint" com `slot` desenha e reserva exatamente o
mesmo footprint de 2 fileiras que a torre de verdade — do lado de fora
ele TEM que ser indistinguível dela, que é o ponto do jogo inteiro. Sem
este caso, clicar na fileira que não é a âncora de um blefe de torre não
resolvia pra nada: o menu não abria e não havia como escolher
"interromper ou não". No tutorial isso era 100% reproduzível, porque o
passo da prova ("Agora é você. Real ou blefe?") é justamente um
feint_tower da IA roteirizada.

## _pulse_core

Registra um golpe na vida de `team` pra MatchUI desenhar o pulso (ver
CORE_PULSE_* acima). Chamado de troop_movement.gd no instante em que uma
tropa atravessa a borda e desconta o dano — nunca calcula dano aqui, só
acumula o "calor" visual do impacto.
`amount`: quanto este golpe tirou, pro "-N" que sobe do portão. 0 (o padrão)
= pulso sem número — é o que a sequência de morte do núcleo usa, onde o
número seria ruído em cima do clímax.

## nota-165-ultimate-de-her-i-ver-hero-ulti

─── ULTIMATE DE HERÓI (ver hero_ultimate_active no topo) ───
A lógica de verdade mora em scripts/heroes/hero_ultimate_system.gd
(carga/trigger/lane/relógio dos golpes) e scripts/heroes/ultimates/*.gd
(a receita de cada herói) — nada disso ficou aqui de propósito, pra não
inchar este arquivo de novo (era exatamente esse o problema do RECUAR
antigo, que morava inteiro aqui).

## nota-166-lanes-largas-usam-outros-ids-2-e

Lanes largas usam outros ids (2 e 4, ver WIDE_CENTRAL_LANES), mas os
nomes continuam os mesmos: são as mesmas duas rotas, só mais gordas.
Campo unico: existe uma rota so, entao nao ha "superior/inferior" a
distinguir — as mensagens de status falam do campo. A faixa de virada
(ver comeback_lane_system.gd) é a única exceção: ela é uma rota NOVA, e o
jogador precisa ler na hora que a wave inimiga vem por lá.

## _troop_visual_row

Em qual FILEIRA a tropa desenha. Normalmente é a própria lane e ponto; só na
lane larga (cena2, ver wide_central_lane) as duas fileiras centrais dividem
um id de lane só, e "wide_offset" (0 = colada em cima, 1 = colada embaixo,
escorregando entre os dois, ver TroopMovement._drift_inside_wide_lane) diz
onde dentro da faixa esta tropa está agora.
Todo lugar que converte lane em pixel passa por aqui — quem lê troop.lane
direto está falando de COMBATE, não de tela.

## intro

"reviving"/"walking_in" (zumbis do vampiro, ver TroopMovement._move_troops)
já guardam em `lane` a fileira física real (não um id de lane) enquanto
caminham da torre até a lane de combate. Somar wide_offset em cima disso
é o que causava o "teleporte": no instante em que `lane` cruzava um id de
lane larga (2 ou 4), esta função passava a somar um offset aleatório que
não tinha nada a ver com a posição em que a tropa realmente estava,
gerando um salto visual. Achado 2026-08-26 investigando o bug relatado.

## span

Campo unico (ver FIELD_LANE/FIELD_SPAN): o wide_offset 0..1 deixou de ser
"em qual das 2 fileiras da faixa" e virou "onde nas 4 fileiras do campo".
A faixa de virada espalha do mesmo jeito, só que sobre a amplitude dela —
quem sabe de quantas fileiras é cada lane é _lane_row_span, logo abaixo.
Lane que não espalha (mapa clássico, ou qualquer id fora do campo/faixa)
devolve span 0 e cai no `return lane` de sempre.

## _lane_row_span

Quantas FILEIRAS 1.0 de `wide_offset` vale nesta lane — 0 quando a lane não
espalha (mapa clássico: cada lane é uma fileira e ponto). Fonte única da
conta: _troop_visual_row converte altura em pixel com ela, e
TroopMovement._row_span converte as velocidades verticais (empurrão entre
aliados, desvio, flanqueio) de fileiras/s pra wide_offset/s com a mesma.
Sem um lugar só, abrir a faixa de virada (2 fileiras) com o campo em 4 faria
a tropa da faixa se catapultar pras bordas — foi exatamente o bug que
SEPARATION_RANGE_ROWS resolveu quando o campo cresceu de 2 pra 4.

## _starting_tower_cell

_apply_map_layout / _move_starting_towers_to_zone / _rekey_starting_row /
_apply_hero_terrain_skins / _spawn_hero_terrain migraram pra
scripts/match/map_layout.gd (2026-08-31) — rodam no topo do _ready() via
map_layout.<nome>. _starting_tower_cell fica como repasse porque
ritual_system chama por game._starting_tower_cell(5).
