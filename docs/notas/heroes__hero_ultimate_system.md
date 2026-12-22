# Notas de `scripts/heroes/hero_ultimate_system.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_ultimate_system.gd — motor genérico do ULTIMATE de herói (5º slot do
dock esquerdo, LeftDock/Slot_HeroSkill em MatchHUD.tscn). SUBSTITUI o
antigo RECUAR (escudo de 1 virada + tropas recuam 1 casa) — pedido do
usuário 2026-08-31: "esse nome merda de recuar"/"eu quero algo visual...
o próprio herói entrando em ação... vamos fazer história com esse jogo
pixel". Continua PURAMENTE DEFENSIVO no efeito (limpa a ameaça que ia
estourar o núcleo) — só a apresentação é o clímax visual da partida.

Este arquivo só cuida do que é IGUAL pros 4 heróis: carga do botão, escolha
de lane, entrada, AVANÇO do herói pela lane, quem está ao alcance de cada
golpe e o relógio dos golpes. O que CADA herói faz mora em
scripts/heroes/ultimates/*.gd (registro em scripts/data/hero_ultimates.gd),
a encenação (câmera/tremor/tarjas/faixa) mora em hero_ultimate_stage.gd e
os helpers de VFX em hero_ultimate_fx.gd — este motor não sabe nada de
orc/infernal/vampire/slime especificamente, nem desenha nada.

─── O CONTRATO DE UMA RECEITA (scripts/heroes/ultimates/*.gd) ───
Constantes (todas obrigatórias — o motor lê direto, sem `get`):
  TICK_COUNT     quantos golpes
  TICK_INTERVAL  segundos entre golpes
  LEAD_IN        respiro entre a tela descongelar e o 1º golpe
  TAIL           respiro depois do último golpe, antes da câmera voltar
  RADIUS_CELLS   alcance do golpe em COLUNAS a partir do herói
  ADVANCE_CELLS  quantas células ele anda durante o show (teto: 4, pedido
                 do usuário — "se tiver que andar ele anda até no máximo 4")
  HERO_SCALE     o quanto o sprite dele cresce durante o golpe
  ENTRY_DROP     de que altura ele DESPENCA na chegada, em pixel; 0 troca a
                 queda por materialização (ver _entry_progress) — é o "ele
                 pula lá ou teleporta, depende do herói" do pedido
Métodos:
  on_entry(game, state)                    a chegada, quando a tela solta
  run_tick(game, state, targets, index)    um golpe
  on_finish(game, state)                   o encerramento
`targets` já vem filtrado por time/vivo/lane/ALCANCE — nenhuma receita
precisa (nem deve) varrer game.troops sozinha: era exatamente isso que
fazia o dano "acontecer na tela toda" (bug relatado pelo usuário em
2026-08-31, a 1ª versão batia na lane INTEIRA, de ponta a ponta).

`game` é a referência de volta pro Node2D da partida — mesmo padrão de
RitualSystem/TowerSystem/MatchUI/EmoteSystem (ver seus cabeçalhos).
```

<a id="button-title"></a>
## `BUTTON_TITLE`

```
UM USO POR PARTIDA, LIBERADO O JOGO INTEIRO (pedido do usuário 2026-09-06:
"1 uso por jogo!!! se ele quiser usar quando ele quiser ele usa!! menos
travas... menos complicação"). Até aqui o botão só acendia quando o núcleo
chegava a 10 de vida (carga por dano recebido, a extinta
CHARGE_FULL_AT_CORE_HP) — na prática o jogador passava a partida olhando um
botão apagado e quase nunca chegava a apertar. Agora a ÚNICA trava é já ter
gastado — sem carga e sem mínimo de tropa. A única JANELA que sobrou é a
fase (ele acende no combate e dorme na decisão, ver
TurnPhaseTuning.ultimate_combat_only): isso não é uma trava de recurso, é
dizer QUANDO a pergunta que ele responde existe na tela.

Que ele é DEFENSIVO o jogo não explica com texto — explica usando (o herói
entra na coluna 1 e nada além do meio-campo leva golpe, ver ENTRY_COLUMN /
MAX_STRIKE_COLUMN). Decisão do usuário no mesmo pedido: "nem precisa avisar
que é defensivo, ele vai saber; se não souber vai testar e sabe na próxima".

O que o botão mostra é só o ESTOQUE: "1/1" enquanto tem, "0/1" depois, com
a moldura dourada rachando no uso — ver scripts/ui/hero_ultimate_seal.gd.
```

<a id="button-icon"></a>
## `BUTTON_ICON`

```
FUNCIONA PROS DOIS TIMES desde 2026-09-03 (pedido do usuário: "eh pra ele
ter o botão de ultimate dele tb"). Antes só existia "blue" (jogador local
vs IA) — a IA nunca chega a usar o dela (só dispara por clique de UI de
verdade, ver _try_ultimate), então na prática isto só passa a valer pro
VERMELHO quando ele é um CLIENTE ONLINE de verdade. Toda função abaixo que
lia campos "blue_*" direto agora recebe `team` e resolve o lado certo —
ver _forward_dir/_enemy_team/_strike_limit_col pro espelho de geometria
(o vermelho entra pela PRÓPRIA base e mira o lado oposto do mapa).

Ícone do botão (ver MatchUI._make_ui) — orbe azul, FALLBACK só: desde que
o usuário colocou "ultimate.png" em cada pasta de herói
(ui/icones/botoes_ui/<hero>/ultimate.png), button_icon(team) usa o do
herói de verdade; isto aqui só entra se aquele arquivo faltar.
```

<a id="entry-column"></a>
## `ENTRY_COLUMN`

```
Onde o herói entra: o COMEÇO da lane dele (pedido do usuário: "o herói vai
sempre ir para o início da lane dele e começar a skill"). Coluna 1, não 0 —
a 0 é a borda do próprio núcleo.
SEMPRE a coluna 1 — nunca escorrega pra frente atrás da ameaça (2026-08-31,
3ª rodada de ajustes: "essa é uma skill pra não perdermos o jogo, o herói
está começando o ultimate muito avançado, ele deveria começar no primeiro
grid da lane, pra defender mesmo"). Nascer adiantado economizava alguns
passos, mas deixava um corredor livre entre o núcleo e ele — e quem já
estivesse nesse corredor pontuava enquanto o show rolava, que é exatamente
a derrota que este golpe existe pra impedir.
```

<a id="hold-margin-cells"></a>
## `HOLD_MARGIN_CELLS`

```
Enquanto o golpe rola, todo inimigo que já está ATRÁS do herói (entre ele e
o núcleo azul) fica PRESO no lugar — ver _hold_the_line. É o complemento da
decisão acima: ele começa na porta, e o que já tinha passado da porta não
anda mais até o show acabar.

"preso" é o mesmo status do congelamento do Míssil Arcano do Lich e da torre
de alcance do vampiro (ver TroopMovement._move_troops): a tropa não anda,
mas continua lutando normalmente — não é invulnerabilidade nem exílio, é só
o pé colado no chão.
```

<a id="hold-refresh-seconds"></a>
## `HOLD_REFRESH_SECONDS`

```
Prazo do "preso", renovado todo frame enquanto o golpe roda. Curto de
propósito: assim ele expira sozinho logo depois do fim do show, sem ninguém
precisar lembrar de soltar a lane (_apply_status sempre fica com o MAIOR
prazo, então renovar nunca encurta nada).
```

<a id="freeze-seconds"></a>
## `FREEZE_SECONDS`

```
Duração do congelamento da chegada (ver ritual_system._begin_dramatic_freeze
e hero_ultimate_stage.gd, que é quem desenha a cena durante esse tempo).

É o PISO/padrão: herói já casado com a música dele (ver HeroUltimateBeatTuning)
tem a chegada esticada até a batida forte da faixa — a conta mora em
_entry_seconds e o valor de cada golpe fica em state.entry_seconds.
```

<a id="swingclock"></a>
## `SwingClock`

```
─────────────────── O GOLPE CAI NO QUADRO E NA BATIDA ───────────────────
(2026-09-07, pedido do usuário: "quando bater o sétimo frame da animação, o
efeito do ultimate dispara (...) cada ataque tem que respeitar o sétimo da
animação" + "cada música tem uma intro de uns dois segundos e então uma
batida forte".)

Dois relógios viraram um só:
 • QUADRO — o efeito/dano de cada golpe sai quando a folha de ataque ENTRA
   no quadro do contato (HeroSwingClock, alimentado por impact_frames.gd:
   Gorlas = 7 de 9). O motor marca o instante em que o golpe começou
   (state.swing_at) e o renderer desenha o quadro que ESTE relógio manda —
   ver swing_pose_frame e match_renderer._draw_hero.
 • BATIDA — o pouso do herói acontece no downbeat da música dele e cada
   golpe seguinte cai numa batida (HeroUltimateBeatTuning). Herói sem
   número anotado ali continua no ritmo antigo da própria receita.
```

<a id="cols-half"></a>
## `COLS_HALF`

```
Coluna mais avançada em que o golpe ainda causa dano — METADE do tabuleiro
(2026-08-31, pedido do usuário: "o dano é na tela toda? até perto do
respawn do inimigo? acho que deveríamos deixar o dano somente até a metade
do mapa"). É um teto ABSOLUTO, por cima do alcance da receita: mesmo que o
herói termine o avanço com o braço alcançando mais adiante, nada além do
meio-campo leva golpe. O ultimate é defensivo — ele não vai bater na porta
do respawn inimigo.

COLS é 11 (ver arcane_feint_match.gd), então a metade é a coluna 5. Isto é
sempre medido a partir da base do AZUL (x=0) — pro vermelho o espelho é
`_strike_limit_col("red")`, nunca este valor cru.
```

<a id="bloco-10"></a>
## `bloco-10`

```
─── espelho de geometria (2026-09-03, ultimate pro vermelho) ───

Tudo abaixo mede o tabuleiro a partir da base do AZUL (x=0, cresce rumo ao
vermelho). O vermelho faz tudo IGUAL, só que de trás pra frente: entra
perto da PRÓPRIA base (x=COLS-1) e mira o lado oposto do mapa. Em vez de
duplicar cada função com um "if team == red" espalhado, estes 3 helpers
concentram o espelho — o resto do arquivo só multiplica por `dir` ou troca
min/max por eles.
```

<a id="forward-dir"></a>
## `_forward_dir`

```
+1 = anda/mira rumo a x CRESCENTE (azul, em direção ao núcleo vermelho);
-1 = anda/mira rumo a x DECRESCENTE (vermelho, em direção ao núcleo azul).
Guardado em `state.dir` na criação (ver _begin) — as 4 receitas também
leem de lá pra espelhar leque/onda/direção sem precisar saber nada de
time (ver orc_ultimate.gd/_spawn_wave_fan e as outras).
```

<a id="strike-limit-col"></a>
## `_strike_limit_col`

```
Coluna-limite ABSOLUTA do golpe de `team` — meio-campo medido a partir da
PRÓPRIA base, nunca do lado do respawn inimigo (mesma regra de sempre, ver
MAX_STRIKE_COLUMN). Azul mede a partir de x=0 (limite pra CIMA); vermelho
espelha a partir de x=COLS-1 (limite pra BAIXO).
```

<a id="last-swing-seconds"></a>
## `LAST_SWING_SECONDS`

```
Quanto tempo o herói segue em pose de ATAQUE depois de um golpe. O piso de
meio segundo é o que deixa o último golpe TERMINAR; entre golpes o valor
real é o próprio TICK_INTERVAL da receita, então a pose nunca pisca no meio
da sequência. Fora dessa janela ele volta a ficar parado — sem isto ele
continuava socando o ar no fim do golpe (2026-08-31, pedido do usuário:
"no finalzinho todos eles fazem metade de uma animação de ataque sendo que
não existe mais efeito de golpe").
```

<a id="entry-move-seconds"></a>
## `ENTRY_MOVE_SECONDS`

```
Quanto dura a CHEGADA do herói (queda ou materialização, ver ENTRY_DROP de
cada receita e _entry_progress). Contado pra TRÁS a partir do fim da pausa:
ele fica pendurado/apagado o resto do congelamento e pousa exatamente no
frame em que o mundo volta a andar.
```

<a id="in-preparation"></a>
## `in_preparation`

```
FORA DA TELA DE PREPARAÇÃO (Turno Zero) — pedido do usuário 2026-09-06:
"remova ele da tela de preparação". Ali ninguém tem tropa em campo pra
limpar (o golpe é a última linha de defesa, ver ENTRY_COLUMN), o relógio da
partida nem começou, e um botão piscando no meio da montagem do tabuleiro
só rouba o olho de onde a decisão realmente está. O botão SOME (não fica
cinza: apagado ele ainda promete alguma coisa) e volta inteiro na 1ª
batida.

Vale pros DOIS lados: como é `holding_time()` do próprio Turno Zero, o
CLIENTE online usa a mesma resposta — a fase dele vem sincronizada do host
(ver turn_zero_system.apply_net/client_tick), então o botão some e volta na
mesma hora nas duas telas.
```

<a id="is-available"></a>
## `is_available`

```
Pode acender/aceitar clique AGORA? Três coisas: tenho o uso, não estamos na
preparação, e é a JANELA dele — o combate (2026-09-06, ver
TurnPhaseTuning.ultimate_combat_only; na fase de decisão o botão fica
apagado, como o INTERROMPER).

Ponto único: a UI (MatchUI._update_hero_skill_button) e as duas portas de
disparo (_try_ultimate local, net_match no host pro clique do cliente) leem
desta função. Foi assim que a regra do "um uso" não virou três regras
parecidas em três arquivos.
```

<a id="ai-ultimate-min-enemy-bodies"></a>
## `AI_ULTIMATE_MIN_ENEMY_BODIES`

```
A IA (vermelho) deve soltar o ultimate AGORA? Gatilho simples e legível:
núcleo dela já no aperto (AI_ULTIMATE_CORE_HP) E pelo menos 2 tropas
inimigas na lane pra o golpe valer a pena. Fora disso ela guarda.
Chamada de ritual_system._choose_enemy_order antes das duas IAs (fácil e
difícil), então vale nas duas dificuldades.

O aperto de núcleo ficou AQUI porque o JOGADOR não tem mais essa trava (ver
BUTTON_TITLE): sem isto a IA soltaria o dela no primeiro turno com 2 tropas
em campo, que é o oposto de um golpe de última linha.
```

<a id="ultimate-index-for-team"></a>
## `_ultimate_index_for_team`

```
Índice do golpe escolhido no loadout (ver HeroUltimates.LOADOUT) pro herói
de `team` — MatchConfig.player_ultimate_index é a escolha do AZUL (sempre
local, feita na tela de herói dele); a do VERMELHO vem de
MatchConfig.ai_ultimate_index, mandada pelo cliente no lobby junto com o
herói (ver NetManager.send_client_hero / lobby_screen
._on_client_hero_received) — a IA nunca usa isto (só dispara por clique de
UI de verdade, ver _try_ultimate).
```

<a id="button-icon-2"></a>
## `button_icon`

```
Ícone do botão do herói de `team` (ver MatchUI._make_ui) — pedido do
usuário 2026-09-03: "esse ultimate.png deve ser o fundo de cada botão de
ultimate, cada um tem o seu". BUTTON_ICON (o orbe genérico) é só o
FALLBACK, pra nunca ficar sem ícone se algum arquivo faltar.
```

<a id="bloco-20"></a>
## `bloco-20`

```
JANELA DO ULTIMATE: só no COMBATE (2026-09-06, ver
TurnPhaseTuning.ultimate_combat_only). Ele deixou de ser guardado pra
fase seguinte com `_buffer_out_of_phase` — guardar existe pras ordens da
janela de decisão, que são compromissos; o ultimate é resposta ao que
está na tela AGORA, e um clique guardado disparando dois segundos depois
gastaria o único uso da partida num campo que já mudou. Fora da janela
ele simplesmente não sai. Na prática este ramo quase nunca roda: o botão
fica DESABILITADO fora do combate (MatchUI._update_hero_skill_button) e
botão desabilitado não emite `pressed` — isto aqui pega o atalho de
teclado e o clique que chega no exato quadro da virada de fase.
```

<a id="bloco-21"></a>
## `bloco-21`

```
`is_available` e não `is_ready`: durante a PREPARAÇÃO o botão nem está na
tela (ver in_preparation), mas o atalho/rebind de teclado chega aqui do
mesmo jeito — e um Ult gasto antes da primeira batida seria a partida
inteira sem ele.
```

<a id="bloco-22"></a>
## `bloco-22`

```
CLIENTE online: não decide nada sozinho — manda a intenção pro host,
igual toda outra ordem do vermelho (ver net_match.client_send_click /
_translate_intent, case "hero_ultimate"). Como `_local_build_team()`
só devolve "red" quando isto é mesmo o cliente, este ramo nunca
dispara em solo/vs-IA nem no host.
```

<a id="bloco-23"></a>
## `bloco-23`

```
USO INSTANTÂNEO (pedido do usuário 2026-09-05): antes o Ult só selava
`queued_order`/`order_sealed` e esperava `_start_beat` da PRÓXIMA virada
pra de fato disparar (`arcane_feint_match._consume_blue_queued_order`) —
na prática o jogador clicava no momento de aperto, morria esperando o
turno virar, e o Ult nunca chegava a salvar ninguém. Igual ao
INTERROMPER (ver order_planning.gd, bloco "interrupt"), agora dispara
`_begin_order` na hora do clique, sem fila nem espera de turno.
`_begin_order("hero_ultimate")` já consome a ação e finaliza sozinho
(`_finish_order`) — não depende de `game.blue_active` como MOVE/
INTERROMPER, então não há "herói ocupado" a checar aqui.
```

<a id="pick-threat-lane"></a>
## `_pick_threat_lane`

```
A lane MAIS AMEAÇADA — não a mais cheia. Uma lane com 2 tropas encostadas no
núcleo é pior que uma com 6 ainda saindo da base inimiga: o ultimate existe
pra apagar o incêndio que está NA PORTA. Peso = quanto a
tropa inimiga já andou rumo ao MEU núcleo.
game.troop_lanes já cobre os 3 layouts de mapa (clássico, +rodapé/+topo,
lane larga — ver map_layout.gd), então isto funciona nos 3 sem precisar
saber qual está ativo. Lane vazia/empate: a primeira da lista, nunca quebra
mesmo sem tropa nenhuma em campo.
```

<a id="progress"></a>
## `progress`

```
Progresso rumo ao MEU núcleo: pro azul isso cresce quando x
BAIXA (o vermelho vem de x alto rumo a x baixo, ver COLS - x);
pro vermelho cresce quando x SOBE (o azul vem de x baixo rumo a
x alto — o espelho exato).
```

<a id="center-lanes"></a>
## `_center_lanes`

```
Lanes em que o ultimate PODE acontecer: só as do miolo do tabuleiro
(2026-08-31, pedido do usuário: "o herói está muito ao norte, quase colado
nas torres norte, deveria ser bem ao meio"). No mapa clássico são as duas
rotas centrais; no de campo único é a faixa larga inteira. Os flancos (rota
do TOPO, fileira 0, e a do RODAPÉ, fileira 7) ficam de fora de propósito:
são as fileiras coladas nas zonas de construção, e é justamente ali que o
herói aparecia "colado nas torres". Mesma escolha de par central que
game._next_wave_lane já faz.
```

<a id="entry-row"></a>
## `_entry_row`

```
Em que FILEIRA (float) o herói pousa. No mapa clássico é a própria lane —
3 ou 4, que já são o meio do tabuleiro de 8 fileiras. No de campo único a
"lane" é só um id (FIELD_LANE = fileira 2, o TOPO da faixa) e a tropa
escorrega por FIELD_SPAN fileiras abaixo dela: usar o id cru punha o herói
na fileira 2, encostada na zona de construção de cima — era EXATAMENTE o
"muito ao norte" que o usuário viu. Aqui ele vai pro CENTRO da faixa (2 +
3/2 = 3,5), que é o meio de verdade. Fileira fracionária não é problema: a
posição do herói no ultimate é contínua (ver `row` no estado).
```

<a id="targets-in-reach"></a>
## `_targets_in_reach`

```
Quem está ao alcance do golpe AGORA — reconsultado a cada golpe, porque os
golpes anteriores já mataram gente e o herói já andou uma célula. Este
filtro é a resposta ao "o dano tá ocorrendo na tela toda": alcance em
COLUNAS a partir do herói (RADIUS_CELLS da receita) e em FILEIRAS
(ROW_REACH), não a lane inteira.
```

<a id="begin"></a>
## `_begin`

```
Chamado pela ordem da virada (ver ritual_system._begin_order, case
"hero_ultimate"). O herói aparece no começo da lane escolhida — sem
pathfinding: o golpe é raro demais (1x por partida) pra vir com o risco de
travar atravessando um tabuleiro cheio de torre e tropa. O que ele ANDA de
verdade é durante o show, deslizando livre pela lane (ver _advance).

O congelamento é o mesmo mecanismo do INTERROMPER/RELÍQUIA
(ritual_system._begin_dramatic_freeze), com kind PRÓPRIO "ultimate": isso
mantém o véu/zoom da relíquia (MatchUI._update_event_dim_and_zoom, que só
conhece "event"/"cancel") fora do caminho, e deixa a câmera inteira nas
mãos da encenação daqui (ver hero_ultimate_stage.gd) — sem os dois
brigando pelo mesmo Camera2D.
```

<a id="bloco-30"></a>
## `bloco-30`

```
Grito do ult (ver HeroAnthems.ultimate_track_of / MusicManager.
begin_ultimate_stinger — nó "Ultimate" dentro do HeroMusicGroup de cada
herói em MusicManager.tscn, 2026-09-02): a trilha de fundo CALA (fade
curto) e a faixa do herói entra no lugar dela, tudo dentro de
begin_ultimate_stinger, sem `await` aqui pra não travar _begin.

NADA TOCA POR CIMA (2026-09-07, pedido do usuário: "vamos tirar o efeito
do Tempo_Stop.mp3, inclusive o efeito de diminuição de som — eu quero que
a música do ultimate entre no volume real dela"). Saíram os dois: o
AudioManager.play_ui("TimeStop") que abria o golpe e o duck da música no
congelamento (ver ritual_system._begin_dramatic_freeze, que agora pula o
kind "ultimate"). A faixa foi mixada nota a nota — ela entra crua, no dB
que o slider de Options escolheu.
SEM O ABAFADOR (2026-09-07, pedido do usuário: "remova o efeito de auto
filter que corta as frequências de 3 kHz na hora do ultimate"). O corte de
agudos é do APAGÃO TOTAL (ver AudioManager.set_blackout_filter) e dura
vários turnos — se um ultimate cai dentro desse período, a faixa dele, que
foi mixada nota a nota, chega abafada no ouvido do jogador. O golpe tem
prioridade: o filtro sai agora e volta no fim (ver _finish), se o apagão
ainda estiver de pé.
```

<a id="cell"></a>
## `cell`

```
A célula INTEIRA continua existindo (game.blue_cell/red_cell é Vector2i
e o resto do jogo lê ela) — mas durante o golpe quem manda na posição
de verdade é o par col/row contínuo abaixo, e a célula é só o
arredondamento dele.
```

<a id="empty-path"></a>
## `empty_path`

```
Corta qualquer caminho que o herói ainda estivesse andando (ex.: a
caminho de construir/capturar/profanar torre) — sem isto o path
sobrevivia à chegada e _move_heroes/_advance_hero continuava arrastando
o herói pelo caminho ANTIGO no frame seguinte, brigando com a posição
nova e travando o herói visualmente (bug 2026-08-31, "o herói buga e
fica travado"). O ritual que ele largou pra trás é tratado por
ritual_system._maybe_abandon_departed_project (chamada em _begin_order
antes daqui) — vira pausa recuperável, não fica órfão.
```

<a id="bloco-33"></a>
## `bloco-33`

```
ÍNDICE do golpe escolhido (loadout, ver HeroUltimates.LOADOUT) — junto
com `hero` é tudo que falta pro CLIENTE reconstruir uma receita local
equivalente pra encenação (ver net_match.gd _apply_hero_ultimate). Sem
isto ele só saberia o herói, não QUAL dos golpes dele está rolando.
```

<a id="bloco-34"></a>
## `bloco-34`

```
Sentido de marcha/mira: +1 = x crescente (azul, rumo ao núcleo
vermelho), -1 = x decrescente (vermelho, rumo ao núcleo azul). As 4
receitas leem isto (ver orc_ultimate.gd etc.) pra espelhar leque/
onda/direção sem precisar saber nada de time.
```

<a id="bloco-35"></a>
## `bloco-35`

```
Posição CONTÍNUA do herói (coluna/fileira em unidades de grid, não
pixel). É ela que o desenho, a câmera, os alvos e os efeitos usam —
`cell` é só o arredondamento pro resto do jogo (2026-08-31, pedido do
usuário: "deixar o herói solto aí, sem esse movimento travado").
```

<a id="bloco-36"></a>
## `bloco-36`

```
Instante (no relógio do golpe) em que o PRÓXIMO golpe começa, e em que
instante o golpe de agora começou (-1 = nenhum no ar). O efeito não sai
em nenhum dos dois: sai quando a animação chega no quadro do contato,
swing_at + SwingClock.impact_delay — ver _run_strikes.
```

<a id="bloco-37"></a>
## `bloco-37`

```
Quanto dura a chegada DESTE golpe (a intro da música do herói, ou o
FREEZE_SECONDS de sempre). Guardado no estado porque o cliente online
recebe o dicionário pronto e precisa animar a queda com o mesmo prazo
(ver _entry_progress).
```

<a id="bloco-38"></a>
## `bloco-38`

```
CARGA: o que a receita quiser fazer AINDA COM O MUNDO PARADO, entre o
cartão sair e a batida forte. Só a Lumali usa hoje (ela anda pela lane
arremessando gosma, ver slime_ultimate.on_charge); as outras três não
declaram o método e nada acontece.
```

<a id="bloco-39"></a>
## `bloco-39`

```
SEM A RISADA (2026-09-07, pedido do usuário: "tire esse efeito sonoro de
uma risada que tem no Gorlas"). A voz do herói abria a cena aqui — fazia
sentido quando a música só entrava um segundo depois. Agora a faixa do
ultimate começa NESTE mesmo instante (ver MusicManager.
ULTIMATE_SILENCE_WAIT_SECONDS = 0) e a intro dela é trabalhada nota a
nota: uma risada por cima é ruído em cima de um arranjo pronto.

A fala continua viva onde ela é a piada e não o estorvo: quem morde o
blefe leva a risada na cara (ver ritual_system, play_hero_taunt).
```

<a id="process-ticks"></a>
## `_process_ticks`

```
Chamado todo frame por game._process, DEPOIS do corte por congelamento — ou
seja: enquanto a tela está parada na chegada, este relógio não anda (é o
que faz o 1º golpe esperar a cena da entrada terminar em vez de estourar
por trás do quadro parado).

O relógio é acumulado em `delta`, não em Time.get_ticks_msec: a 1ª versão
marcava um "até tal instante" absoluto no _begin e o golpe do Vampiro
(1,2s no total) VENCIA inteirinho dentro dos 1,4s de congelamento — o
estado era limpo antes do primeiro golpe rodar, e o ultimate dele "não
fazia absolutamente nada" (relatado pelo usuário em 2026-08-31). Com o
relógio em delta isso não tem como acontecer de novo, seja qual for a
duração da receita.
```

<a id="bloco-41"></a>
## `bloco-41`

```
Fora do `match` de propósito: a lane fica travada em TODA fase em que o
mundo anda, inclusive na saída de cena — soltar a marcha enquanto a
câmera volta pro lugar seria devolver a corrida justamente no instante em
que ninguém está olhando pra lane.
```

<a id="open-show"></a>
## `_open_show`

```
Primeiro frame com o mundo andando de novo: a tela acabou de descongelar,
a câmera abre um pouco e a receita solta a chegada dela (o pulo do Orc, o
teleporte do Infernal…). O primeiro golpe vem LEAD_IN segundos depois, pro
impacto da entrada respirar antes.
```

<a id="bloco-43"></a>
## `bloco-43`

```
Teto do passeio: no máximo ADVANCE_CELLS à frente de onde ele pousou, e
nunca além do meio-campo (mesmo teto do dano, ver
_strike_limit_col/_beyond_strike_limit) — minf pro azul (limite é um
TETO, x não pode passar dele), maxf pro vermelho (limite é um PISO, ele
anda em x decrescente).
```

<a id="bloco-44"></a>
## `bloco-44`

```
─────────────────────── O COMPASSO DO GOLPE ───────────────────────
Quatro contas curtas, todas lidas de HeroUltimateBeatTuning + HeroSwingClock.
Herói SEM número de música anotado cai no comportamento antigo (cadência da
própria receita) — é assim que dá pra acertar um herói por vez sem mexer nos
outros, que foi como o usuário pediu.
```

<a id="entry-seconds"></a>
## `_entry_seconds`

```
Quanto dura a CHEGADA: até a batida forte da música do herói, se ele já
estiver casado com ela; senão o congelamento fixo de sempre. O silêncio que
o MusicManager deixa antes de soltar a faixa (ele para a trilha, respira e
só então toca) entra na conta — sem ele o herói pousaria antes da música
sequer começar.
```

<a id="card-seconds"></a>
## `_card_seconds`

```
Segundos de um golpe pro outro: a batida da música, ou o TICK_INTERVAL da
receita pra quem ainda não foi sincronizado.
Quando o cartão sai e o herói pousa — o fim da abertura, salvo quem tem
número próprio.
```

<a id="first-swing-at"></a>
## `_first_swing_at`

```
Quando o PRIMEIRO golpe começa, contado do instante em que o mundo volta a
andar (= o pouso, = a batida forte da música).

Sincronizado: o CONTATO tem que cair na batida seguinte, então o braço
precisa começar a subir `impact_delay` ANTES dela. Não sincronizado: o
LEAD_IN da receita continua sendo o respiro entre o pouso e o golpe, como
sempre foi.
```

<a id="target"></a>
## `target`

```
O primeiro CONTATO cai em `downbeat + lead_in_beats` da música; o relógio
do golpe começa quando a abertura fecha. A conta é a distância entre os
dois — e ela vale pros dois casos sem ramo especial: no herói que pousa NO
downbeat (abertura = downbeat) sobra `lead * beat`, exatamente como antes;
na Lumali, que fecha o cartão 2,1s antes da batida, sobram os 2,1s de
passeio plantando bomba.
```

<a id="client-advance-clock"></a>
## `client_advance_clock`

```
CLIENTE ONLINE: anda com o relógio do golpe entre dois retratos do host
(ver net_match._client_tick). O host reancora `clock` em todo retrato, então
isto nunca "inventa" tempo — só preenche os buracos pro sprite não pipocar no
ritmo da rede. Nenhum golpe sai daqui: quem chama run_tick é só o host.
```

<a id="swing-pose-frame"></a>
## `swing_pose_frame`

```
QUE QUADRO DA FOLHA DE ATAQUE DESENHAR AGORA — lido por
match_renderer._draw_hero. -1 = "não é comigo, desenhe como você desenharia"
(a chegada, por exemplo, continua sendo o laço solto de sempre: ali ele está
mergulhando, não golpeando).

É a outra ponta de _run_strikes: o motor decidiu que o golpe começou em
`swing_at` e que o efeito sai no quadro do contato; aqui o desenho obedece o
MESMO relógio, e é só por isso que os dois batem.
```

<a id="bloco-51"></a>
## `bloco-51`

```
A cena NÃO baixa aqui: a câmera segura mais OUTRO_SECONDS em cima
dele (é _finish quem chama stage.close), pro fecho da receita
acontecer com o herói ainda em quadro em vez de com a câmera já
voltando pro tabuleiro.

E o fecho ganha UMA estocada própria: a essa altura a janela de
ataque do último golpe já venceu (ver LAST_SWING_SECONDS) e o
herói estaria parado enquanto o efeito final estoura sozinho.
Quem segura a POSE desse golpe é o ramo "outro" de
hero_is_striking (o relógio zera na troca de fase logo abaixo,
então não dá pra marcar em attack_until).
```

<a id="bloco-52"></a>
## `bloco-52`

```
Pose de ataque garantida pelo gesto INTEIRO (contato + recuperação),
com piso de meio segundo
DEPOIS do contato — o tempo de o braço descer. Medido do começo do
golpe porque é aqui que ele começa; antes isto era medido do impacto,
que era o único instante que existia.
```

<a id="hold-the-line"></a>
## `_hold_the_line`

```
Prende no lugar quem JÁ PASSOU do herói. Renovado todo frame do golpe: o
que está entre ele e o núcleo azul não dá mais um passo até o show acabar
(ver HOLD_MARGIN_CELLS pro porquê). Sem isto, o herói entrando na coluna 1
ainda deixava marchar quem estivesse na coluna 0 — e uma tropa que pontua
no meio do ultimate é a partida perdida com o golpe salvador na tela.

Só a lane do golpe, e só quem está atrás: quem está na frente dele é
problema das cacetadas, não do freio.
```

<a id="bloco-54"></a>
## `bloco-54`

```
"já passou" o herói rumo ao MEU núcleo: pro azul é x MENOR (mais
perto do próprio núcleo que o herói); pro vermelho é x MAIOR — a
mesma conta (troop_x - col) * dir cobre os dois, `dir` já carrega o
espelho (dir=1 reproduz a comparação original bit a bit).
```

<a id="advance"></a>
## `_advance`

```
O avanço pela lane, agora CONTÍNUO (2026-08-31, pedido do usuário: "que
acha da gente deixar o herói solto aí? sem esse movimento travado?"). Antes
era um pulo de célula inteira entre um golpe e outro — a mesma marcha em
grid do resto do jogo, que no meio de um golpe cinematográfico ficava dura.
Agora ele desliza em pixel, e a célula inteira (game.blue_cell) só
acompanha por arredondamento.

A VELOCIDADE não é uma constante nova: sai da própria receita — o tanto que
ela quer andar dividido pelo tanto de tempo que ela dura. Assim o Infernal
(1 célula em ~3,7s) fica praticamente plantado e o Slime (4 células em 3s)
atravessa correndo, sem ninguém precisar afinar dois números em sincronia.

Só anda enquanto tem alguém À FRENTE: sem isso ele andaria os 4 grids
sempre, inclusive pra LONGE do pelotão vivo atrás dele, terminando o golpe
socando o vazio.
```

<a id="bloco-56"></a>
## `bloco-56`

```
NÃO chama MusicManager.end_ultimate_stinger() aqui — pedido do usuário
2026-09-02 v5: "quando o ultimate acaba a música sai, é pra deixar
rolar". A encenação visual (stage.close()) costuma terminar ANTES do
clipe de música acabar de tocar; cortar a trilha aqui cortava o grito
no meio quase sempre. Agora quem decide a volta pro contexto de antes
é o fim NATURAL do próprio áudio (ver MusicManager.begin_ultimate_stinger,
que conecta isso sozinho).
```

<a id="hero-draw-offset"></a>
## `hero_draw_offset`

```
Deslocamento em PIXEL do sprite do herói durante o golpe (ver
match_renderer._draw_hero). A célula lógica pula de 32 em 32; isto é o que
faz ele DESLIZAR entre elas e dar a estocada a cada golpe em vez de
teleportar de quadrado em quadrado.
```

<a id="t"></a>
## `t`

```
Ele fica PENDURADO no ar em cima da lane enquanto a faixa entra e a
câmera fecha, e só DESPENCA no fim da pausa — pousa no mesmo instante
em que o mundo volta a andar, que é quando a receita solta o estouro
da chegada (ver _open_show). (1-t²) em vez de linear: queda com
gravidade, não descida de elevador.
```

<a id="cell-2"></a>
## `cell`

```
A DIFERENÇA entre onde ele está de verdade (col/row contínuos) e a célula
inteira em que o renderer o ancora. É isto que tira o movimento do grid:
a célula pula de 32 em 32, este resto devolve os pixels do meio — e, na
fileira fracionária do campo único (3,5), também a meia célula em Y.
```

<a id="entry-progress"></a>
## `_entry_progress`

```
0 → 1 no fim da pausa da chegada. Sai do relógio REAL da encenação (ver
HeroUltimateStage.age): durante o congelamento o Engine.time_scale é 0 e o
relógio do jogo não anda, mas o desenho continua rodando — é exatamente
isso que faz o herói ser a ÚNICA coisa em movimento num quadro parado.
```

<a id="hero-is-striking"></a>
## `hero_is_striking`

```
O herói está de fato GOLPEANDO agora? Lido por match_renderer._draw_hero pra
escolher entre a pose de ataque e a de parado. Sem isto ele seguia socando
durante o rabo do golpe e a saída de cena, quando já não sai efeito nenhum
(2026-08-31, pedido do usuário: "no finalzinho todos eles fazem metade de
uma animação de ataque sendo que não existe mais efeito de golpe").
A chegada conta como ataque de propósito: é a pose de mergulho com que ele
despenca na lane.
```

<a id="targets-behind"></a>
## `targets_behind`

```
Quem ficou pra TRÁS do herói nesta lane — exatamente o pelotão que
_hold_the_line está segurando. Existe pro fecho de uma receita poder virar
e limpar o que passou por ele (ver OrcUltimate.on_finish): é o único golpe
do ultimate que mira o lado do PRÓPRIO núcleo, e por isso não sai do filtro
normal de alcance, que é sempre em volta do herói.
```

<a id="wants-echo"></a>
## `wants_echo`

```
Hora de soltar mais um clone do rastro? (ver hero_ultimate_echo.gd). O
relógio é o do JOGO (animation_clock), igual ao eco de fúria da tropa —
com o mundo congelado na chegada ele para junto, que é o certo: rastro num
quadro parado não é rastro.
Só enquanto ele está de fato golpeando/avançando; parado, um rastro saindo
de baixo dele lê como bug de renderização.
```

<a id="hero-draw-scale"></a>
## `hero_draw_scale`

```
O quanto o sprite dele cresce durante o golpe — o "herói entrando em ação"
do pedido do usuário precisa ser visível no PRÓPRIO herói, não só no
estrago em volta. Cada receita escolhe o quanto (o Orc incha mais que o
Infernal, ver HERO_SCALE em cada uma).
```

<a id="bloco-65"></a>
## `bloco-65`

```
Herói de ENTRY_DROP zero não cai: ele SE MATERIALIZA (o Infernal acende
no lugar, ver a receita dele). Sem queda pra animar, quem dá o movimento
na pausa é o corpo tomando forma — cresce de quase nada até o tamanho
cheio no mesmo instante em que os outros pousariam.
```

<a id="bloco-66"></a>
## `bloco-66`

```
INTRO DA MÚSICA: pendurado no ar esperando o downbeat, ele PULSA em cada
batida da introdução em vez de ficar uma foto parada (a espera do Gorlas
dura ~2,4s — ver _entry_seconds). É o mínimo pra a espera ter pulso; a
cena de abertura de verdade (retrato/faixa entrando nesses mesmos tempos)
ainda vai ser desenhada por cima disto.
```

<a id="entry-beat-pulse"></a>
## `_entry_beat_pulse`

```
1 no estalo de cada batida da intro, caindo pra 0 até a próxima. Conta pra
TRÁS a partir do downbeat (o instante do pouso), que é o único tempo que a
gente conhece com certeza: as batidas anteriores são ele menos 1, 2, 3
intervalos. Zero pro herói não sincronizado — sem música anotada não há
batida pra acompanhar.
```

<a id="phase-left"></a>
## `phase_left`

```
Fração que falta pra PRÓXIMA batida: vale ~1 logo DEPOIS de uma batida e
vai a 0 chegando na seguinte. O estalo é o primeiro quarto de cada tempo,
apagando dali até o próximo — é o que dá o "tum... tum... tum" no corpo
dele em vez de um tremor contínuo.
```

<a id="clicou-ultou"></a>
## clicou, ultou (2026-09-18)

`_try_ultimate` dispara no mesmo clique, como sempre disparou.

Houve uma tarde em que ele armava uma MIRA (escolher a faixa + OK). Foi
tirada no mesmo dia: *"tá muito complicado isso de escolher lane e ter que
confirmar, vamos tirar isso! Clico lá já ulta, ela aparece na lane que tem
mais tropas inimigas e pronto."*

A camada `scripts/ui/hero_ultimate_aim.gd` foi apagada, e com ela o
roteamento do toque em `OrderPlanning`. A FAIXA continua existindo — ela é o
recorte que segura o nerf — só que quem decide é
`HeroUltimateBand.threat_band`.

**2026-09-29 — a escolha VOLTOU, pela carta.** Ele pediu o teste de novo,
"melhor feito". A carta do ULTIMATE acende as duas lanes e UM toque na lane
chama `_try_ultimate(band)` (sem OK). `-1` segue valendo "a mais ameaçada" pra
quem não escolhe (IA, fila, botão antigo, anel). Ver
`ui__card_hand__card_lane_pick.md`.

<a id="so-a-chegada"></a>
## só a chegada (2026-09-18)

Com `legacy_strikes_enabled` false, CINCO ganchos da receita ficam de fora.
Quatro saíram de manhã (`on_charge`, `_hold_the_line`, `_run_strikes`,
`_advance`) e o quinto — **`on_entry`** — só no teste com a Velara:

> "Eu usei a Velara pra teste... vi que você tirou os caixões, mas ela ainda
> faz a animação e o dano é causado. Tira isso, eu quero ela somente como
> tropa!"

`on_entry` era o único gancho de comportamento que continuava sem portão. É
ele que solta o anel de dreno, a onda de choque, o tremor e o som na chegada
dela.

Junto foi `hero_is_striking`, que devolvia `true` na fase "entry" e nos
primeiros instantes do "outro" — era daí que vinha a POSE de ataque. Sem
golpe ele não soca: chega e fica de pé até a cena baixar.

<a id="sem-espera-no-pouso"></a>
## sem espera no pouso (2026-09-25)

Relato: "o herói fica meio travado depois que o card sai... demora 1 ou 2
segundos pra ele entrar na lane". Eram dois restos do golpe antigo, os dois só
cortados com `legacy_strikes_enabled` false (a versão de loja segue igual):

- **O "outro" de 0,9s** (`OUTRO_SECONDS`): era a câmera segurando em cima dele
  depois do ÚLTIMO golpe. Sem golpe, virava 0,25s de pose + 0,9s de pé parado
  com o mundo andando. Agora `_run_strikes` chama `_finish` direto depois do
  `landing_hold_seconds` (0,25s no .tres).
- **O congelamento da Lumali**: o cartão dela sai em 2,11s mas o mundo ficava
  parado até o downbeat (4,21s) — os 2,1s em que ela andava e plantava. Sem
  golpe, `_entry_seconds` corta no `card_seconds`. Como o cliente online monta
  o cartão com `entry_seconds`, ele também passou a sair na hora certa lá.

<a id="fire"></a>
## `fire`

O OK da mira selou. Daqui pra frente é o caminho de sempre: no cliente online
a faixa viaja junto com a ordem (`client_send_hero_ultimate(band)`) e quem
dispara é o host.

<a id="accept"></a>
## `accept`

O ÚNICO ponto que decide "fila ou agora", pros dois caminhos (o clique local
e a ordem que chega do cliente online). Com show do adversário rolando, o
golpe entra na fila (ver `heroes__hero_ultimate_queue.md`) em vez de atropelar
a cena.

`net_match` chama `accept` e não `_activate_now` justamente por isso.

<a id="is-ready"></a>
## `is_ready`

Era `... and game.hero_ultimate_active.is_empty()` — dois shows ao mesmo tempo
brigariam pela câmera.

Desde 2026-09-18 o show do OUTRO time não trava mais o botão: ele é a janela
pra responder. O que continua travado é o meu próprio show e uma resposta já
guardada na fila (um card de cada vez).

<a id="mana"></a>
## ULTIMATE paga em MANA (2026-09-29)

`hero_mana_tuning.ultimate_cost` (5 = barra cheia), ALÉM do uso único (+ baú). `is_ready`
recusa sem mana — então botão, carta, anel, IA e a checagem do host (`net_match`) seguem
juntos. `_begin` cobra no começo do show (fila incluída: vale a mana na hora de subir).
Ver `match__hero_mana.md#precos`.

**Mesmo dia, mais tarde — ULT SEM LIMITE:** `ultimate_unlimited` no hero_mana_tuning faz
`is_used` responder sempre false (o uso único some, a mana manda). Do 2º ULT em diante
`_begin` sai cedo pelo ramo curto (`repeat.wants_quiet`): balão + descida andando, sem
show. Ver `match__hero_mana.md#ult-sem-limite` e `heroes__hero_ultimate_repeat.md`.

## cliente
2026-09-29 — no online a carta ULTIMATE do cliente ficava PRETA com mana cheia: `can_use_ultimate` e `is_ready`
leem estado que só o host tem por inteiro. No cliente `is_available` agora olha só o que o retrato garante
(não usado/armado, mana, combate vivo via `CombatPhase.live()`, sem leilão, sem show próprio, não atordoado) e o
HOST valida de novo ao receber `hero_ultimate` (net_match). Mesmo acordo da SKILL: "o cliente pede, o host decide".
- 2ª rodada (09-29): o toque no cliente NÃO arma mais `red_hero_ultimate_armed` — o retrato seguinte
  zerava e a carta sumia da mão e voltava ACESA (~RTT). Agora `_client_sent_ms` segura a carta apagada
  até o host mostrar o golpe (`is_showing`) ou 1,5 s sem show. `_client_available` também olha
  `hero_lane_unit.deployed` e `guard.locked` (o host recusa nos dois; o retrato tem os dois).
