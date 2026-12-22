# card_hand.gd — a MÃO DE CARTAS

## romper-na-barra

2026-09-29, 3ª rodada (VALE ACIMA de #cartas-inteiras e #lados): rascunho dele com
**2 cartas maiores por lado** — esquerda ATAQUE/DEFESA, direita ULTIMATE/SKILL —
carta alta 60×52 × 2 com o custo embaixo da arte, vão 10, margem de baixo 8. O
ROMPER saiu da coluna e virou a **barra no lugar da barra de vida da obra do rival**
(`site_cards`, ver `ui__card_hand__romper_bar.md`), em toda obra, mesmo sem mana.
Apagada = cinza com os pips acesos (`dim_grey`, ver card_view #apagada-cinza).
Toque na obra também rompe (`board_tap` → `_obra_tap`). A camada de vida pergunta
`covers_cell` pra não desenhar a barra de vida embaixo da do ROMPER.

## cartas-inteiras

2026-09-29 (2ª rodada, vale acima de #lados): "o defender tem que ser dois cliques
agora... vamos simplificar". Virou carta INTEIRA (108×72), custo DENTRO da carta
(pips que acendem conforme a mana enche), **UM toque usa** — só o ATAQUE ainda pede
a torre. Pra caber, a Forja saiu e os heróis foram morar no vão dela: a coluna
inteira embaixo do núcleo é das cartas. Esquerda ATAQUE/DEFESA/ROMPER, direita
ULTIMATE/SKILL (vaga pra uma 2ª skill). O ROMPER fica SEMPRE à vista (escuro sem
obra ou sem mana) — pedido dele: "se a pessoa não reservar 5 manas ela nunca vai
saber que dá pra ROMPER". Recusado: carta em cima da obra (tampa a torre).

## lados

2026-09-29, jogando: a mão embaixo no meio "tampa tudo a visão das torres". Virou:
- **2 cartas por lado, embaixo de cada NÚCLEO** (a 3ª fica em cima do herói):
  esquerda ATAQUE em cima / DEFESA embaixo; direita ULTIMATE em cima / SKILL
  embaixo (`left_cards`/`right_cards` no .tres).
- **Parada só a ABA** (nome + topo da arte, `tab_visible`), com vão de dedo
  (`slot`) — ele reprovou abas coladas: "vai ter misclick no celular".
- Usável **não sobe** ("não é pra subir elas"): só brilha/pulsa (`jump_px` = 0).
- **1º toque tira a carta inteira pro lado do campo, 2º toque usa**; no ATAQUE o 2º
  toque é na torre. Toque no tabuleiro com carta tirada guarda a carta.
- **ROMPER em cima da obra**, só quando dá (obra do rival + mana + fase), e desde
  09-29 no MESMO padrão de carta ("não use a arte antiga"): `site_cards`; aba
  pendurada acima da obra, 1º toque tira, 2º corta. O botão antigo
  (`interrupt_on_site.gd`) dorme por `CardHand.owns`. Herói ocupado = aba escura.
- A aba **fecha embaixo com a mesma borda de cima** (a moldura é desenhada na
  altura à mostra, `_frame`). ULTIMATE mostra **1/1** numa pílula dourada.
- Recusados nesta rodada: abas espaçadas na borda de baixo, baralho no canto que
  abre a mão no meio, 3 cartas num lado.

## cabecalho

2026-09-28. Playtest com um amigo: ele demorou a entender que era pra **tocar nas
torres** pra atacar e defender (o UM TOQUE de 09-28). O usuário mudou o plano:
ATAQUE, DEFESA, INTERROMPER, SKILL e ULTIMATE viram **cartas** em cima do mapa.

Decisões dele (todas na mesma conversa):
- **Estilo Arena** (MTG Arena), escolhido entre dois rascunhos (Arena x Slay the
  Spire): moldura pixel na cor do tipo, nome no pergaminho, arte, caixa de texto,
  gema de custo saindo do canto de cima à direita.
- **As cartas ficam NO MAPA**, embaixo no meio, sem mudar zoom nem criar faixa
  nova ("não é pra mudar o zoom do jogo!!! não é pra criar espaço novo!!!"). A
  bandeja própria com o campo encolhido foi RECUSADA — não reoferecer. Também
  reprovou o primeiro rascunho por parecer botão ("não quero botões").
- **ATAQUE = carta e depois torre**: toca a carta (ela sobe inteira e as torres do
  rival que dá pra atacar ganham cantos), toca a torre. Toque fora = desiste.
- **INTERROMPER virou carta** com o nome **ROMPER** (INTERROMPER não cabe grande) —
  desfeito em 09-29, ver #lados.
- **Toque na torre dorme junto**: com a mão de pé, tocar na torre do rival só abre
  a ficha; tocar na sua sob ataque abre o anel normal.
- **Todas pulsam**: carta usável brilha e respira; ao ficar usável dá um SALTO.
  Não usável = escurece (sem transparência, ver feedback do alfa baixo).

O que ficou DORMENTE (nada apagado; `CardHandTuning.enabled = false` devolve tudo):
botão de SKILL (continua vivo e escondido — é ele que guarda a recarga), botão do
ULTIMATE, INTERROMPER em cima da obra, o UM TOQUE de ataque/escudo no board_ring
(as dicas DEFENDA/ATAQUE dormiram aqui e VOLTARAM em 09-29 a pedido dele — `CARD_VERBS` vazio em action_hints.gd).

Só nasce com o anel no tabuleiro (BoardRing ativo). `CardHand.live(game)` é a
pergunta que os outros módulos fazem.

Nenhuma regra mudou: cada carta chama o mesmo caminho do botão antigo
(`_seal_assault`, `_raise_shield`, `_interrupt_now`, `hero_skill_button.press`,
`_try_ultimate`). Online e IA seguem iguais.

## alvo

Com o ATAQUE escolhido, `BoardRing._handle_board_press` pergunta primeiro a
`card_hand.board_tap(screen)`: célula de torre que `CardRules.attack_targets`
aceita = sela o ataque; qualquer outro toque = desiste. Os cantos são
`card_target_marks.gd`, redesenhados a 20 Hz.

Com o ULTIMATE escolhido (09-29) o mesmo toque escolhe a LANE: dentro de uma
solta o golpe nela, fora guarda a carta. Ver `ui__card_hand__card_lane_pick.md`.

## desempenho

Estado das cartas a 20 Hz (`UiRefresh`); por quadro só posição, escala e
modulate (relógio de parede, pausa dramática não congela). A face da carta só
redesenha quando o número da recarga ou os usos mudam.

## dormencia

Cada botão/toque antigo pergunta `CardHand.owns(game, id)`: a mão de pé E a carta
naquela lista. Tirar um id das listas devolve o jeito antigo daquele verbo.

## trilha

2026-09-29: "precisamos de uma forma adicional de mostrar as torres... sequência
de setas igual Slay the Spire". Com o ATAQUE escolhido, além dos cantos, sai UMA
trilha de setinhas por torre marcada: arco da borda da carta até a borda da torre,
setinhas andando rumo ao alvo (somem na saída da carta), seta grande na ponta.
Desenho em `card_target_trail.gd` (estático, chamado pelo `_draw` dos cantos);
a mão chama `_marks.flow(carta, dt)` por quadro só enquanto o ATAQUE está escolhido.
Números no grupo "Trilha de setas" do `card_hand_tuning.tres` (`trail_enabled`
desliga e volta só aos cantos). Opção B (não escolhida, fica de reforço): setona quicando em cima
de cada torre.

## Lane da skill — 2026-10-01

A SKILL usa o mesmo toque carta → lane do ULT. O ID selecionado decide
qual ação recebe `band`. Toque fora/carta novamente cancela antes da mana.
A carta atualiza o selo/regra do nível apenas quando o degrau muda.

## Um toque — 2026-10-01

Somente a SKILL segue o ramo imediato, com o herói escolhendo lane/alvo.
Sua seleção manual fica dormente em `skill_lane_pick_enabled=false`.
O ULT continua com carta → lane (`lane_pick_enabled=true`). Essa separação
corrige a desativação indevida do ULT. A carta da skill só atualiza a
descrição, sem selo de nível.

## SABOTAGEM e ULT na barra — 2026-10-03

A coluna da direita virou SABOTAGEM/SKILL: a carta do ULTIMATE saiu pra um selo colado no
fim da barra de mana do quadro do herói (`plate_cards`, `ult_seal.gd`). A SABOTAGEM segue o
mesmo toque do ATAQUE (carta → torre). Ver `towers__tower_sabotage.md` e `ui__card_hand__ult_seal.md`.

**2ª rodada (mesmo dia):** ULT de volta na direita; esquerda = ATAQUE/SABOTAR; DEFESA virou carta de torre.

<a id="defesa-na-torre"></a>
## DEFESA na torre — 2026-10-03

Pedido dele: "o botão de defender tava inútil na dock... ele só ativa quando é pra ser usado,
então vamos pôr lá na lane quando for pra ser usado". A DEFESA saiu da coluna e entrou em
`site_cards` (como a barra do ROMPER):
- Aparece do LADO da sua torre atacada (`Rules.guard_cell`: a torre ameaçada, ou a que a defesa já
  segura) desde o grito do rival até a pancada (`show` = ameaça e pancada ainda não saiu); armada/de
  guarda ela fica com "ARMADA". Tamanho `defend_site_pixels`: ZERO = a carta NORMAL (10-03: a de 50×38
  ficou pequena e o ARMADA vazava — "jogo pra cel tem que ser grande").
- Lado: `defend_site_outward` true = pra fora (rumo à borda da tela); não cabe = vira. Vão
  `defend_site_gap`, empurrão `defend_site_nudge`. A torre é relida a 20 Hz (`_guard_at`).
- Tocar a própria torre atacada também defende (`_guard_tap`), o mesmo caminho do toque na carta.
- Avisos que vinham com a carta seguem: brilho/pulso quando dá, cinza com pips sem mana (toque treme
  a barra), MEDITANDO treme se meditando, dica DEFENDA ancora nela (`action_hints._button_rect`).
- Entregue SEM rodar: posição ao lado da torre não foi vista.
