# ui/first_match/combat_call_plaque.gd

## cabecalho

A **placa da FASE DE COMBATE** — parte 1 de 3 da aula do combate (2026-09-09).

**Por que existe:** em todos os playtests com amigos, ninguém entendeu a fase
de combate. Ficavam clicando pra erguer torre com o dock travado, sem perceber
que aquele momento é de LEITURA. O turno zero já ganhou sua placa ("ERGA SUA
TORRE"); o combate não tinha nada.

**O recorte da parte 1 (decisão do usuário):** falar SÓ que dá pra ver o que o
oponente está lançando, mais a renda por virada pra a fase não ficar vaga.
INTERROMPER (parte 2) e ULTIMATE (parte 3) vêm depois — despejar os três verbos
de uma vez é o mesmo excesso que confundiu o playtest.

**A cadeia** (a máquina mora em `first_match_coach._update_combat_lesson`):
`"" -> spawn -> wait_build -> watch -> wait_gold -> gold -> ...`

1. `"spawn"` — **A PRIMEIRA TELA DE TODAS** (2026-09-09, 2ª passada — o usuário
   testou: *"coloca essa janela como a primeirona, antes mesmo do ERGUER
   TORRE — temos que mostrar o objetivo do jogo logo de cara"*). Abre na fase
   `"prep"` do turno zero, DEPOIS que a abertura (backdrop azul, layer 20) sai
   (`tz.opening_cleared()`) e com a tela limpa (`_quiet_screen`: nada de menu
   de torre, modal ou mira de toque). **MUNDO PARADO** por
   `combat_spawn_seconds` (10s) — e o relógio da preparação não corre nesse
   tempo (`turn_zero_system.tick` devolve o delta pra `_phase_until_ms`), senão
   o filminho comeria o tempo de pensar. O dock inteiro fica trancado
   (`_watch_only_stage`). Headline **`COMO VENCER`** (era "FASE DE COMBATE",
   que mentia — ainda é preparação). Três linhas + a setona no núcleo
   (`core_arrow_marker.gd`) + a **janelinha do filminho** em laço
   (`combat_demo_film.gd`). Gate em `match_loop.process` igual ao turno zero —
   **nada de `Engine.time_scale` cru** ([[feedback_frozen_block_wall_clock]]).
1b. `"wait_build"` — não desenha placa (`combat_stage()` = ""), então o
   `build_call_active()` acende o **ERGA SUA TORRE** sozinho. Sai pra `"watch"`
   só quando: a preparação acabou, a torre foi erguida (`_built`) E a AULA DO
   OURO já passou (`_gold_lesson_settled`, com válvula de `mandatory_timeout`).
2. `"watch"` — solta o mundo e fica `combat_watch_seconds` (5,5s): "veja o
   ritual do oponente". **No meio da tela** — em cima do herói ficava ruim de
   ler (pedido do usuário).
3. `"gold"` — **na FASE DE CONSTRUÇÃO da virada seguinte** (2ª correção do
   usuário: *"é lá que ganha o ouro"*). Espera `planning_open()` — a janela de
   decisão com o dock já aceso — e a aula do ouro (`lesson_active`) sair da
   frente. Moeda + `game.TURN_INCOME` + "por virada".
3b. **TEXTO — REGRA DE OURO** ([[feedback_regra_de_ouro_texto_curto]]): o `{n}`
   das linhas vira o número VIVO (renda, custo real do upgrade). A palavra
   "Gold"/"ouro" SAIU de todo texto do tutorial (2026-09-09, usuário: *"põe a
   moeda de ícone GOLD que nós temos, mais intuitivo"*) — as etapas `gold`,
   `evolve` e `scheduled` ganham a **moeda `ui/icones/moeda.png`** (a MESMA do
   custo das torres no dock) colada automática no fim da última linha, sem
   token no `.tres` (`TODO TURNO` + `+10 🪙`; `EVOLUIR` + `Toque nela e
   evolua` + `30 🪙`; `AÇÃO AGENDADA` + `sai quando der 🪙`).

4. `"evolve"` — **na MESMA virada**, logo depois do ouro: o dinheiro que
   acabou de entrar é o que paga o próximo nível. Aponta a PRIMEIRA torre do
   jogador (marca AZUL — vermelha em cima da própria torre lê como ameaça) e
   mostra o custo REAL (`tower_system._tower_upgrade_cost`, nunca escrito à
   mão). Sai de cena no instante em que o jogador ABRE o menu da torre.
5. `"scheduled"` — emenda do EVOLUIR: mandar evoluir **sem ter o ouro todo**
   AGENDA a ordem, e ela sai sozinha quando o cofre der. A placa só abre quando
   isso acontece de verdade (`GoldLedger.can_pay` no pedido selado — a mesma
   conta do `beat_cycle`, "ORDEM PRÉ-MARCADA").
6. `"interrupt"` — **OBRIGATÓRIA**: espera o oponente estar lançando, para o
   mundo, aponta o ritual dele + o botão INTERROMPER (anel dourado) e só sai
   quando o jogador interromper de verdade. É ela que libera o MENTIR
   (`_feint_unlocked`).
7. `"feint"` — **OBRIGATÓRIA**, na fase de construção seguinte: sai quando o
   blefe for selado. O texto já entrega a troca inteira: *Finja um ritual /
   Mordeu? ele trava / Senão, você trava*. Ao ENTRAR, a guia solta
   **+`feint_grant` de ouro** (5) — a lição da AÇÃO AGENDADA deixa o novato sem
   caixa e a torre inicial fica a 20 de propósito, então o blefe não caberia no
   cofre. Ver `FirstMatchCoach._grant_stage_gold`.
   - **DOCK APAGADO, SÓ O MENTIR** (2026-09-09, print do usuário: PORRADA
     ficava acesa junto). `allowed_dock_slots()` devolve vazio nesta etapa.
     Como isso tira os botões de arquétipo, `order_planning._select_action`
     detecta `combat_stage() == "feint"` e JÁ chama `_start_tower_feint(
     feint_bluff_slot())` — o jogador clica MENTIR e sai fingindo construção
     da torre base; só falta clicar numa célula (sem isso, "MENTIR -> célula"
     caía no ramo "feint" sem alvo válido -> `_cancel_targeting` -> som de
     "Erro"; relato do usuário: "só funciona se clico no grid e depois no
     mentir").
   - **MENTIR PISCA** igual o INTERROMPER: `marker_active()` passou a incluir
     "feint", e `CoreArrowMarker._draw_button_ring` desenha o anel + a lavagem
     dourada por dentro (`button_ring_flash`) no botão. O efeito foi REFORÇADO
     ("é pra ele ver"): mais anéis, mais largos, moldura sempre acesa, compasso
     próprio `button_ring_hz`. Vale pros dois botões.
8. `"feint_bitten"` — **DOCK TRAVADO mas MUNDO ROLANDO** (2026-09-09, 3ª
   passada — o usuário: *"vc pausou o jogo eternamente aqui... quando ele morde
   você precisa deixar o jogo rolar"*): *ELE MORDEU / Atordoado 1 turno / Erga
   uma ELITE de graça*. Ao entrar: **+`feint_bitten_grant` (30)** no cofre e o
   dock trava só na ELITE (`feint_bitten_slots` = `melee_especial`) — mas o
   RELÓGIO CORRE: o jogador precisa VER o turno de atordoamento do oponente
   passar. Por isso `feint_bitten` NÃO está em `_stage_mandatory` (que congela)
   e sim só em `_action_gated_stage` (trava dock + placa acesa, sem freeze).
   Sai quando: a ELITE for selada (`_elite_ordered`), OU o stun acabar
   (`not _foe_stunned` — perdeu a janela, segue mesmo assim), OU a válvula
   `mandatory_timeout`. Antes dela, `wait_bite`: **a IA é obrigada a morder**
   (`force_ai_interrupt`, `AiBrain._add_interrupt_options`, placar 9999); sem
   carga/ouro a guia desiste depois de `bite_wait_beats` viradas.
9. `"finale"` — o **CARTÃO DE MISSÃO**: *ESSE É O TOWER FEINT / Coma a mente do
   oponente / e vença o jogo*. Mundo parado por `finale_seconds` (6s), dock
   trancado (`_watch_only_stage`), sem cronômetro. Ao entrar solta o **prêmio
   `finale_prize` (15)**. Depois dele → `"done"`: o coaching desliga
   (`combat_stage()` volta a "", `gate_active()` cai) e a partida vira de
   verdade — o MENTIR já está liberado (`_feint_unlocked`).

**DESVIO DO MENU:** a placa do combate herdou o `_menu_dodge_target` da placa da
preparação — a do MENTIR nascia POR CIMA do menu de contexto, que é justamente
onde a pessoa tem que clicar.

**ETAPAS OBRIGATÓRIAS** (`evolve`, `interrupt`, `feint`): sem cronômetro na
placa — quem as fecha é a AÇÃO do jogador, com o dock travado no botão certo
(ver [[coach_gate]]). Existe uma válvula de segurança (`mandatory_timeout`,
45s) pro caso de a ação não poder mais ser feita — sem ouro, sem carga, o
oponente parou de lançar — em vez de travar a partida.

**COR DA PLACA:** as etapas da fase de CONSTRUÇÃO (ouro, evoluir) saem na cor
do SEU time — "porque estamos na fase de construção" (pedido do usuário). As do
combate falam do oponente e saem na cor dele. E `build_call_active()` cala a
placa "ERGA SUA TORRE" enquanto qualquer etapa da aula está no ar: quem não
ergueu torre na preparação chegaria na construção com duas placas empilhadas.

**Etapas que PARAM o mundo:** `spawn`, `gold`, `evolve` (e `interrupt`). As
duas do meio acontecem DENTRO da janela de decisão, que é sustentada por um
congelamento "reveal" — por isso o gate em `match_loop` empurra o prazo do
CONGELAMENTO junto com o da janela: sem isso ele vencia durante a aula e
`TurnPhase` matava a janela como órfã no quadro seguinte.

**Etapas de espera** (`wait_gold`, `wait_evolve`, `wait_interrupt`) não
desenham nada — `combat_stage()` devolve "" nelas.

Toda etapa leva o **cronômetro regressivo** do lado, o mesmo da preparação (o
usuário gostou dele), com `combat_timer_warn_at` próprio — o da preparação (5s)
deixava a etapa inteira em âmbar.

**Texto sem pulso:** o véu do filminho escurece o campo, e uma frase
meio-transparente por cima do escuro vira cinza. A moldura respira, a palavra não.
Só no modo novato (`MatchConfig.first_match_coached`).

**Versões erradas (2026-09-09):** (1) disparava na borda decisão -> combate, um
turno DEPOIS. (2) a `"spawn"` abria no fim da preparação e ATROPELAVA a aula do
ouro — o usuário testou e pediu ela como a PRIMEIRA tela de todas, antes do
ERGA SUA TORRE (ver a etapa 1 acima).

**Reuso:** `extends BuildCallPlaque` — herda `_draw_plaque`, `_draw_corners` e
`_line` (halo + Ls de canto + texto com contorno) e sobrescreve só `_process`
e `_draw`.

Knobs: `first_match_coach_tuning.gd`, grupo "Placa: fase de combate".

## quebra de linha em duas passadas (2026-09-13)

A placa nasce do tamanho do texto, então frase longa = placa maior que a tela.
Agora o `_draw` quebra as linhas em `CoachChrome.wrap_lines` dentro de um laço
de DUAS passadas, porque a largura útil depende do cronômetro e o cronômetro
depende da altura da placa (`_stage_timer_width` devolve `max(dígito+pad,
altura da caixa)`), que por sua vez depende de quantas linhas o wrap gerou. A
1ª passada mede sem o cronômetro, a 2ª já desconta a largura real; se as duas
baterem, sai no `break`.

Largura útil = `vp.x - margem_esq - margem_dir - call_wrap_slack - 2*padding`,
menos `call_timer_gap + largura do cronômetro`.

A MOEDA passou a grudar na última linha JÁ QUEBRADA (`coin_line` é recalculado
dentro do laço); antes ia pro fim da frase original e sumia do lugar certo.
