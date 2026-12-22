# Notas de `scripts/heroes/hero_lane_unit.gd`

<a id="cabecalho"></a>
## `cabecalho`

O ULTIMATE era um **apagador de virada**. Ele nasceu (2026-08-31) como defesa
contra a gameplay antiga: a fase de combate durava 7 segundos e depois
spawnava uma leva nova, então limpar a ameaça custava ao adversário 7
segundos de produção.

Em 2026-09-16 a fase de combate passou a ir **até a última tropa morrer ou
pontuar** (ver `match__combat_phase.md`). A partir daí limpar a lane não
custava 7 segundos: custava a virada INTEIRA, que recomeçava do zero. O
relato do usuário em 2026-09-18 foi direto — *"virou um botão muito forte e
muito SAFE, e está fazendo com que o jogo se prolongue quando era pra ter
terminado. Estou pensando em remover ele"*.

O que ele NÃO queria perder: o card, a música, o efeito visual. *"A sensação
de usar o ultimate é uma coisa legal de se ver e sentir."*

A saída escolhida (dele): **o herói entra de verdade no campo e vira mais uma
tropa — tropa nível 4.** Mais tarde no mesmo dia, precisando: *"faça com que
seja uma unidade melee base só que nível 4"* — ou seja, os números saem da
PORRADA do próprio exército (`HERO_TROOP_ROSTER[team].melee_base`), no degrau
4 da escada (ver `troops__troop_level_tuning.md#nivel-4`).

### Por que isto nerfa sozinho

Virando tropa ele cai na **vaga de briga** que já existe
(`TroopPairing`/`TroopBandDodge`, ver `troops__troop_pairing.md`): segura UM
inimigo por vez, e o resto da linha passa ao lado dele. O nerf sai de uma
regra que o jogo já tinha, não de um número novo — e a virada continua
fechando, porque ninguém mais é apagado do campo.

Três consequências que o usuário quis de propósito:
1. Ele pode **morrer**.
2. Ele pode **errar a faixa** (ver `heroes__hero_ultimate_band.md`).
3. Ele **não volta pro platô** quando a cena baixa.

### O molde

É o mesmo da TORRE MARCHANDO (`towers__tower_march.md`): uma tropa de verdade
em `game.troops` carrega vida, marcha e briga, e o CORPO visível é colado em
cima dela todo quadro. A diferença é que a torre tem um `tower_node` e o
herói não: quem desenha o herói continua sendo a `HeroLayer`
(`HeroMotion.draw_pos` -> `renderer._draw_hero`). Por isso `visual_nodes` fica
VAZIO — `_make_troop` instancia um corpo de porrada e `deploy` o libera na
hora, senão o jogador veria dois sprites no mesmo ponto.

<a id="key-team"></a>
## `KEY_TEAM`

`"hero_lane_team"`, uma String simples. De propósito: assim a chave viaja no
retrato sem entrar em `NetMatch._SKIP_KEYS` (ver o item 6 do checklist do
ONLINE no CLAUDE.md — referência viva vira `null` em silêncio) e o cliente
reconhece o herói pelo mesmo teste que o host.

<a id="deploy"></a>
## `deploy`

Chamado pelo FIM da apresentação do ultimate (`HeroUltimateSystem._finish`),
com o mundo já andando. Antes disso a cena inteira roda como sempre — card,
música, holofote, golpes — só que recortada na faixa escolhida.

A descida do platô até a faixa é ANDADA (`intro = "walking_in"`), igual à da
torre marchando: teletransportar o herói pra faixa perdia o momento em que o
jogador entende onde ele foi parar.

`hp` sai de `melee_base` no nível 4 × `hp_mult`. O `variant_hp_scale` existe
pra barra de vida enxergar o mesmo máximo que a conta usou.

<a id="place"></a>
## `_place`

`game.blue_cell`/`red_cell` seguem a tropa porque a CÉLULA continua sendo a
verdade de regra pro resto do jogo (câmera, ritual, alcance de torre). O
DESENHO, porém, sai da posição contínua da tropa — se saísse da célula, o
herói andaria em degraus de 32px no meio de uma linha que desliza.

<a id="pose"></a>
## `_drive_pose`

O herói não tem corpo de tropa, então nada dentro do sistema de tropas anima
ele. Quem escolhe walk/attack/idle é este método, lendo o estado da tropa e
escrevendo em `game.hero_animation` — a mesma bandeja que
`renderer._draw_hero` já lê pro herói andando pelo tabuleiro.

`walk_from` é APAGADO: a interpolação célula-a-célula de
`HeroMotion._walk_base` não vale aqui, a posição já vem contínua.

<a id="sem-corpo-caido"></a>
## `on_troop_death`

O herói **não morre**: ele sai de campo e volta pra base. Sem este gancho,
`TroopSpawn._queue_troop_death` empilharia um corpo caído do tipo da PORRADA
no chão — um esqueleto morto no lugar onde o herói estava.

<a id="withdraw-all"></a>
## `withdraw_all`

Chamado por `CombatPhase` no instante em que a virada fecha. A varredura de
`_sweep` é a rede de segurança (até meio segundo depois); este é o caminho
normal.

Par obrigatório: `CombatPhase.field_clear` IGNORA heróis (ver
`match__combat_phase.md#heroi-nao-segura`). Sem isso, dois heróis sozinhos na
lane manteriam a virada aberta pra sempre — exatamente o problema que este
redesenho veio resolver.

<a id="contorno"></a>
## `_set_outline`

Pedido do usuário 2026-09-18: *"quando o herói chegar na lane remova o shader
de contorno pra ele se parecer melhor com as tropas"*. O contorno colorido
(`shaders/hero_outline.gdshader`) existe desde 2026-08-28 pro herói não se
perder no meio da tropa — mas agora ele É tropa, e o contorno o denunciava
como peça de outra categoria.

Não troca material nem mexe na `HeroLayer`: só zera `outline_width` do shader
da camada daquele time. Reversível e de graça.

<a id="tuning"></a>
## `hero_lane_unit_tuning.gd`

Instância em `res://tuning/hero_lane_unit_tuning.tres`. Os dois knobs que mais
importam pro balanço:

- **`hp_mult`** — quanto tempo ele aguenta em campo. 1.0 = exatamente uma
  porrada nível 4.
- **`scores_on_core`** — se ele pontua ao encostar no núcleo inimigo. Ligado
  por padrão porque foi o que a conversa decidiu: *"se ele chegar no núcleo
  inimigo, pontua? Eu diria que sim e vale alto — assim o ultimate vira um
  jeito de FECHAR a partida em vez de esticar."* Desligado, ele para na borda
  como a torre marchando.

<a id="golpe-antigo"></a>
## `legacy_strikes_enabled` — o golpe antigo (2026-09-18)

Ligado, o herói pousa e desfere os golpes da receita antes de virar tropa.
**Desligado por padrão** — ficaram os dois efeitos misturados e o pedido foi
*"pode retirar o efeito do ultimate anterior, você misturou os dois né? Deixe
apenas ela chegando lá e lutando junto com a tropa"*.

Com ele desligado, `HeroUltimateSystem` pula QUATRO coisas (todas gates de uma
linha, nada foi apagado):
- `recipe.on_charge` (a carga com o mundo parado),
- `_hold_the_line` (prender quem já passou),
- `_run_strikes` inteiro — vira "segura a pose `landing_hold_seconds` e baixa
  a cena", sem `run_tick` nem `on_finish`,
- `_advance` (o passeio pela lane; quem anda depois é a TROPA).

As receitas continuam TODAS no projeto e o loadout continua funcionando. O
plano é elas virarem item de LOJA — ver **GAME_DESIGN.md §20**.

<a id="barra-de-vida"></a>
## `hp_bar_lift_px` — a barra sobe

`deploy` grava `troop["hp_bar_lift_px"]`, e `RenderTroops._draw_troop_health_bar`
subtrai isso do topo da barra.

O padrão de tropa é 24px acima do pé, medido no esqueleto. O sprite do herói é
bem mais alto e a barra caía **na frente dele** (relato do usuário
2026-09-18). O campo é genérico: qualquer unidade pode levantar a sua, e toda
tropa comum, que não o tem, continua nos 24/34px de sempre.

<a id="corrida-sozinho"></a>
## A corrida sozinho (campo limpo antes da hora)

Relato do usuário 2026-09-18: *"se eu chamo o herói no ultimate lá no turno 2 ou
3, que quase não tem tropa, ele mata as poucas tropas e depois não continua pra
pontuar no núcleo — só volta pra base"*.

Era o próprio fecho: matou a última tropa → `_field_clear_besides_heroes()` →
ele se aposentava na hora, no meio do caminho.

Agora, com `stays_to_score` (padrão ligado), campo limpo com ele vivo não é
motivo de saída: ele SEGUE marchando e cobra no núcleo. A virada espera —
`CombatPhase.field_clear` pergunta `holds_turn(troop)` antes de ignorar o herói.

O teto é `solo_run_seconds` (12 s), contado a partir do instante em que ele
ficou sozinho (`_solo_since`). Estourou, ele volta pra base e a virada fecha:
é o que impede a virada de ficar aberta pra sempre se ele emperrar no caminho.
`CombatPhase.max_seconds` continua sendo a rede por cima de tudo.

Desligar `stays_to_score` devolve o comportamento antigo (sai na hora).

## A pose: ou bate, ou anda (2026-09-18)

`attack_started` **não é zerado** quando a briga acaba. O sistema de tropas usa
o carimbo como INÍCIO de uma janela e só considera "atacando" enquanto a
animação dura (`TroopVisuals._build_visual_state`). O teste daqui era
`attack_started >= 0`, então o PRIMEIRO golpe prendia o herói na pose de ataque
pro resto da partida — ele marchava até o núcleo golpeando o ar.

Agora a marcha manda: andando é `walk`, parado é `idle`, e `attack` só entra
quando ele está parado E a janela do golpe está aberta. A janela é medida na
folha DELE (`frames / SPRITE_FPS`), não na da tropa, porque o corpo em campo é
o do herói.

## No cliente online (2026-09-18)

O cliente SIMULA a partida e reconcilia pelo retrato, então tudo isto roda lá
também: `tick` -> `_place` -> `_drive_pose` -> `HeroLaneBody.sync`.

Dois cuidados que já estão fechados:
- `NetMatch._reconcile_troops` NÃO instancia corpo de tropa pra quem carrega
  `hero_lane_team` (o host solta o dele em `deploy` pelo mesmo motivo), senão o
  cliente veria a porrada do exército embaixo do herói.
- a tropa nova do herói é adotada na hora da chegada, não na varredura de meio
  segundo — é o que faz a cena dele nascer junto com o corpo.

A FAIXA não viaja: o clique do cliente manda `-1.0` e quem resolve
`threat_band` é o host (ver `heroes__hero_ultimate_band.md`).

## A placa, o INTERROMPER e a barra (2026-09-19)

Pedido do usuário: *"tire a plaquinha de nome, gold e interromper... e trave o
interromper pra ele não usar enquanto estiver em forma de tropa... troca essa
barra de life pra barra de life igual da tropa especial"*.

- **A placa some inteira** enquanto ele está na faixa (`hide_nameplate`).
  `HeroNameplateLayer._draw_content` sai na primeira linha — nome, ouro e cargas
  saem juntos, porque é tudo a mesma placa. Volta sozinha quando ele sai.
- **O INTERROMPER fica trancado** (`blocks_interrupt`). O gate é
  `TurnPhase.can_interrupt`, o mesmo por onde o atordoamento já passa, lendo o
  time local — então dock, tecla e menu de contexto travam de uma vez.
- **A barra de vida é a da tropa ESPECIAL** (`hp_bar_especial`): a tropa carrega
  a chave `hp_bar_especial` e `RenderTroops._draw_troop_health_bar` a trata como
  especial — larga (48px no nível dele), grossa, com moldura e tracinhos. Sem
  isso ele herdava a barrinha de 20px da PORRADA, que é o tipo com que ele entra.

Os três são chaves no `hero_lane_unit_tuning.tres`.

<a id="maestro"></a>
## `maestro`

`deploy(team, band, mode)` ganhou o terceiro argumento em 2026-09-21. Vazio =
a entrada de sempre (ele marcha); `"maestro"` = o ultimate de LOJA, em que ele
para na coluna de entrada e rege uma torre da faixa (ver
`heroes__hero_maestro.md`). Quem decide o modo é `HeroUltimateSystem._finish`,
lendo a compra por `HeroMaestro.selected(team)`.

Só quatro pontos desta unidade mudam de comportamento, e os quatro perguntam
pelo carimbo `HeroMaestro.is_maestro(troop)`: a pose (`_drive_pose`), a
marcha (`_is_marching`), quem segura a virada (`holds_turn`) e o fim
(`_finish`, que fecha o vínculo). Todo o resto — vida, briga 1x1, barra,
corpo-cena, contorno — segue idêntico, de propósito: ele continua sendo a
mesma tropa, só que uma que não anda.

## cliente

`tick()` roda nos DOIS lados. No cliente ele não simula nada: serve pra
(1) `_sweep(client)` adotar o herói que chegou pelo retrato e despejar o corpo
quando a tropa some do retrato, e (2) `_place` manter a cena do herói
(HeroLaneBody) em cima da tropa interpolada, com a pose certa.

Até 2026-09-22 `NetMatch.client_process` não chamava `tick` — a cena nascia no
`adopt` de `_reconcile_troops` e ficava CONGELADA no ponto de entrada pelo resto
da partida, enquanto a tropa marchava sem corpo. Junto com o fallback de
`RenderTroops._draw_troop` (ver rendering__render_troops.md#heroi-em-campo) o
resultado na tela do cliente era "o ultimate mandou um esqueleto".

`_finish` NÃO roda no cliente: quem tira o herói do campo é o host (o retrato
apaga a tropa). No cliente `_finish_pending` é descartado e a saída acontece por
`_sweep`.

## `nivel-pela-virada` — o nível acompanha a virada (2026-09-23)

Playtest do usuário: chamado na virada 5, o herói nível 4 (21 de ataque, 210
por golpe) matou as 4 tropas inimigas com UM golpe cada e ainda pontuou no
núcleo — as tropas daquela altura têm 120-240 de vida. O nível fixo 4 foi
calibrado pro fim da partida e chegava cedo demais.

Regra nova (`HeroLaneUnitTuning.level_for_turn`, lida em `deploy` com
`game.beat`): viradas 1-4 = nível 1, 5-9 = nível 2, 10-14 = nível 3,
15+ = nível 4. Os degraus são editáveis no `.tres` (`level2_from_turn` etc.);
desligar `level_by_turn` volta ao `unit_level` fixo. Vida e ataque saem da
mesma escada das tropas (`TroopLevelTuning`), então o herói nível 1 é uma
PORRADA nível 1 (x `hp_mult`). O nível é decidido na descida e não sobe com
ele em campo.

**2026-10-01 — XP do herói:** o nível agora vem de `game.hero_xp.level(team)` (virada +
ATAQUE que acerta + abate no ULT; só a virada = os mesmos degraus acima). E SOBE em campo:
abate que fecha o nível troca o degrau na hora (`HeroLanePower.relevel`, vida na mesma %).
`level_for_turn` só vale com o XP desligado. Ver `match__hero_xp.md`.

**Selo de nível** (`scripts/rendering/hero_level_badge.gd`, chamado no fim de
`RenderTroops._draw_troop_health_bar`): escudinho com a moldura dourada da
barra especial, miolo escuro e SÓ o número — pedido explícito "sem texto".
Colado à esquerda da barra, centrado na altura dela. Fonte 8 no mundo = 16 na
tela (câmera em zoom 2), o piso da REGRA ZERO. O `visual_level` já viaja no
retrato, então o cliente online desenha o mesmo número sem campo novo.

## `forca-do-heroi` — escada própria de vida/ataque (2026-09-23)

Mesmo dia do nível pela virada: com a escada das TROPAS, o herói nv1 virou
uma PORRADA nv1 (Orc: 120 vida / 10 por golpe) e o Gorlas apanhou de um Orc
base nv1 — print do usuário, "q lixo". O nível da tropa diz o degrau, não a
força de herói.

Agora `HeroLanePower.apply` (scripts/heroes/hero_lane_power.gd) lê a escada
PRÓPRIA do herói no tuning, na mesma régua da `TroopLevelTuning` (tropa nv1 =
7 vida / 1 ataque): nv1 28/4, nv2 40/9, nv3 50/16, nv4 56/21 (o nv4 é o
herói de antes, intocado). Vida vira `hp` + `variant_hp_scale` (a barra lê o
mesmo máximo); ataque vira `variant_attack_mult` sobre o ataque do nível, o
mesmo gancho das variantes de torre. Contas no Orc (base 12 de vida):

| herói | vida | golpe | tropa do mesmo nível | golpes pra matar |
| --- | --- | --- | --- | --- |
| nv1 | 480 | 40 | 120 vida / 10 | 3 |
| nv2 | 686 | 90 | 240 / 70 | 3 |
| nv3 | 857 | 160 | 480 / 140 | 3 |
| nv4 | 960 | 210 | (nv3) 480 / 140 | 3 |

`hero_power_enabled` desligado volta à escada das tropas. `hp_mult` (e o
`hp_mult` do SAQUE/MAESTRO/ATIRADOR) continua multiplicando por cima.


## `frente-da-batalha` — MAESTRO nasce 2 células à frente (2026-09-26)

Pedido do usuário: *"no herói de campo eu quero que faça o herói nascer 2 grids
mais à frente, pra ele tomar a frente da batalha... tá nascendo muito atrás"* —
e o mesmo pro MAESTRO. `front_advance_columns` (2) soma em cima de
`entry_column`/`entry_column_south` só no modo MAESTRO; SAQUE continua nas
colunas antigas. Em 2026-10-01 GUERREIRO e ATIRADOR foram padronizados na coluna
1 nas duas faixas (`warrior_entry_column`), sem alterar a entrada do SAQUE, que
ainda será revisada.

## `passo-com-folga` — o lado do sprite no cliente (2026-09-30)

Relato: "o Gorlas no tambor anda com as tropas mas fica virando pra trás,
1 quadro, várias vezes bem rápido" (e no ULTIMATE também). Medido com
`tools/NetDuo.tscn` (ranqueada de verdade, host + cliente): no cliente 119
viradas em 227 quadros de tambor, 65 delas de 1 quadro só; no host, zero.

Causa: `_lane_movement_vector` guardava a posição do quadro anterior em
`game.hero_animation[team]["lane_motion_pos"]` — e `hero_animation` viaja
no retrato. No cliente, a cada retrato (15/s) a "posição anterior" virava
a do HOST, que está ~110 ms à frente do corpo desenhado (buffer de
interpolação); o passo dava negativo e o sprite virava por 1 quadro.

Conserto: memória do passo LOCAL (`_motion`, nunca serializada) e folga:
o lado só muda depois de andar `MOTION_DEADBAND` células, e a última
direção vale por `MOTION_HOLD` s (a quantização de 0,01 do retrato não
vira o sprite mais). A memória zera na entrada, na volta e na saída.
Regra geral: estado "do quadro anterior" nunca mora num dicionário que o
retrato sobrescreve — ver o item 5 do checklist online no CLAUDE.md.

Mesma rodada: no cliente o herói do ULTIMATE deslizava até 44 quadros em
pose parada logo depois de descer. `_is_marching` perguntava
`_is_engaged`/`_troop_is_blocked`, que dependem de vizinhança, vagas e
caches que só o host mantém. No cliente a resposta agora é o passo do corpo
desenhado (`_motion.dir`, com a mesma folga); descida e skill seguem com os
testes próprios delas.

E a chegada em casa: o host tira a tropa-herói do retrato quando ele assenta,
mas o cliente só soltava o corpo na varredura (`sweep_seconds`, até 0,5 s) —
o corpo ficava parado a ~1/3 de célula de casa e, no quadro da troca, o herói
do tabuleiro aparecia na célula velha (`_place` tinha escrito `red_cell`).
Agora `_reconcile_troops` chama `client_drop` no mesmo retrato.
