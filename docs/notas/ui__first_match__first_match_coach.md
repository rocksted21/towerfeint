# Notas de `scripts/ui/first_match/first_match_coach.gd`

Comentario longo que nao cabe no `.gd` (2026-09-09). No codigo ficou o resumo
e um ponteiro `## ver ...#ancora`; aqui esta o texto completo.

<a id="cabecalho"></a>
## `cabecalho`

```
first_match_coach.gd — a GUIA DA PRIMEIRA PARTIDA.

─── POR QUE NAO E O tutorial.gd ───
O tutorial de sempre (scripts/ui/tutorial.gd) roteiriza a IA
(ritual_system._choose_enemy_order -> tutorial.enemy_order) e SEGURA O MUNDO
(Engine.time_scale = 0 em _update_lock). Os dois sao impossiveis numa partida
online:
  - nao ha IA pra roteirizar, o oponente e uma pessoa;
  - Engine.time_scale = 0 MATA a Fusion (ver o checklist do ONLINE no
    CLAUDE.md — ela roda num _process com delta escalado);
  - nao da pra travar a dock nem esticar o relogio do OUTRO jogador.

O pedido do usuario (2026-09-09): tirar o tutorial separado e ensinar na
PRIMEIRA PARTIDA de verdade do iniciante, "sem ser entediante pro player que
aceitou o desafio de jogar contra novato".

─── A RESPOSTA: UMA CAMADA ASSIMETRICA ───
Esta guia e COSMETICA e SO EXISTE NO CLIENTE QUE LIGOU:
  - le o estado local (game.turn_phase, game.towers, game.tower_rows...) e
    acende dicas em cima do halo da zona de construcao;
  - NUNCA muda regra, NUNCA chama Engine.time_scale, NUNCA manda nada pela
    rede, NUNCA trava um botao;
  - o oponente joga uma partida byte-a-byte identica a de sempre — o retrato
    que o host manda nao tem campo novo, e o cliente-veterano nem instancia
    esta classe.
A janela de leitura da iniciante ja existe de graca: a FASE DE DECISAO
(turn_phase.gd) para o mundo pros DOIS. A guia so decora essa janela.

─── DOIS NIVEIS: PADRAO x NOVATO ───
2026-09-09, 2a passada (pedido do usuario): a PLACA "ERGA SUA TORRE" virou o
aviso PADRAO da preparacao — substituiu o texto "POSICIONE SUA PRIMEIRA
TORRE" (no PrepSub de turn_zero_screen, removido) e vale pra TODO MUNDO. Por
isso o coach nasce em TODA partida (match_bootstrap, sem `if`), menos no
TUTORIAL antigo (que ja tem seta e caixa de acao).

O que e EXCLUSIVO do novato fica atras de MatchConfig.first_match_coached
(botao "PRIMEIRA VEZ" da tela de herói; o JOGAR normal zera a flag):
  - feint_suppressed(): esconde o MENTIR ate o jogo ensinar INTERROMPER
    (_feint_unlocked, virado num beat futuro). Sem saber que o oponente pode
    cancelar o ritual, blefar nao faz sentido — entao some de vez, invisivel
    mas guardando o espaco. Consumido por game.feint_coached_out(), chamado
    no dock (match_ui_hud, botao "feint") e no menu de contexto
    (tower_context_menu -> build_pair / TowerUpgradeIconRow /
    TowerActionPairRow via `include_feint`, + filtro dos botoes de texto).

─── ONDE NASCE / ONDE PULSA ───
Nasce em match_bootstrap, depois de _make_ui (so pra a CanvasLayer dela — layer
8 — ficar por cima da HUD). tick() e chamado do topo de
match_ui_hud._update_ui(), junto do turn_phase.tick — o unico ponto por onde
HOST e CLIENTE passam TODO quadro (o cliente nao roda match_loop). A placa
(build_call_plaque.gd) se anima sozinha no _process dela; tick() aqui so
avanca o estado dos beats.

─── ESTADO ───
Hoje so o BEAT 2 (placa "ERGA SUA TORRE"). `_built` aposenta o beat no
instante em que o time local tem torre no tabuleiro OU mandou uma ordem de
torre — e nunca mais volta. Os outros beats do cronograma (ouro, selo do OK,
assistir o combate, herói inimigo, interromper, ultimate) entram aqui como
novos metodos `<beat>_active()` + latch, um a um.
```

<a id="gold-lesson"></a>
## `gold-lesson` — a AULA DO OURO congela

```
2026-09-09 (usuário testou): a aula do ouro (gold_lesson_overlay) agora PARA
O MUNDO enquanto o número gira do valor antigo pro novo. holding_time()
devolve true enquanto lesson_active(); o match_loop segura a simulação do
mesmo jeito que o turno zero (NUNCA Engine.time_scale cru — na 1ª versão
isso fazia o herói recém-saído com a ordem da torre andar pro canto errado).
Ver docs/notas/ui__first_match__gold_lesson_overlay.md.
```

<a id="ordem-dos-beats"></a>
## `ordem-dos-beats` — o OBJETIVO virou a 1ª tela

```
2026-09-09 (usuário): a placa do OBJETIVO DO JOGO (etapa "spawn": "cada torre
gera uma tropa / marcha no núcleo / derrube e vença" + o filminho) saiu do
primeiro combate e virou A PRIMEIRA TELA DE TODAS — antes até do ERGA SUA
TORRE. "Temos que mostrar o objetivo do jogo logo de cara."

A cadeia agora é:  "" -> spawn -> wait_build -> watch -> wait_gold -> gold ...

  - spawn: entra na fase "prep" do turno zero, DEPOIS que a abertura (backdrop
    azul, layer 20) sai — tz.opening_cleared(). Mundo travado por
    combat_spawn_seconds; dock inteiro trancado (_watch_only_stage). O relógio
    da preparação NÃO corre enquanto isso (turn_zero_system.tick soma o delta
    de volta em _phase_until_ms) — senão o filminho comeria o tempo de pensar.
  - wait_build: combat_stage() devolve "" -> build_call_active() acende o ERGA
    SUA TORRE sozinho. Sai pra "watch" só quando: preparação acabou, torre
    erguida (_built), E a AULA DO OURO já passou (_gold_lesson_settled, com
    válvula de mandatory_timeout).
  - watch em diante: igual antes.

O headline da etapa "spawn" mudou de "FASE DE COMBATE" (mentia — ainda é
preparação) pra "COMO VENCER".
```

<a id="build-call-active"></a>
## `build_call_active`

```
A placa "ERGA SUA TORRE" esta acesa AGORA? Vale pra TODA partida (nao checa
first_match_coached — virou o aviso padrao da preparacao). `true` quando:
  - a guia esta ligada (TUNING.enabled) E o beat nao foi aposentado (_built:
    o time local ergueu ou mandou erguer a 1a torre) E a partida nao acabou;
  - E estamos na PREPARACAO do Turno Zero (turn_zero_system.phase == "prep")
    — um "turno antes" da 1a decisao, onde o texto "POSICIONE SUA PRIMEIRA
    TORRE" morava (pedido do usuario 2026-09-09) — OU numa janela de decisao
    normal com o dock aceso (turn_phase.planning_open()), caso ele tenha
    passado da preparacao sem construir.
O guard antigo de turn_zero_system.lane_dim saiu: a placa e uma CanvasLayer
por cima, nao escurece nada, entao aparecer JUNTO com a sombra da abertura e
o que o usuario pediu. Sem `secs`, sem timeout: volta em toda janela ate ele
construir.

2026-09-25: no layout SEM DOCK (anel no tabuleiro), tocar a celula vazia ou
apertar PASSAR (que abre o anel do caldeirao) nunca passava pelo
`touch_place_aim.armed()` acima — o anel intercepta o toque antes
(order_planning.gd, `board_ring.on_board_press`), entao a placa RITUAL DE
TORRE ficava acesa mesmo depois do jogador ja ter respondido ao convite. Guard
novo: `board_ring.is_open()` tambem apaga a placa, do mesmo jeito que o
fantasma da dock apaga. Cobre os dois toques (construir e PASSAR/caldeirao)
porque os dois abrem um anel.
```

## anel

2026-09-24: o TUTORIAL saiu da dock e foi pro anel no tabuleiro
(`BoardRingTuning.dock_in_tutorial` = false; ligar devolve a aula à dock).
Pedido dele: "arrume o tutorial, veja todas as mudanças e aplique lá".

O que a guia faz no anel (mesmas etapas, mesmas regras):
- **Trava:** o anel pergunta à guia antes de abrir. Casa vazia usa
  `menu_blocked`/`slot_locked` (só a torre base na 1ª torre; as quatro no
  MENTIR); torre sua só abre na etapa EVOLUIR (e ENVIAR/VENDER seguem apagados
  por `sell_coached_out`); CAPTURAR e PREPARAR passam por `ring_allows`, que nas
  etapas travadas só deixa o que `allowed_actions` libera. O PASSAR não abre o
  caldeirão numa etapa travada (e já some com `tutorial_input_locked`).
- **Setona:** 1ª torre → uma casa livre da zona (`_ring_build_hint`, só na aula;
  era o botão PORRADA pulsando). EVOLUIR → a torre; com o anel aberto, o pulso
  vai pra opção EVOLUIR (`BoardRing.option_rect("verb:upgrade")`), depois pra
  VERDADE da barra. MENTIR → casa livre; anel aberto → a torre base no anel;
  armada → o MENTIR da barra. INTERROMPER não mudou (o botão só trocou de canto).
- **Véu:** com o anel aberto numa etapa com escurecido, ele entra nos furos
  (`BoardRing.ring_rect`).
- Textos: a placa da 1ª torre já lia o texto do anel ("toque num lugar vazio /
  e escolha a torre"); EVOLUIR ("toque nela e evolua"), INTERROMPER e MENTIR
  servem como estão.
- A base do herói e o PREPARAR valem na aula também; fora das etapas travadas
  o PREPARAR é livre.

<a id="segura-o-dia"></a>
## `segura-o-dia` — a IA não mordia o MENTIR (2026-09-25)

Relato: "na hora de ensinar o mentir, a IA não está me cancelando". Causa lida
no código (não rodado): o blefe só vira `blue_project` quando o herói CHEGA na
casa; a mordida forçada ainda espera `tutorial_bite_delay_seconds` (4s) pro
blefe ser visto, e o herói vermelho tem que ir até lá. Com o campo quase vazio o
DIA fechava no piso de 5s (`CombatPhase.min_seconds`) antes do golpe — e no
`_advance_projects` da virada seguinte o blefe fechava como IGNORADO
(atordoamento no novato, aula quebrada).

Conserto: `holds_combat_for_bite()` — enquanto a etapa é `wait_bite` e o blefe
do jogador está de pé (ou o herói indo pra ele), `CombatPhase._should_settle`
não fecha o dia. O teto `max_seconds` (60s) continua valendo. Junto: a IA não
blefa enquanto a aula corre (`AiBrain._add_feint_options`), porque um blefe
dela de pé liga o FeintLock e recusa o INTERROMPER dela.

<a id="aula-do-core"></a>
## `aula-do-core` — cartões da carga (2026-09-25)

Cadeia nova do fim da aula:
`wait_interrupt -> charge_mine -> interrupt -> wait_feint -> charge_foe -> feint
-> wait_bite -> feint_bitten -> read_plate -> finale -> done`.
`PLATE_STAGES` (charge_mine, charge_foe, feint_bitten, read_plate) param o mundo
com tempo fixo e trancam o dock. `feint_bitten` só conta a partir do quadro em
que a cena do golpe (`freeze_until_ms`) acaba (`_bitten_card_ms`); antes disso
não segura nada. Sem mordida em `bite_wait_beats` a aula pula pro `read_plate`.
Detalhes e o "depois da aula" em `docs/notas/ui__first_match__coach_core_lesson.md`.
