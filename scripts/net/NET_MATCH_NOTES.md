# net_match.gd — histórico de decisões e bugs

> **Movimento do herói no cliente (skill/ultimate/volta) — referência aprovada
> em 2026-09-30:** o que mudou, os números de antes/depois e o roteiro de
> revisão estão em `docs/notas/net__net_match.md#referencia-2026-09-30`; cópia
> dos arquivos em `../backups/netmatch-referencia-2026-09-30/`.

Extraído dos comentários de `net_match.gd` em 2026-09-09 pra enxugar o
arquivo — **o código não mudou**. Cada seção é o `func`/`const`/`var` a que
o comentário estava colado.

## `CoreDeath`

net_match.gd — cola entre a partida (arcane_feint_match.gd) e a rede
(NetManager). Só faz algo quando MatchConfig.online_active.

Modelo host-autoritativo THIN CLIENT:
HOST (Mac, time "blue")  — roda a simulação inteira, igual ao modo AI.
No lugar da IA do "red", usa a ordem que o cliente mandou. A cada
~1/15s manda um retrato do tabuleiro pro cliente.
CLIENTE (celular, time "red") — NÃO simula nada. Recebe o retrato, refaz
os visuais a partir dele, e manda os cliques (ação + célula) pro host.

Nasce em arcane_feint_match._ready() (net_match = NetMatch.new(self);
net_match.setup()). Fora do modo online, role == "off" e todo método é no-op.

Morte do núcleo — o cliente não simula a partida, mas precisa ver o mesmo
fim que o host (ver core_death_sequence.gd). Preload pelo motivo de sempre.

## `NetSurrender`

DESISTÊNCIA do cliente (ordem "surrender" em _on_order_received).

## `role`

"host" | "client" | "off"

## `TUNING`

Ritmo do sync online — ver scripts/net/net_match_tuning.gd (Inspector,
res://tuning/net_match_tuning.tres). Era const fixa aqui; virou Resource
quando o retrato passou a viajar em DELTA (ver
scripts/net/net_snapshot_delta.gd) — o comentário com o histórico de
valores testados (40 → 20 → 10 retratos/s no relay antigo vs. Fusion) mora
agora no comentário de `snapshots_per_second` no Resource.

## `NetPauseGuard`

Rede imune a get_tree().paused (menu de opções) e log de diagnóstico do
stream — ver os dois arquivos.

## `NetVfxReplay`

Reprodução dos efeitos passageiros no cliente — ver o arquivo.

## `_vfx_replay`

CLIENTE: uma instância por partida — ela lembra os efeitos de CARGA vivos
(ver NetVfxReplay._charges), então não pode ser estática nem sobreviver à
troca de cena.

## `_last_send_ms`

Relógio de PAREDE (Time.get_ticks_msec), não acúmulo de `delta` — achado
2026-09-02: `delta` que o Godot passa pra _process() é o mesmo que
Engine.time_scale escala (é assim que o congelamento dramático para "tudo"
com um `Engine.time_scale = 0` só, ver ritual_system._begin_dramatic_freeze).
Durante a fase de revelação (roda em TODA virada) e qualquer outra pausa
dramática, time_scale fica em 0 por ~3s — um acumulador em cima de `delta`
trava em 0 junto e host_stream() nunca mais passa do `if _send_accum <
interval: return`, mesmo sendo CHAMADO a cada frame (ver o comentário em
cima da chamada extra no freeze, em arcane_feint_match._process). Resultado
reportado pelo usuário: o retrato da revelação só chegava no cliente bem no
finalzinho da pausa, quando time_scale finalmente voltava a 1.0. Contando
por relógio de parede em vez de `delta`, o envio continua no ritmo certo
mesmo com o mundo "congelado".

## `_stream_count`

DIAGNÓSTICO (ver NetMatchTuning.debug_log_stream_stats): conta envios pra
logar só 1 a cada N, e guarda quando a PARTIDA começou (relógio de parede)
pra logar "há quanto tempo estamos jogando" junto — é o dado que falta pra
saber se o tempo de build cresce com a DURAÇÃO da partida.

## `_delta`

Comprime cada retrato num delta antes de mandar/aplicar — ver
scripts/net/net_snapshot_delta.gd. Uma instância por partida serve tanto
pro host (build_packet) quanto pro cliente (apply_packet); cada lado só usa
o método do seu papel.

## `NetStreamPacer`

HOST: controle de fluxo do retrato — ver scripts/net/net_stream_pacer.gd.
Nasce em setup() só do lado do host; null no cliente e no solo.

## `_snap_rejected`

CLIENTE: quantos pacotes foram RECUSADOS por não baterem com a base local
(ver NetSnapshotDelta.can_apply). Um punhado é normal numa linha ruim; subir
sem parar quer dizer que host e cliente estão em builds diferentes.

## `_last_applied_ms`

CLIENTE: quando o último retrato foi aplicado (relógio local), pro HUD saber
dizer a IDADE do que está na tela.

## `_applied_rate`

CLIENTE: quantos retratos foram aplicados no último segundo. É o número que
diz se a marcha vai ser lisa ou aos trancos — `idade` sozinha engana, porque
ela zera a cada retrato que chega, por mais espaçados que eles venham. Perto
de snapshots_per_second = saudável; 2 ou 3 = o cliente está desenhando aos
saltos (a "tropa teleportando").

## `_weight_bytes`

HOST: PESO do último pacote medido, pro HUD (ver debug_hud_line). Nasce da
6ª rodada de playtest: com o tabuleiro cheio de zumbis o RTT foi de 165ms
pra 2109ms na mesma partida, ou seja, o gargalo deixou de ser a linha e
passou a ser o TAMANHO do retrato. Qual chave engorda não dá pra deduzir
lendo código — `troops`, `vfx` e `tower_fx` são todos candidatos e todos
crescem com o tempo de partida. Medir custa um var_to_str por chave, caro
demais por envio: roda 1 a cada _WEIGHT_EVERY envios e fica no HUD até a
próxima medida, que é o formato que este playtest usa (print de tela).

## `_weight_troop`

Quebra do peso DENTRO da tropa — ver NetStreamDebug.heaviest_troop_fields.

## `_pending_client_intent`

HOST: último clique recebido do cliente, consumido no próximo _start_beat.

## `_pending_client_order`

HOST: a ORDEM já traduzida daquele clique, congelada no instante em que ele
chegou (ver _on_order_received / host_enemy_order).

POR QUE ELA EXISTE (bug do online, 2026-09-07)
Relato do usuário: "eu estava jogando como cliente, fiz um feint de 20G e,
enquanto construía, cliquei pra fazer um feint de 40 do lado; esse feint de
40 ficou na ação agendada e, quando meu amigo usou INTERROMPER, esse
interromper cancelou a torre de feint que estava agendada".

Era isto: o clique do cliente ficava guardado CRU (`{action, cell, slot}`) e
só era traduzido em ordem lá na frente, dentro de host_enemy_order() — que
fica bloqueado enquanto `game.red_active` não esvazia. Ou seja, a tradução
acontecia com o MUNDO DE DEPOIS, e quem destravava a fila era justamente o
INTERROMPER (ele apaga o ritual do cliente, ver ritual_system.
_try_resolve_interrupt, e com isso libera o slot).

O ramo "feint" de _translate_intent LÊ `game.ritual_system._project("red")`
pra decidir de que tipo é o blefe. Com o ritual apagado pelo interromper,
a mesma célula que valia "blefe de evolução" (o preço de 40) deixa de casar
com qualquer ramo, cai no `return {}` do fim — e host_enemy_order joga a
intenção fora EM SILÊNCIO. Da cadeira do cliente isso se vê exatamente como
ele descreveu: o interromper caiu num ritual e sumiu com a OUTRA ordem, a
que estava agendada.

A correção é congelar a leitura: o tipo/alvo/preço do blefe são decididos no
instante do clique, que é o único instante em que o jogador viu o tabuleiro
que estava pagando (é a mesma ordem que a prévia dele desenhou, ver
_seal_client_preview). Na hora de consumir só se reconfere o que PODE mesmo
ter mudado e importa: ouro (que já era assim) e footprint ainda livre.

## `_client_commit_beat`

Em que VIRADA o cliente entregou uma ordem de verdade (ver
client_committed_this_beat, logo abaixo de _on_order_received). -1 =
nenhuma ainda. Só o host escreve isto.

## `_net_seq`

HOST: fonte de ids estáveis pra casar tropa entre os dois lados.

## `_client_troops_by_id`

CLIENTE: net_id -> dicionário de tropa local (guarda os visual_nodes vivos).

## `_client_latest_troops`

CLIENTE: net_id -> última tropa reconstruída pelo _delta (SEM visual_nodes;
é matéria-prima de rede, não de render — ver NetSnapshotDelta.apply_packet
e o comentário dela sobre por que fica separada de _client_troops_by_id).

## `_fresh_snapshot`

CLIENTE: sobe pra true a cada retrato NOVO recebido. O _process do cliente
roda todo frame, mas aplicar o retrato (e sobretudo REPRODUZIR os projéteis
que vieram nele) só pode acontecer uma vez por retrato — senão o mesmo tiro
renasceria a cada frame até o próximo retrato chegar.

## `_tower_fx_tick`

HOST: _capture_tower_fx() varre TODO nó visual de TODA torre — mais pesado
que o resto do retrato, e o caixão/névoa do Vampiro não muda em ritmo de
frame. Recalcula só 1 a cada TUNING.tower_fx_stride envios e reusa o
resultado nos envios entre um recálculo e outro.

## `_vfx`

HOST: efeitos passageiros (projéteis) disparados desde o último retrato.
Esvaziado dentro de build_snapshot. Ver record_projectile / _replay_vfx.

## `_sfx`

HOST: sons de tiro único disparados desde o último retrato. O AudioManager
empurra pra cá pelo hook `net_sfx_sink` (montado em setup()); o cliente não
roda a simulação, então sem isto ele fica mudo (só a música, que é autoload
à parte). Ver record_sfx / _replay_sfx. Teto por retrato pra um pico de
combate não estourar o pacote.

## `_tower_signature`

CLIENTE: assinatura do conjunto de torres do retrato anterior (ver
_apply_snapshot) — muda quando alguma torre nasce, morre, sobe de nível ou
troca de variante, ou seja, quando tower_system._sync_tower_nodes() pode
ter recriado um corpo de torre do zero.

## `_client_freeze_seq`

CLIENTE: identidade do congelamento dramático já ancorado aqui (ver
game.freeze_seq / _apply_freeze_window). -1 = nenhum ainda.

## `_client_reveal_beat`

CLIENTE: virada cuja janela de revelação já foi armada aqui — ver
_apply_reveal_window.

## `_client_prev_blue_core`

CLIENTE: último blue_core/red_core visto no retrato — pra disparar o pulso
de dano (game._pulse_core: treme o número na HUD + acende a vinheta vermelha
de CoreHitVignette) quando o valor CAIR. `_pulse_core` só é chamado dentro
de troop_movement (simulação HOST-ONLY que o cliente nunca roda), então sem
isto o cliente nunca via a sangria vermelha ao perder vida (relatado pelo
usuário 2026-09-05). Mesma técnica do game_over em _apply_snapshot: derivar
o efeito da mudança de um campo que já viaja. -1 = nenhum retrato ainda.

## `_client_dual_confirm_active`

CLIENTE: `dual_confirm_kind` do aviso de confirmação dupla cujo prazo já
foi ancorado no relógio local — "" = nenhum. Ver _apply_dual_confirm.

## `_client_queued_beat`

CLIENTE: em que batida a prévia local de ordem (ver _seal_client_preview)
foi selada — a prévia some quando a batida vira, que é quando o host
consome (ou descarta) a intenção.

## `_ghost_grace`

CLIENTE: retratos seguidos com o fantasma de torre confirmado mas sem obra
no estado — conta pra soltar um fantasma preso (ordem recusada pelo host).

## `_PLAIN_TYPES`

Valores que o retrato aceita crus (o resto — Node, PackedScene, Callable — é
descartado na serialização).

## `_SKIP_KEYS`

Chaves de tropa/estado que guardam REFERÊNCIA viva a OUTRA tropa, torre,
Node ou Resource. O cliente não usa nenhuma delas (são internas de
planejamento do host), e serializá-las é o que estourava a pilha: duas
tropas que se flanqueiam uma à outra viravam
flank_target_ref -> flank_target_ref -> ... sem fim (Stack overflow 1024).

Rascunho de ANIMAÇÃO que cada lado recalcula sozinho, todo frame, a
partir da posição que ele mesmo está desenhando (ver
TroopVisuals._refresh_marching / _refresh_blocked_visual). Não são
estado de jogo: são a memória "onde esta tropa estava no frame
anterior" e os contadores de histerese em cima disso.

Mandar isso era duplamente ruim (achado 2026-09-03): (1) mudam TODO
FRAME no host, então entravam no delta de TODA tropa em TODO envio,
quase dobrando o custo por tropa; (2) chegando no cliente, pisavam a
medida LOCAL dele — a comparação "andou desde o frame passado" passava
a comparar a posição interpolada de agora com a posição do HOST, que é
outra coisa.

RITMO INTERNO DA SIMULAÇÃO (2026-09-06, 6ª rodada de playtest)
O HUD de peso mostrou `troops_changed=21624B` com NOVE grupos de tropa:
~2,4 KB de texto por grupo, o campo mais gordo do retrato inteiro. Boa
parte disso é ritmo INTERNO da simulação — relógios de ataque, sorteios
de passo, temporizadores de habilidade. O cliente não simula nada (ver o
modelo no CLAUDE.md): ele só desenha o que o host manda pronto. Cada um
destes foi conferido um a um: só aparece em troop_movement/troop_combat/
troop_abilities/troop_ranged_fire/tower_* — arquivos que o cliente NUNCA
executa —, e nenhum é lido pelos ajudantes que troop_visuals chama
(_troop_attack_anim_speed, _troop_attack_impact_delay e companhia).
Ficaram de fora de propósito: "attack_clock" e "attack_impact_at" (usados
por ajudantes que o desenho chama) e todos os "variant_*"
(variant_hp_scale entra na conta da barra de vida, ver
TroopCombat._troop_max_hp).
O ALVO TRAVADO (achado 2026-09-06 pelo HUD de peso, 7ª rodada)
`NET tropa n=20 novas=0 attack_locked_enemy=4986B` — de 6450B de tropas
no pacote, QUATRO MIL E NOVECENTOS eram este campo. Ele guarda o
Dictionary VIVO da tropa inimiga que está sendo golpeada, então cada
atacante carregava uma CÓPIA INTEIRA do inimigo (que por sua vez carrega
o alvo DELE, até o corte de profundidade do _sanitize) dentro do próprio
retrato. É exatamente o padrão 6 do CLAUDE.md, o mesmo do
`blood_bond_ally` — só que este nunca tinha sido notado porque não
quebrava nada visualmente: só engordava o pacote, e o pacote gordo é o
que estava derrubando o online quando o tabuleiro enchia.
Os dois são escritos e lidos SÓ em troop_combat.gd (simulação host-only,
ver _troops_fight/_locked_enemy_index): o cliente não precisa deles nem
como id.

Sorteio de fase do golpe (2026-09-07, ver troop_attack_stagger.gd): ritmo
INTERNO da simulação, lido só em TroopCombat._arm_attack_clock — que o
cliente nunca executa.

REFERÊNCIA VIVA a outra tropa (o aliado que o Vampiro está sangrando pra
curar, ver troop_combat._tick_vampire_blood_bond). Mesmo caso do
flank_target_ref logo acima: serializar isto copiava a TROPA ALIADA
INTEIRA pra dentro da entrada do Vampiro, a cada retrato. E o cliente
recebia uma CÓPIA CONGELADA dela — então o fio do vínculo era desenhado
apontando pra onde o aliado estava quando o retrato foi montado, não pra
onde ele está sendo desenhado agora. Viaja como "blood_bond_id" (só o
net_id, ver build_snapshot) e o cliente religa na tropa LOCAL de verdade.

ULTIMATE DE HERÓI (item 4/18 da fila, ver hero_ultimate_system.gd): a
instância da receita do herói (script tipo OrcUltimate) que
game.hero_ultimate_active guarda — código HOST-ONLY que chama
run_tick/on_entry/on_finish (dano e VFX de golpe). O cliente NUNCA roda
essas funções (só stage_process(), a ENCENAÇÃO); ele reconstrói a SUA
PRÓPRIA instância local a partir de "hero"/"ultimate_index" (dado
público, mesma tabela HeroUltimates.LOADOUT dos dois lados) só pra ler
ENTRY_DROP/HERO_SCALE — ver net_match.gd _apply_hero_ultimate.

## `_MAX_SANITIZE_DEPTH`

Rede de segurança: mesmo sem as chaves acima, qualquer ciclo novo que surja
no futuro para aqui em vez de derrubar a partida. O retrato real nunca passa
de ~6 níveis de profundidade.

## `setup()`

Zera o hook de som ANTES de qualquer early-return: o AudioManager é
autoload e sobrevive à troca de cena, então uma partida online anterior
pode ter deixado um Callable apontando pra um NetMatch já morto.

Rede imune a get_tree().paused (menu de opções) — ver
scripts/net/net_pause_guard.gd. O NetManager já tenta isto ao conectar;
repetir no começo da partida cobre o caso de a Fusion só ter criado o nó
interno dela depois daquele momento. Idempotente.

Todo som de tiro único do host passa a ser registrado pro cliente
recriar idêntico (ver record_sfx / AudioManager._play).

## `teardown()`

Desliga esta partida da rede. OBRIGATÓRIO na saída de cena (ver
arcane_feint_match._exit_tree): os sinais do NetManager (autoload, vive
pra sempre) guardam uma referência ao Callable — e como NetMatch é
RefCounted, essa referência MANTÉM ESTE OBJETO VIVO depois que a partida
dele já foi liberada. O resultado seria um NetMatch fantasma recebendo
retrato/ordem e mexendo num `game` já morto — e, numa REVANCHE (onde a
cena recarrega sem desconectar da sala), um fantasma novo a cada partida,
empilhando.

## `_peer_pause_layer`

Aviso "O OUTRO JOGADOR PAUSOU" — ver NetManager.send_pause_state /
peer_pause_changed e o hook em options_screen.gd. Antes disto, abrir o
menu de opções de um lado só congelava a TELA DAQUELE lado (get_tree().
paused é por máquina); o outro jogador simplesmente parava de ver qualquer
reação a clique, sem nenhuma pista de que era só o parceiro no menu
(relatado pelo usuário 2026-09-02). Construído em código — não precisa de
cena própria pra um aviso de 1 label.

## `_on_peer_pause_changed()`

HOST: além do aviso visual, PARA de simular sozinho enquanto o cliente
está no menu — ver game.online_paused_by_peer / arcane_feint_match.
_process. Não existe pro CLIENTE: ele já não simula nada (é um espelho
do retrato do host), então não tem o que "pausar" além do que
get_tree().paused local de options_screen.gd já faz.

## `_show_peer_pause_banner()`

ALWAYS: se for ESTE lado quem depois abrir o próprio menu (os dois podem
pausar em sequência), get_tree().paused não pode apagar o aviso do outro.

## `_on_order_received()`

HOST: ordem do red

LANCE DE LEILÃO do cliente (±5/±10): aplica na hora no lado vermelho, sem
passar pela fila de virada (o leilão tem relógio próprio, curto).

CLIENTE clicou OK num modal de confirmação dupla (contest/célula de
atributo/faixa de virada — ver MatchUI._begin_dual_confirm/
_confirm_dual_ok). dual_confirm_* é autoridade do HOST: só marca o lado
vermelho como confirmado e deixa MatchUI decidir se já pode fechar (os
dois OK, ou o cronômetro estourou). "kind" tem que bater com o modal
ATUALMENTE aberto — um OK atrasado de um aviso que já fechou (ou nunca
existiu, cliente com estado velho) não pode confirmar o aviso seguinte.
CLIENTE marcou PRONTO na batida de PREPARAÇÃO do turno zero. Quem decide
quando a abertura acaba é o HOST (autoridade): isto só liga a flag do
lado vermelho. O timer curto termina a fase de qualquer jeito, então um
aviso perdido no caminho atrasa no máximo alguns segundos — nunca trava.
CLIENTE DESISTIU (VOLTAR no menu de pausa dele — ver
scripts/net/net_surrender.gd). Autoridade é daqui: ele não mexeu em
nada do lado dele, só mandou este aviso e está esperando o retrato
voltar com game_over.
"PASSEI" — o cliente apertou ESPAÇO ou a janela morta dele avançou
sozinha (ver TurnPhase.commit_now / client_send_pass). Não é ordem: só
carimba o lado vermelho como decidido e deixa a fase decidir se já dá
pra fechar a janela dos dois.

CLIENTE cancelou a ordem AGENDADA dele (o botão "X" — ver
scripts/ui/scheduled_order_cancel.gd). Some com a intenção guardada e a
tradução congelada; `red_queued` volta false no próximo retrato e a placa
tracejada do cliente cai sozinha (ver client_process / _client_queued_beat).

Daqui pra baixo é ORDEM DE VERDADE (os returns acima são lance de leilão,
OK de modal, pronto do turno zero e desistência — nenhum deles é "eu
decidi minha jogada"). Carimba a virada: é o que segura a janela de
decisão aberta pros dois lados, ver client_committed_this_beat().

INTERROMPER é reativo — não pode esperar a próxima virada (era o "só
acontece no turno seguinte" reportado no cliente Windows). Começa a ordem
do "red" NA HORA, igual _start_beat faria: o herói já sai andando e o
ritual_system._flush_pending_interrupts pega um ritual que comece agora.

SÓ "red_active" (não "red_project", 2026-09-04): o herói pode estar
PARADO canalizando o próprio ritual (red_active já vazio, red_project
não) — igual ao azul, que só testa blue_active.is_empty() no ramo
equivalente (order_planning.gd, "elif game.selected_action ==
interrupt"). Exigir red_project vazio também bloqueava o cliente:
clicar INTERROMPER enquanto o próprio herói castava QUALQUER coisa
caía direto no caminho adiado (_pending_client_intent) e o mesmo bloqueio
se repetia em host_enemy_order() logo abaixo, então o herói nunca saía
pra interromper — ele só entregava a ordem quando terminava sozinho o
que já estava fazendo (bug relatado pelo usuário: "INTERROMPER
simplesmente não funciona" quando o P2 está castando algo).

ULTIMATO DE HERÓI (pedido do usuário 2026-09-05, mesmo motivo do
INTERROMPER acima): mesma correção feita pro lado AZUL local em
hero_ultimate_system._try_ultimate — o clique do CLIENTE não pode
esperar host_enemy_order()/_start_beat() da PRÓXIMA virada, senão é o
"botão de pânico" chegando tarde demais e o herói morre esperando.
Dispara `_begin_order` NA HORA, igual o INTERROMPER, sem passar por
`_pending_client_intent`. `_begin_order("hero_ultimate")` não depende
de `red_active` (ver ritual_system.gd, caso "hero_ultimate" — consome a
ação e finaliza sozinho com `_finish_order`), então nem precisa checar
"herói ocupado" aqui, só o leilão aberto.

O HOST confere a mesma regra que o botão do cliente já mostra —
UM uso por partida e nada durante a preparação (ver
HeroUltimateSystem.is_available / BUTTON_TITLE, 2026-09-06). Antes
daqui não havia checagem NENHUMA deste lado: valia o que o cliente
mandasse. Com a carga no meio isso quase nunca aparecia; agora que o
botão nasce liberado, um clique atrasado chegando depois do próprio
golpe (ou vindo de um cliente fora de sincronia) rodaria o show de
novo, sem uso pra gastar. A resposta é o silêncio: o cliente já
apagou o botão dele sozinho, não há o que avisar.

TRADUZIDA AGORA, não na hora de consumir — ver o cabeçalho de
_pending_client_order. `false` = sem gate de ouro, porque a fila de espera
por ouro continua existindo e é host_enemy_order quem decide sobre ela.

Em que batida do HOST a intenção chegou (mesmo carimbo do lado azul em
order_planning.gd/hero_ultimate_system.gd). NÃO é mais um portão: a trava
de fronteira de virada que lia isto saiu de host_enemy_order() em
2026-09-06, junto com a gêmea do azul — ver o comentário grande lá.

POR ÚLTIMO, depois da intenção já guardada: se este lado também já
decidiu, a janela fecha agora e _commit_orders roda no quadro seguinte —
com a ordem do cliente já na mão pra ser consumida nesta mesma virada.

## `client_committed_this_beat()`

O CLIENTE já entregou a jogada desta virada? (2026-09-06, junto com os 20s
de TurnPhaseTuning.decision_seconds.)

A janela de decisão é UMA SÓ pros dois lados: ela vive no host (é o
Engine.time_scale = 0 dele) e o cliente só recebe o "tempo que falta" no
retrato. Enquanto ela durava 3s, o host fechá-la cedo — selando a própria
ordem (TurnPhase.commit_now) ou apertando ESPAÇO (RevealPhase.
_end_reveal_early) — custava ao cliente um punhado de milissegundos. Com
20s, custa até vinte segundos POR VIRADA: o host decide rápido, o mundo
anda, e o cliente nunca chega a jogar.

Então no online o fechamento antecipado passa a exigir os DOIS. Quem
carimba o lado vermelho é _on_order_received acima; o azul é o próprio
commit_now(). Ninguém fica preso se o outro travar — decision_seconds
continua sendo o TETO, e ele fecha a janela sozinho.

## `host_enemy_order()`

Chamado por _start_beat no lugar de ritual_system._choose_enemy_order().

FILA DE ESPERA POR OURO (2026-09-03) — o time AZUL sempre teve: clicar uma
ordem cara pré-marca ela, e ela dispara sozinha na virada em que o ouro
fecha (ver arcane_feint_match._consume_blue_queued_order, placa "AGENDADA:
N Turnos"). O vermelho não tinha: a intenção do cliente era consumida na
virada seguinte e, se faltasse ouro, `_translate_intent` devolvia {} e ela
era JOGADA FORA em silêncio — o jogador agendava e no turno certo não
acontecia nada (relatado pelo usuário 2026-09-03).

Agora a decisão é em duas etapas: ordem estruturalmente inválida (célula
errada, torre imune, sem espaço) é descartada como sempre; ordem VÁLIDA mas
sem ouro FICA pendente e tenta de novo na virada seguinte. É a mesma regra
do azul, e é o que a placa do cliente já mostrava (ver _seal_client_preview,
que também deixou de checar ouro pra a placa poder dizer quantos turnos
faltam).

TRAVA DE FRONTEIRA DE VIRADA — REMOVIDA em 2026-09-06, pelo MESMO motivo
e no mesmo dia em que a gêmea do lado azul saiu (ver beat_cycle.
consume_blue_queued_order e a nota-134 em arcane_feint_match_notes.md).
Só que esta aqui ficou pra trás por algumas horas, e o efeito no CLIENTE
foi total: com o compromisso movido pro FECHAMENTO DA JANELA de decisão
(_commit_orders), e com o dock do cliente só destravado DENTRO dessa
mesma janela, toda intenção dele chega carimbada com a virada corrente —
`_sealed_beat >= game.beat` era verdade SEMPRE. A ordem nunca era
consumida, ficava pendente pra sempre, e um clique novo na janela
seguinte só recarimbava a fila com a virada nova.

Sintoma relatado no playtest: o cliente clica pra construir, a placa da
torre fica plantada na zona de construção (é `red_queued` no retrato, que
nunca voltava false — ver _seal_client_preview) e nada mais acontece,
"pra sempre". O herói dele nunca saía da base.

A corrida que a trava existia pra cobrir (clique caindo em cima do
_start_beat e sendo consumido na hora) não existe mais: o fechamento da
janela é um instante bem definido no MEIO da virada, longe da fronteira.
O carimbo continua sendo escrito em _on_order_received — é informação
honesta sobre a ordem —, só não é mais um portão.
ULTIMATO DE HERÓI ignora "red_active vazio" — mesmo bypass que o azul já
tem em arcane_feint_match._start_beat (ver o comentário lá: "é o botão
de pânico do jogo — precisa poder cortar na frente de qualquer coisa
que o herói esteja fazendo"). Sem isto o clique do cliente ficaria
esperando o vermelho ficar livre pra disparar, ao contrário do azul
(que interrompe na hora).

SÓ "red_active" (não "red_project"): igual ao azul, que só olha
blue_active em order_planning.gd/_consume_blue_queued_order (nunca
blue_project) — abandonar um ritual próprio em canalização pra atender
outra ordem é comportamento normal (ver _maybe_abandon_departed_project),
não um bloqueio. Exigir red_project vazio aqui travava o vermelho: com
o herói dele PARADO canalizando (red_active já vazio, red_project não),
um clique em INTERROMPER ficava preso pra sempre em _pending_client_intent
— o herói só ia interromper depois de terminar sozinho o que já estava
fazendo, e "seja lá o que for" que ele estivesse castando bastava pra
travar o interromper (bug relatado pelo usuário 2026-09-04).

A ordem foi traduzida no CLIQUE e está congelada desde então (ver o
cabeçalho de _pending_client_order). O fallback pra tradução tardia só
cobre intenção antiga guardada antes desta correção.

A ÚNICA coisa que a espera pode ter invalidado de verdade: alguém ocupou o
lugar. Vale só pras ordens que ERGUEM algo (torre e blefe de construção
carregam "slot"); as outras miram uma célula que já tinha dono. Sem esta
reconferência, congelar a tradução deixaria o cliente plantar torre em
cima de torre.

só falta ouro: continua agendada

## `_clear_pending_client_order()`

Some com a ordem agendada do cliente — as DUAS metades (o clique cru e a
tradução congelada dele) sempre juntas, senão `red_queued` (ver
build_snapshot) continuaria dizendo ao cliente que a placa dele está viva.

## `_translate_intent()`

Traduz {action, cell, slot} vindo do cliente numa ordem do time "red",
usando as mesmas checagens do game._plan_at só que do lado vermelho.
`check_gold` false = devolve a ordem mesmo sem ouro pra pagá-la agora. Quem
pediu isso decide o que fazer com a falta (ver host_enemy_order, que a
mantém agendada, e _seal_client_preview, que desenha a placa com a contagem
de turnos).

Variante A/B (ver client_send_click) — só "tower" e "upgrade" usam;
"feint"/"feint_upgrade" locais também nunca carregam "variant" (ver
order_planning.gd), então nem tentam ler daqui.

HINO — fica ANTES da checagem de célula porque o alvo dele não vem do
clique: é sempre a célula da Relíquia (ver hero_anthem_system.
target_cell), então o host resolve por conta própria e nem olha a célula
que veio do cliente. FALTAVA: "hero_anthem" não estava no `match` lá
embaixo, caía no `_: return {}` e a ordem era descartada em silêncio —
o cliente apertava HINO no leque de emote, o clique chegava no host e
morria ali. Era por isso que o herói dele ficava parado sem fazer nada
(relatado pelo usuário 2026-09-03).

Mesma trava do botão no cliente (ver EmoteSystem._anthem_available): o
HINO só sai com o CENTRO DO MAPA LIVRE — sem marcador de evento, sem
leilão, sem congelamento dramático de pé.

ULTIMATE DE HERÓI (2026-09-03, feature pro vermelho): mesma ideia do
HINO acima — sem alvo de célula nenhum (é a virada inteira que ele
ocupa, ver HeroUltimateSystem._begin), então fica ANTES da checagem de
célula. Sem custo (é ganho por CARGA, não por ouro — ver
HeroUltimateSystem.charge/is_ready, já checado no cliente antes de
mandar o clique e de novo aqui pelo host_enemy_order/_begin_order).

O CLIENTE manda a célula CRUA que ele clicou (ver
order_planning._plan_at, ramo do cliente) — e desde 2026-09-05
clicar no HERÓI inimigo vale tanto quanto clicar na obra dele.
Quem traduz uma coisa na outra é a mesma função que o host usa no
clique local, então os dois lados aceitam exatamente os mesmos
alvos; sem isto, o atalho novo funcionava só pra quem hospeda.

SEM CARGA, SEM ORDEM (2026-09-06). O gate de ouro no fim desta
função deixou de segurar o INTERROMPER — com carga na mão ele
custa 0 e passa sempre. Aqui é o espelho vermelho do gate que
order_planning._plan_at faz no clique local do host.

TORRE PRÓPRIA AINDA EM CONSTRUÇÃO e PORTAL da faixa de virada
(2026-09-03, ver order_planning._plan_at pro espelho do lado
HOST/blue): faltavam aqui os dois ramos que o clique local já
tinha — sem eles o CLIENTE clicava "Upgrade Feint"/"Profanar
Feint" numa torre nascendo ou no portal inimigo e o host
traduzia como um blefe de CONSTRUÇÃO qualquer (o "else" de
baixo), o tipo errado de blefe pro que o botão prometia.

Blefe de CONSTRUÇÃO só pode nascer no LADO DO CLIENTE (vermelho,
x >= 6) — espelho da trava que o host-local já tem pro azul em
order_planning._plan_at (ramo "feint", `cell.x <= 4`). Sem esta
guarda o cliente clicava FEINT numa célula vazia do lado do P1
(host) e o host montava um blefe de construção lá, do lado
errado (bug relatado pelo usuário 2026-09-05). Célula que não
passa cai no `return {}` abaixo: clique recusado, sem ordem.

SEM ARQUÉTIPO NÃO EXISTE BLEFE DE CONSTRUÇÃO (2026-09-06, bug
relatado: "clico Feint, clico na célula e ele já cria qualquer
coisa lá"). Este ramo montava a ordem sem `slot` nenhum e o
host erguia o fantasma de um arquétipo qualquer, que o jogador
nunca escolheu. Quem escolhe é o menu de ícones da célula (ver
order_planning._unhandled_input, ramo do cliente, e
TowerBuildIconRow) — e ele manda `feint_tower` COM slot, no
ramo logo abaixo. Um "feint" cru numa célula vazia só chega
aqui por caminho velho: recusado.

BLEFE DE ARQUÉTIPO (dock esquerdo com FEINT armado, ver
tower_system._start_tower_feint) — o cliente manda `action =
"feint_tower"` + slot. Faltava o caso aqui: caía no `_: return {}`
e o host descartava em silêncio, então o blefe de arquétipo do
CLIENTE nunca acontecia (latente, achado ao caçar o bug de lado do
ramo "feint" em 2026-09-05). Espelho exato do ramo "tower" acima:
_resolve_tower_anchor(..., "red") já grampeia a âncora pro lado do
vermelho, footprint precisa estar livre, e o formato da ordem é o
mesmo que order_planning._plan_at monta pro blefe local ("feint"
COM "slot" e "feeder_row").

## `_on_peer_left()`

A PARTIDA ACABA AQUI (2026-09-05). Antes só trocava esta linha de status
e o jogo continuava rodando sozinho — o host seguia simulando um
adversário que não existe mais, e o cliente ficava olhando um tabuleiro
congelado (nenhum retrato novo vai chegar) sem tela de fim nem botão
nenhum. Quem sumiu perdeu: mesmo funil da desistência (ver
scripts/net/net_surrender.gd), só que com a frase de "desconectou".
Vale nos DOIS papéis: no cliente não há mais host pra contradizer nada,
então ele mesmo fecha a própria partida.

Sem isto, se o parceiro cair com o menu de opções dele aberto, o aviso
"O OUTRO JOGADOR PAUSOU" ficava preso pra sempre (nunca chega um
send_pause_state(false) de quem já desconectou) — e no HOST, o gate de
simulação (game.online_paused_by_peer) ficaria travado true pra sempre,
a partida inteira congelada mesmo sem ninguém mais do outro lado.

## `record_projectile()`

HOST: stream

HOST: chamado por cada função que lança um projétil no mundo (torres e
tropas — ver os _launch_*/_fire_* em tower_system/troop_abilities/etc). O
cliente não simula combate, então sem isto ele nunca vê tiro nenhum. Guarda
só o caminho da cena + origem + destino; o cliente instancia a MESMA cena e
faz ela viajar em linha reta (sem dano — o dano já é do host). No-op fora do
modo host.

`level`: OPCIONAL (2026-09-05). Alguns projéteis MUDAM DE CARA conforme o
nível de quem atirou, lendo a própria propriedade `level` que o lançador
preenche depois do instantiate (ver TroopAbilities._launch_beholder_
projectile) — hoje o rojão do Diabrete (projectile_imp_rojao.gd, que desenha
o nível na tela) e o filhote que o Slime Chefe arremessa
(projectile_slime_filhote.gd, cuja skin É a slime daquele nível). O cliente
instancia a mesma cena mas nunca soube desse número, então via SEMPRE a
versão nível 1 — o caso 2/4 do checklist de online do CLAUDE.md, na variante
"o efeito aparece, só que errado". Quem não expõe `level` ignora o campo.
`target_net_id`: OPCIONAL (2026-09-08). O TELEGUIADO do host — quando
_fire_tower_projectile recebe a Dictionary da tropa alvo, o projétil curva
atrás dela (ver TowerProjectileFlight._move_projectile_homing_lively). Sem
este campo o cliente só sabia `to` CONGELADO no instante do tiro e mandava a
bala reta pro lugar VELHO da tropa: contra quem anda, ela "varava" o corpo e
pousava no vazio atrás (relato do usuário sobre a torre PORRADA — o soco é
corpo-a-corpo, então o desvio é a tropa inteira). Levando o net_id, o
cliente reancoram a mira na tropa LOCAL a cada passo (ver
NetVfxReplay._replay_projectile). 0 = sem alvo (bala reta, comportamento de
sempre — o pedregulho do Orc, por exemplo).

## `record_straight_shot()`

HOST: tiro RETO E SEM ALVO — a bala nasce em `from`, segue no rumo `dir` na
velocidade da própria cena e some quando sai da tela (hoje: a bala do canhão
da Torre_Vampire_MeleeBase, ver vampire_tower._vampire_spawn_cannon_ball).

Não dá pra usar record_projectile: aquele evento é ponto-A-ponto-B e o
cliente TWEENA a bala até o B num tempo fixo. Esta bala não tem ponto B —
desde 2026-09-07 ela não tem alcance nenhum, atravessa o campo inteiro e
pode errar de propósito. O que precisa viajar é o RUMO; o cliente instancia
a mesma cena e chama `launch_visual` nela (voo idêntico ao do host, só sem
dano — quem resolve acerto é o host). No-op fora do modo host.

## `record_cannon_aim()`

HOST: o canhão do túmulo GIROU pra mirar e tocou a animação de tiro. Sem
isto o cliente via a bala sair certa mas de um cano parado apontando pro
lado errado (o giro é decidido na simulação, que só roda no host). Não
instancia nada — a torre do cliente é a MESMA cena (ver _replay_lash pro
mesmo padrão), só se manda o cano pro mesmo ângulo e se toca a mesma
animação. No-op fora do modo host.

## `record_lash()`

HOST: bote de uma torre de ATAQUE PRÓPRIO — efeito permanente preso à
torre, que não instancia projétil nenhum (hoje o rabo da Infernal
MeleeBase, ver demon_tail_leash.gd). Não dá pra reaproveitar
record_projectile: não existe cena pra o cliente instanciar nem viagem pra
animar. O que vai é ONDE está a torre (a célula, que o cliente também tem
em game.tower_nodes) e pra onde ela bateu. No-op fora do modo host.

## `record_cone()`

HOST: efeito que NASCE num ponto APONTADO pra outro e NÃO viaja — o corpo
fica parado e quem se afasta são as partículas dele (hoje: o sopro de
dragão do Diabrete, ver infernal_tower._infernal_imp_fire). Diferente de
record_projectile em duas coisas que importam pro cliente: não existe
viagem pra animar, e o que precisa chegar certo é a MIRA (a rotação) mais
o NÍVEL da torre (cada nível tem um cone diferente na cena). Ver
NetVfxReplay._replay_cone. No-op fora do modo host.

`size`/`z`: OPCIONAIS, adicionados 2026-09-03 pro sopro do ULTIMATE do
Infernal (ver infernal_ultimate.gd::_breathe — mesma cena do Diabrete, só
maior e numa camada diferente). Omitidos (padrão 1.0/sentinela), o
comportamento é IDÊNTICO ao de sempre — o sopro do Diabrete continua sem
esses campos no pacote, `_replay_cone` só toca escala/z quando eles vêm.

## `_CONE_Z_UNSET`

Sentinela de record_cone: "z não informado, não mexe no z_index do nó" —
um int fora de qualquer z_index de verdade deste projeto.

## `record_ultimate_fx()`

HOST: efeito DECORATIVO de tiro único que nasce parado numa posição — usado
pelas 4 receitas de ULTIMATE DE HERÓI através de HeroUltimateFx.spawn/
spawn_after/spawn_ex (ground slam, weapon impact, x-slash, pilares/estouros
de fogo, sopro de morcego, respingo do Slime, ondas de terra/fogo, anel de
choque...). Ver o comentário grande em hero_ultimate_fx.gd/CLAUDE.md
"padrão 2/4" pro porquê disto ser necessário (as receitas rodam só no host).
`props`: propriedades que a CENA lê no próprio `_ready()` (direção da onda,
cor do respingo) — mesmo valor que o host usou, pro cliente montar a
MESMA cena. `apply_color`: recolore via `.apply()`/`modulate` (o anel de
choque com a cor do herói) — Color(0,0,0,0) = sem recolorir.

## `record_ultimate_travel()`

HOST: um corpo que NASCE em `from` e VIAJA até `to` em `duration` segundos
antes de sumir sozinho — meteoro do Infernal, caixão do Vampiro, bomba de
ácido do Slime. Reta com ease-in do início ao fim: mesma simplificação que
record_projectile já assume pra tiro comum ("a curva vira reta" — aqui não
tem nem a curva do arco/queda, só a trajetória reta equivalente).

SEM callback de pouso — de propósito. Alguns destes corpos (o caixão do
Vampiro, por exemplo) são NÓS DE GAMEPLAY DE VERDADE no host: abrem e
batem sozinhos por conta própria depois de pousar. Replicar isso rodaria
SIMULAÇÃO no cliente (proibido — ver CLAUDE.md). O dano já chega pela vida
sincronizada; isto aqui é só o corpo caindo/voando, puramente decorativo —
a explosão/poeira do POUSO em si (se houver) é um evento SEPARADO, gravado
normalmente por record_ultimate_fx quando o host chama HeroUltimateFx.spawn
no callback de pouso de verdade.

## `record_charge()`

HOST: efeito de CARGA de duas fases — nasce agora, carrega por `duration`,
e mais tarde alguém manda estourar (ver record_charge_release). `key`
identifica a instância entre os dois eventos; hoje é a célula da torre.
Ver NetVfxReplay._replay_charge. No-op fora do modo host.

## `record_charge_release()`

HOST: manda estourar a carga registrada com esta `key`. Se o evento se
perder no caminho, a própria cena se apaga sozinha no cliente (ver
beholder_charge_effect._safety_free).

## `record_event_grant()`

HOST: o AudioManager chama isto (hook `net_sfx_sink`, ver setup) a cada som
de tiro único que ele toca. Guarda caminho do arquivo + volume + bus já
resolvidos; o cliente recria idêntico (ver _replay_sfx). No-op fora do host.
HOST: o evento de mapa (célula de atributo, relíquia, gerador) acabou de
ser CONCEDIDO a `team` (ver map_event_system._start_grant_flash,
2026-09-05, pedido do usuário: "não quero texto quero algo visual" — sem
isto o cliente só via game.map_event virar {} no retrato e escondia o
marcador na hora certa, MAS sem o estouro de vitória colorido que o host
mostra — ver net_vfx_replay._replay_event_grant / net_match._apply_
snapshot, que agora espera este evento (ou o de baixo) antes de decidir se
esconde o marcador na marra).

## `record_event_lost()`

HOST: o evento de mapa se perdeu (ninguém foi, ou empate no leilão) — sem
time nenhum pra colorir, só esconde o marcador na hora, sem estouro. Ver
record_event_grant acima pro contexto completo.

## `flush_now()`

`delta` não é mais usado pro ritmo de envio (ver comentário em cima de
_last_send_ms) — o parâmetro fica só porque os dois lugares que chamam isto
(arcane_feint_match._process, no fim e dentro do freeze) já têm o `delta`
do frame à mão.
HOST: manda um retrato AGORA, ignorando o intervalo. Existe pro anúncio de
uma pausa dramática sair ANTES de Engine.time_scale zerar — ver
arcane_feint_match.begin_net_freeze_grace pro caso inteiro (com o tempo
parado a Fusion não escoa nada, e o cliente ficaria sem saber que a pausa
começou até ela acabar).

IGNORA o teto de ritmo (é o propósito da função) mas NÃO ignora o
controle de fluxo: furar a janela aqui recriaria, num pico, a fila que
net_stream_pacer.gd existe pra impedir. Com a janela cheia este anúncio
sai no primeiro envio livre — que, com janela 3, é dezenas de ms depois.

## `host_stream()`

JANELA DE DECISÃO no online: o mundo está parado e a Fusion do host só
escoa nos quadros de pulso (ver scripts/net/net_freeze_pulse.gd). Produzir
no ritmo normal aqui enche uma fila que só drena algumas vezes por segundo
— era isso que virava a golfada de "tudo aconteceu de uma vez" no fim da
janela. Nada se perde: não há movimento pra transmitir, só a ordem
recém-escolhida e o relógio da fase.

CONTROLE DE FLUXO (ver scripts/net/net_stream_pacer.gd): com a janela
cheia, o retrato deste frame simplesmente não é montado nem mandado. Isso
NÃO é perder informação — o próximo envio monta o mundo do jeito que ele
estiver na hora. Era a falta disto que transformava linha estreita em
atraso permanente ("a torre demora 2 turnos"). `_last_send_ms` fica como
está de propósito: assim o teto de ritmo não segura o envio no frame em
que a janela abrir.

build_snapshot() continua montando o tabuleiro INTEIRO (mais simples de
manter certo); _delta.build_packet() é quem decide se manda tudo
(keyframe) ou só a diferença contra o último retrato CONFIRMADO pelo
cliente — ver scripts/net/net_snapshot_delta.gd.

## `_stream_once()`

Um envio: monta o retrato, tira a diferença contra a base confirmada,
registra no pacer (que guarda a base pra quando o ACK dela chegar) e manda.
`logged` cronometra tudo e imprime a cada `debug_log_stream_every_n` envios.

## `_measure_weight()`

Peso do pacote pro HUD (ver _weight_bytes). 1 medida a cada _WEIGHT_EVERY
envios — `heaviest_keys` roda var_to_str em CADA chave de topo, o que é caro
demais pra fazer em todo retrato.

## `_log_stream()`

Print periódico do envio — ver NetMatchTuning.debug_log_stream_stats.

O que pesa DENTRO do pacote e o que a Fusion diz da linha — ver
scripts/net/net_stream_debug.gd. É o par de números que decide
se o lag é payload nosso (bytes/chave gorda subindo com o
tabuleiro) ou fila do transporte (rtt subindo com bytes
parados).

## `_capture_tower_fx()`

HOST: estado visual "íntimo" de cada torre — nós que ligam/desligam por
fora do padrão nível 1/2/3 (caixão do Vampiro fechado/aberto/vazio, névoa,
animação do cultista...) via tween/callback direto no vampire_tower.gd, que
só roda no host. Sem isto essas torres ficam sempre no estado padrão da
CENA no cliente (ex.: caixão nunca abre). Genérico por design: varre
qualquer CanvasItem/CPUParticles2D/AnimatedSprite2D dentro do nó da torre,
não lista nome de herói nenhum — funciona pra qualquer torre futura com o
mesmo padrão.

## `_FX_SKIP_CLASSES`

Classes que NUNCA carregam estado visual nenhum, mas herdam de CanvasItem e
por isso caíam na varredura genérica abaixo. Achado 2026-09-03: as cenas de
torre têm 73 Area2D + 73 CollisionShape2D no total (contra 13
AnimatedSprite2D e 6 CPUParticles2D) — ou seja, mais de um terço do campo
mais gordo do retrato era o `visible` de caixa de colisão, que o cliente
nem lê. Área de tiro é lógica do HOST; o cliente não simula combate.

## `_capture_fx_recursive()`

Não desce nem nos filhos: dentro de uma Area2D só mora colisão.

## `_apply_tower_fx()`

CLIENTE: aplica o estado capturado por _capture_tower_fx. Chamado DEPOIS de
tower_system._sync_tower_nodes() — essa função já acerta a visibilidade
nível 1/2/3; isto aqui refina os sub-nós que ela não conhece.
CLIENTE: aplica só as torres que MUDARAM neste retrato (ver
NetSnapshotDelta.take_dirty_sub) — `true` quer dizer "chegou keyframe,
aplica tudo". Antes isto varria TODA torre do tabuleiro a cada retrato:
um get_node_or_null() por nó de cada torre, centenas de buscas 10x por
segundo, num campo que cresce a cada torre construída. Custo de CPU do
CLIENTE que subia junto com o tabuleiro — candidato direto ao "FPS baixo
no cliente" que piora durante a partida.

`true` (ou qualquer coisa que não seja a lista de sujos): chegou
keyframe — aplica o tabuleiro inteiro, como fazia sempre.

## `build_snapshot()`

DUAS passadas: a segunda precisa que TODA tropa já tenha net_id, porque
o aliado do vínculo de sangue pode vir depois na lista.

Vínculo de sangue do Vampiro por ID em vez de referência viva — ver
"blood_bond_ally" em _SKIP_KEYS.

TETO DE EFEITOS POR RETRATO (2026-09-06, 6ª rodada): "vfx" é uma fila de
eventos que SEMPRE viaja inteira (ver NetSnapshotDelta._ALWAYS_SEND_KEYS)
— ela não tem diferencial que a segure. Numa briga de horda, cada tiro de
cada torre e cada bote entra aqui, e o retrato inteiro engorda junto. O
`sfx` já tinha teto desde sempre; este faltava. O que passa do teto é
descartado (o efeito é decorativo e dura um piscar), nunca o estado.

FASE DE REVELAÇÃO (ver game.REVEAL_SECONDS): o cliente não roda a virada,
então só sabe da pausa se ela vier no retrato. Mando o TEMPO QUE FALTA
(não o timestamp do host — relógios diferentes) e as entradas já prontas;
o desenho é o mesmo renderer._draw_order_reveal que já roda nos dois.

DURAÇÃO TOTAL da janela — mesma ideia de freeze_total_seconds logo
abaixo, e faltava. Sem ela o cliente não tinha como reconstruir
`reveal_started_ms`, que é de onde MatchRenderer._draw_order_reveal
tira TODA a encenação da janela: a entrada escalonada das placas
(REVEAL_FIRST_DELAY/REVEAL_STAGGER), o fade de entrada de cada uma e
a piscada de atenção aos 0,5s. Com `reveal_started_ms` parado em 0
no cliente, `elapsed` virava "tempo desde que o jogo abriu" — sempre
gigante, sempre depois do fim de todas essas animações: as placas
apareciam de uma vez, secas, sem escalonar nem piscar.

Congelamento dramático (relíquia / feint flagrado / INTERROMPER): o
cliente precisa dele pro ZOOM + véu P&B (match_ui._update_event_dim_and_zoom)
e pros cacos do cancelamento. Mando tempo-que-falta + duração-total (não os
timestamps do host) + tipo + foco.

IDENTIDADE do congelamento — ver game.freeze_seq e
_apply_freeze_window.

INVESTIDA DO INTERROMPER (freeze_kind "dash", ver
scripts/rituals/interrupt_dash.gd): o cliente precisa saber só DE ONDE
PRA ONDE o herói está atravessando — o TEMPO ele já tem, é o da própria
janela de congelamento, que _apply_freeze_window ancora no relógio
local dele. Dicionário NOVO a cada retrato (não game.interrupt_dash
direto): o diferencial guarda o último enviado, e mandar a referência
viva faria ele comparar o dicionário com ele mesmo.
_sanitize como todo o resto que é aninhado: ele é quem quantiza os
floats (ver TUNING.float_quantum) e filtra tipo que não atravessa.

Cliente ainda tem ordem AGENDADA esperando (ver host_enemy_order): é
o que mantém a placa "AGENDADA/PRONTA" na tela dele até a ordem sair
de verdade. Antes a placa sumia na virada seguinte, desse ou não
desse pra pagar.

QUAL virada já teve (ou pulou de propósito) a janela de decisão. É a
válvula de TurnPhase.can_act(): "só trava o dock quem JÁ TEVE a janela
desta virada". O cliente só carimba isso sozinho enquanto a janela está
ABERTA no retrato — quando o host PULA a janela (preparação do Turno
Zero, ver RevealPhase._begin_order_reveal + note_window_skipped), nada
viaja e o cliente lê "esta virada nunca teve janela" → dock destravado o
2º turno inteiro, com a luta acontecendo (bug relatado 2026-09-06).

Golpe de núcleo que veio pelo PORTAL da faixa de virada (ver
game._pulse_core via_lane): segundos-que-faltam do pulso, > 0 só na
janela curta em que o portal está tremendo. O cliente cruza isto com a
queda de *_core pra saber ONDE encenar o impacto.

RELÓGIO DA PARTIDA (2026-09-06, relato do usuário: "no cliente online
o relógio em torno da dock dele não está rodando"). Ele é tempo de
PAREDE medido de game.match_started_ms, e no cliente esse marco nunca
valeu: `match_started_ms` nasce no _ready (ver MatchBootstrap) e é
REESCRITO quando o Turno Zero termina (TurnZeroSystem), passo que só o
host executa — o cliente nunca avança fase sozinho. Resultado: o
relógio dele contava de um marco errado, e o desconto de pausa
(MatchPauseClock) nem roda lá, porque o cliente sai cedo em
MatchLoop.process.

Mando o VALOR JÁ PRONTO (segundos decorridos, com a pausa de menu já
descontada) em vez do timestamp do host — relógios de máquinas
diferentes, mesma regra de reveal_seconds_left/freeze_seconds_left.

Relógio de animação do HOST. O cliente PRECISA adotar este valor: as
animações de ataque/morte das tropas medem (animation_clock -
troop.attack_started); com o cliente contando o próprio relógio à parte,
essa conta dava lixo e o ataque nunca animava.

FAIXA DE VIRADA (ver comeback_lane_system.gd): viaja a DECISÃO, não a
geometria — tudo que a faixa faz é derivado do lado sorteado. Sem
isto o tabuleiro do host crescia (~8min de partida) e o do cliente
não: chão, fileiras, portais e câmera diferentes dos dois lados.

TURNO ZERO (ver scripts/match/turn_zero/turn_zero_system.gd): viaja o
RESULTADO do sorteio e a FASE da abertura, nunca a semente — duas
máquinas sorteando "o mesmo" número é exatamente o formato de bug que
esta fila já conhece. O cliente não avança fase sozinho: ele espelha
o que chega aqui (ver TurnZeroSystem.apply_net). Some do retrato
quando a abertura acaba.

APAGÃO TOTAL — nunca viajou (achado 2026-09-03 numa varredura pelo
padrão 1 do CLAUDE.md, enquanto o turno zero era escrito; NÃO foi
relatado pelo usuário). Sem estes três, o cliente jamais via o
apagão: o contador dele fica parado no valor inicial porque quem o
decrementa é TowerSystem._tick_blackout, simulação host-only. Na
prática o cliente não via o marcador na célula central, nem a
contagem, nem as torres apagarem (MatchRenderer._draw_blackout_marker
/ _update_disabled_tower_fx / MatchLightingSystem leem justamente
estes campos). Isso passou a doer muito mais agora: o apagão é 1 das
3 faces do caça-níquel, então em ~1/3 das runs online o clima INTEIRO
da partida seria invisível de um dos lados.

GERADOR (2026-09-03, ver blackout_shield.gd): quem religou e escapa
deste apagão. Sem ele o cliente desenharia o X e apagaria a luz das
DUAS metades do tabuleiro mesmo tendo vencido a disputa — quem decide
torre a torre é game.blackout_hits, que lê exatamente este campo.

CHEGADA DE EVENTO (2026-09-07, ver scripts/events/event_stage.gd): o
cartaz "EVENTO", a janela de 20s e o holofote P&B são estado do HOST
e viajam PRONTOS — id do evento, fase e célula. O cliente não avança
fase sozinho (EventStage.tick devolve cedo nele): ele reancora o
relógio local toda vez que a FASE muda, mesma técnica do congelamento
dramático (_apply_freeze_window). O texto da janela sai do id aqui do
lado de lá, então nenhuma string passa pela rede.

COMEMORAÇÃO DE CONQUISTA DE EVENTO (2026-09-05, ver scripts/events/
event_grab.gd): {team, cell, prize_key} enquanto o herói vencedor faz
a pose de vitória com o mundo congelado. O TEMPO da comemoração o
cliente já tem — é a própria janela de freeze_kind "event_grab", que
_apply_freeze_window ancora no relógio local. Só o de/para lógico
viaja. game.map_event carrega "won_by" (vem no _sanitize acima), que é
o que mantém o marcador do cliente vivo até a comemoração acabar.

EMOTE DO HINO (ver scripts/heroes/hero_anthem_system.gd): {cell, beat}
enquanto o herói canta na célula do evento. sync_band() (chamado nos
dois lados) instancia/segue/libera a dupla de tocando.tscn a partir
disto. A caminhada e a pose de dança já viajam por blue_path/
blue_project/hero_animation.

A agenda da CÉLULA DE ATRIBUTO entrou em 2026-09-03 (padrão 1 do
CLAUDE.md: estado que só o host tinha), pro fantasma do evento acender
conforme a batida se aproximava. O fantasma saiu em 2026-09-05 e hoje
ninguém no cliente lê este campo; ele fica porque é uma linha e porque
o próximo desenho de agenda (aviso de janela, contagem) vai querê-lo.

A ORDEM e o ESTÁGIO das células: é deles que sai QUAL das três
(força/defesa/velocidade) vem na próxima janela, e é isso que a
REVELAÇÃO DO TURNO ZERO mostra na tela (ver
EventIcon._attribute_icon_name). A ordem é embaralhada uma vez por
partida no HOST — sem mandá-la, o cliente revelaria no splash uma
célula diferente da que vai aparecer no tabuleiro.

CENA DE PAGAMENTO DO LEILÃO (ver auction_payout_scene.gd): só o de/para
lógico viaja — {winner, loser, amount, mode}. O TEMPO da cena sai da
janela de freeze kind "auction", que _apply_freeze_window já reancora no
relógio local do cliente.

Modal de confirmação dupla (contest/célula de atributo/faixa de
virada — ver MatchUI._begin_dual_confirm). FALTAVA aqui: sem isto o
aviso nunca aparecia pro cliente nenhuma vez (relatado pelo usuário
2026-09-02) — o cliente nem sabia que existia um modal esperando OK.

TEMPO QUE FALTA, não o timestamp do host (mesmo motivo de
reveal_seconds_left/freeze_seconds_left acima: relógios diferentes
em máquinas diferentes). 0 = sem prazo (ver `timeout_seconds = 0`
em _begin_dual_confirm — hoje ninguém usa, mas o cálculo já cobre).

CACOS DO RITUAL CANCELADO (ver ritual_system._mark_cancelled_ritual):
a barra que se quebra, o rótulo riscado, as moedas do troco. É a
encenação inteira do INTERROMPER e do feint flagrado, e nunca viajou
— o cliente rodava `_update_cancel_marks()` numa lista sempre vazia
(relatado pelo usuário 2026-09-03: "os efeitos visuais do INTERROMPER
e do feint não estão funcionando... a barrinha quebrar").

Vai CRU, com o `started_ms` do relógio do HOST, e junto vai o
"host_ms" abaixo pro cliente converter. É de propósito: assim a lista
não tem NENHUM campo que muda a cada tick, então o delta a manda uma
vez quando ela aparece e uma vez quando some, em vez de remandar os
cacos inteiros 10x por segundo pelos ~3s que eles duram.

Relógio de parede do HOST neste retrato. Só serve pra converter
timestamp de host em timestamp local (hoje: cancel_marks). Um int por
retrato.

CARGAS DE INTERROMPER (2026-09-06, ver
scripts/match/interrupt_charges.gd): quatro ints soltos, misturados
aqui com `merged`/`ic_*` logo abaixo. Carga é informação de DECISÃO —
o cliente não pode ver 2 na placa e o host cobrar 1 —, então a conta
roda só no host e o resultado viaja pronto.

DESISTÊNCIA (ver scripts/net/net_surrender.gd): quem jogou a toalha.
Só o host sabe — o cliente que desistiu mandou uma ordem e não mexeu
em nada sozinho — e a tela de fim dos DOIS lados lê isto pro
subtítulo. Sem este campo o lado remoto leria "Núcleo destruído".

ULTIMATE DE HERÓI pro vermelho (2026-09-03): escrito só no HOST (ver
HeroUltimateSystem._begin), mas o botão do CLIENTE (LeftDock, lê o
time LOCAL — ver MatchUI._update_hero_skill_button) precisa saber se
JÁ FOI usado pra apagar o próprio botão. blue_hero_ultimate_used
nunca precisou disto (o dono do azul é sempre quem também é o host,
lendo o próprio campo local) — só o vermelho tem essa distância
host/cliente.

Buffs de CÉLULA DE ATRIBUTO por time (ver map_event_system.gd — só
roda no host). MatchUI._update_ui() lê isto pra desenhar os ícones
de buff (ver MatchUI.gd) e roda NOS DOIS lados (client_process
chama ela também) — sem mandar este campo, o cliente nunca tinha o
dado e o ícone de buff simplesmente nunca aparecia lá. Achado numa
varredura por esse mesmo formato de bug (2026-09-02), não relatado
ainda pelo usuário.

Carimbo da PRIMEIRA torre de cada time (ver ritual_system.
_complete_project) — HOST-ONLY na simulação (padrão 1 do CLAUDE.md):
sem viajar, o cliente nunca marca a própria primeira torre e o aviso
"EVOLUÍVEL" (MatchRenderer._draw_first_tower_upgrade_hint) nunca
nasce do lado dele.

Duração TOTAL do selo por célula — o cliente precisa dela pro contador
"n/N" da torre profanada (ver match_renderer._draw_seal_countdown);
disabled_towers sozinho só diz quanto falta.

Proteção anti-captura por turnos restantes (ver
ritual_system._resolve_beat / tower_system._tick_capture_immunity).
tower_context_menu.gd (roda nos dois lados) lê isto pra decidir se
oferece "CAPTURAR" no menu — sem sincronizar, o cliente sempre lia
"0" (nunca imune) e podia clicar CAPTURAR numa torre protegida; o
host corretamente recusava a ordem, mas o clique parecia "não fez
nada" sem nenhuma explicação. Mesmo achado da varredura acima.

Célula do "corpo" de uma torre grande (ranged/especial, várias
células) -> célula ÂNCORA dela (ver game._resolve_cell). FALTAVA
aqui: sem isto o cliente nunca tinha esse mapa (só o host preenche,
em ritual_system._complete_project), então clicar em qualquer
célula do corpo que não fosse a âncora exata não abria menu nenhum
— só a célula certa funcionava, tinha que "caçar o grid" (relatado
pelo usuário 2026-09-02). _resolve_cell já tinha um 2º fallback (o
footprint da torre AINDA EM CONSTRUÇÃO, via blue/red_project — esse
já funcionava online porque os projects já viajam no retrato); só a
torre JÁ PRONTA dependia deste dicionário que nunca chegava.

ULTIMATE DE HERÓI (item 4/18 da fila): fase/relógio/posição/facing do
golpe em andamento — tudo que a ENCENAÇÃO (hero_is_striking,
hero_draw_offset/scale, wants_echo, hero_faces_back, ver
match_renderer._draw_hero) lê de game.hero_ultimate_active. "recipe"
sai daqui (_SKIP_KEYS) — é a única chave HOST-ONLY, ver o comentário
lá. O resto ({} quando não há golpe rolando) é dado plano de sempre,
mesmo padrão de tower_footprint_owner/hero_buff acima.

CARGAS DE INTERROMPER: quatro ints soltos (ic_blue/ic_red e os dois
cooldowns), montados por InterruptCharges.net_state pra o nome das chaves
viver num arquivo só — quem lê é apply_snapshot, logo abaixo.

ATORDOAMENTO: dois ints soltos pelo mesmo motivo dos quatro acima (o delta
compara valor a valor e um sub-dicionário viajaria sempre). A POSE do
herói atordoado não vem daqui — ela pega carona no hero_animation, que já
viaja inteiro. Ver scripts/match/hero_stun.gd.

## `_tower_fx_snapshot()`

Ver TUNING.tower_fx_stride acima. O que fica guardado no cache é o
resultado JÁ SANITIZADO: tower_fx só tem bool/String/Dictionary (nada de
Node/Callable), então _sanitize aqui é uma cópia profunda pura — e rodá-la
a cada envio, num campo com centenas de entradas, era gastar CPU pra
produzir um dicionário de conteúdo idêntico ao do envio anterior. Guardar
o sanitizado troca isso por uma referência.

## `_sanitize()`

Copia recursiva só do que a rede aceita. Node/PackedScene/Callable viram
null (e chaves de dicionário com esse valor são puladas).

Ver TUNING.float_quantum: float vira TEXTO no _encode, e texto curto é
pacote menor E delta menor (campo que só treme na última casa decimal
para de contar como "mudou").

## `_quantize()`

Arredonda pro passo de TUNING.float_quantum. round(v*n)/n de propósito, e
não snappedf(v, q): snappedf(123.456789, 0.001) devolve 123.45700000000001
(18 caracteres de texto, pior que o valor original), porque 0.001 não é
exato em binário; a divisão por potência inteira cai em 123.457 (7).

## `_on_snapshot_received()`

CLIENTE

BASE ERRADA = NÃO APLICA (ver NetSnapshotDelta.can_apply). Um diferencial
montado em cima de um retrato que eu não tenho produz um tabuleiro que
não existe em lugar nenhum — ouro diferente do host, tropa teleportando.
O ACK abaixo sai IGUAL: é ele que diz ao host em que ponto eu realmente
estou, pra ele montar o próximo em cima disso.

packet pode ser um keyframe (tabuleiro inteiro) ou um delta (só o que
mudou); apply_packet reconstrói em _latest/_client_latest_troops o
retrato COMPLETO de sempre — dali em diante é o mesmo _latest de
sempre, _apply_snapshot não sabe (nem precisa saber) que existe delta.

CONFIRMA na hora, aqui mesmo — não no _process. O host só solta o próximo
retrato quando esta confirmação chega (janela), então cada frame de atraso
aqui é um frame a menos de ritmo pro cliente.

## `_on_snapshot_ack()`

HOST: o cliente confirmou o retrato `seq`.

## `debug_hud_line()`

Linha de rede do HUD de depuração (ver arcane_feint_match._update_debug_hud
e NetMatchTuning.debug_hud_net). "" fora do online.

COMO LER, no cliente: `idade` é há quantos milissegundos é o retrato que
está na tela. Ele oscila em torno de meio ida-e-volta e NÃO PODE CRESCER com
o tempo de partida — se crescer, a fila voltou. `rec` (recusados) subindo
sem parar = host e cliente em builds diferentes.
No host: `voo` é quantos retratos estão no ar sem confirmação; ele encostado
no teto o tempo todo com `pulo` subindo rápido quer dizer que a LINHA é o
gargalo (o jogo está mandando o mais rápido que ela aguenta, que é o certo);
`recup` subindo quer dizer que as confirmações não estão voltando.

Segunda linha: quanto pesa o retrato e QUAIS chaves pesam. É o
número que decide onde cortar quando o RTT sobe com o tabuleiro
cheio em vez de com a distância.

`tropas` = quantos grupos o cliente TEM; `corpos` = quantos deles têm um
nó de cena pra desenhar. É o par que separa as duas hipóteses do bug "a
torre atira no nada" (2026-09-06): se `tropas` bate com o do host e
`corpos` também, a tropa CHEGOU e está sendo desenhada no lugar errado
(problema de posição/interpolação); se `tropas` vier menor, ela não
chegou (problema de dado). São investigações opostas — sem este número
uma delas ia ser perseguida no escuro.

`retrato` = quantas tropas vieram NO FIO (o que o diferencial reconstruiu);
`tropas` = quantas sobreviveram à reconstrução do tabuleiro
(_reconcile_troops); `corpos` = quantas têm nó de cena pra desenhar. Os
três juntos fecham o diagnóstico num print só:
retrato < o `tropas=` do host -> o dado se perdeu na REDE;
retrato ok e tropas menor    -> perdeu na RECONSTRUÇÃO do cliente;
os três iguais e a tela vazia -> está tudo lá, desenhado no lugar errado.

## `_debug_snap_count`

DIAGNÓSTICO do cliente (ver NetMatchTuning.debug_log_dual_confirm): quantos
retratos chegaram no último segundo, e quando o aviso de confirmação dupla
muda de estado aqui. É o par de números que separa "o retrato parou de
chegar" de "o retrato chega mas o campo não vem".

## `_debug_count_snapshot()`

Só fala quando há aviso no ar ou quando ele acabou de mudar — senão vira
uma linha por segundo a partida inteira.

## `client_process()`

Substitui o _process inteiro no cliente (ver arcane_feint_match._process).

O ULTIMATE SEGURA OS PRAZOS DO TURNO NO CLIENTE TAMBÉM (2026-09-07). O
host faz o mesmo (ver MatchLoop._hold_turn_deadlines) — e tem que ser nos
DOIS, porque a janela de decisão do cliente é ANCORADA UMA VEZ e daí em
diante corre no relógio LOCAL dele (mesma técnica do congelamento, ver
_apply_freeze_window). Segurando só de um lado, a janela vencia no cliente
enquanto continuava aberta no host: foi assim que o usuário viu, jogando
com as duas janelas abertas, tropa não nascendo numa wave e o adversário
construindo torre em turno de combate.

`hero_ultimate_active` já viaja no retrato, então os dois lados sabem a
mesma coisa no mesmo frame, sem campo novo de protocolo.

Sem retrato novo: envelhece só o que é passageiro pra não congelar na
tela até o próximo chegar. O host manda o valor certo no próximo retrato.

PAUSA DRAMÁTICA no cliente (item 18 da fila, 2026-09-03): "era pro herói
chegar, o tempo parar, causar o drama, e só então acontecer o ataque —
no cliente ele chega e já bate". Causa: por decisão de projeto o cliente
NUNCA toca em Engine.time_scale (mataria a Fusion deste lado — mesma
causa raiz do item 17/net_pause_guard.gd), então nada aqui parava
sozinho durante o congelamento sincronizado (freeze_until_ms, ver
_apply_freeze_window). Gate MANUAL em vez disso: quando o congelamento
já passou da rampa de câmera lenta (_client_world_frozen espelha o
`elapsed >= CANCEL_SLOWMO_SECONDS` que ritual_system._update_freeze usa
pra travar o Engine.time_scale do host em 0), simplesmente não avança
os dois relógios que dirigem a encenação — o resto do congelamento
(cacos do cancelamento, HUD, redesenho) já roda incondicionalmente mais
abaixo, igual o ramo congelado do host.

Relógio de animação: anda SEMPRE pra frente, com a velocidade
corrigida de leve rumo ao do host — ver _sync_animation_clock.

Achado 2026-09-03 ("marcha travada, parece 5fps, quase teleportando" —
idle/ataque ficam lisos porque calculam o frame na hora a partir de
animation_clock, e projéteis são um tween LOCAL de 60fps; só a MARCHA
depende de `troop.x`, que só muda quando um retrato novo chega, ~10x/s
— ver TUNING.snapshots_per_second). _interpolate_troop_positions()
suaviza SÓ a posição desenhada, todo frame, entre o `x` recém-chegado
de cada tropa e o anterior — _troop_world_position() (troop_visuals.gd,
compartilhado com solo) não muda nada, continua lendo troop.x de sempre.

HERÓIS SOLTOS NA FASE DE DECISÃO — o espelho, deste lado, do que
HeroHomecoming faz no host (ver scripts/heroes/hero_homecoming.gd,
2026-09-06). Lá o herói ocioso volta pro cantinho e fica em idle com
o mundo parado; aqui o cliente PRECISA do mesmo relógio andando,
senão a caminhada que chega no retrato é desenhada sem interpolação
e o sprite trava num quadro só — foi o que o usuário viu com o host
já certo ("o cliente ainda trava").

SÓ o relógio de animação, e SÓ na janela de decisão: estado de
partida, posição de tropa e o resto da encenação continuam
congelados, exatamente como nos outros freeze_kind (cancel, dash,
event). Mesma taxa corrigida do ramo de cima (ver
_sync_animation_clock) pra não abrir defasagem com o host bem no
trecho em que ele também está somando.

ARMAS DA TORRE ELITE DO ORC (bug 2026-09-04: "as tropas são bufadas com
armas mas não aparece que estão carregando"). O rack nasce dentro da
rajada da torre, código que só roda no host — aqui ele é remontado a
partir de troop["weapon_rack"], que veio no retrato. DEPOIS de
_sync_troop_visuals de propósito: é ela que garante que visual_nodes[0]
(o corpo onde o rack pendura) existe neste frame.

Nós visuais/sonoros que o host recria todo frame no _process e que o
cliente também precisa: anel/barra do ritual, TORRE CRESCENDO durante o
cast, marcador de fim de rota, loop de som "castando". Todos leem só
estado que já vem no retrato (blue/red_project, blue/red_active), então
aqui é só chamá-los na mesma ordem do host.

COMEMORAÇÃO DE CONQUISTA DE EVENTO (ver scripts/events/event_grab.gd): a
arte que sobe na cabeça + o fade do marcador do chão. Lê só game.event_grab
(chegou no retrato acima) e a janela de congelamento (já ancorada local por
_apply_freeze_window). No host isto roda por map_event_system.tick.

EMOTE DO HINO: a dupla de tocando.tscn segue/some pelo game.anthem_dance_
band que chegou no retrato acima (no host isto roda em _process).

ZOOM + véu dos eventos (relíquia / feint flagrado): lê só freeze_* que
agora vem no retrato. Fantasma da torre no mouse + piscada de torre selada:
o cliente também escolhe ação e planta torre, então precisa desses dois.

FAIXA DE VIRADA: só a encenação de câmera (ver
ComebackLaneSystem.client_tick — no cliente ela nunca dispara nada).

Modal de confirmação dupla (contest/célula de atributo/faixa de virada —
ver MatchUI._begin_dual_confirm): dual_confirm_kind já chegou pelo
retrato acima (_apply_snapshot); aqui só mostra/esconde o painel certo.

ULTIMATE DE HERÓI — a ENCENAÇÃO (câmera/tremor/tarjas/faixa, ver
hero_ultimate_stage.gd). Mesma posição relativa que o host usa (antes do
corte por congelamento) pelo mesmo motivo: stage_process() roda em
TEMPO REAL (Time.get_ticks_msec), não no `delta` do jogo, então a
entrada do golpe se anima com o mundo já congelado por
_client_world_frozen() acima. As TRANSIÇÕES de fase (abrir/assentar/
fechar a cena) são disparadas por _apply_hero_ultimate, chamada de
_apply_snapshot — aqui é só o frame a frame.

...e o RELÓGIO DO GOLPE anda localmente entre um retrato e outro
(2026-09-07). Desde que o quadro do sprite passou a sair desse relógio
(HeroUltimateSystem.swing_pose_frame — é assim que o efeito nasce no
quadro do machado), deixá-lo parado entre retratos faria a animação do
golpe pipocar no ritmo da rede em vez de correr a 12 fps. O cliente não
roda golpe nenhum com isso: `clock` aqui só desenha, e o próximo retrato
do host reancora o valor (mesmo delta+keyframe do resto).

PULSO DE DANO NO NÚCLEO: no cliente o _process de arcane_feint_match sai
cedo (linha ~2255) e nunca chega no decaimento desses timers lá embaixo —
sem isto, o _pulse_core disparado por _apply_snapshot acendia a vinheta
vermelha e ela NUNCA apagava. Mesmo decaimento que o host faz no _process.

## `_clock_error`

Quanto o relógio do host estava adiantado (+) ou atrasado (-) em relação ao
nosso na última vez que olhamos. Ver _sync_animation_clock.

## `CLOCK_RESYNC_JUMP`

Diferença (em segundos) a partir da qual não dá mais pra corrigir de leve —
é começo de partida, reconexão ou congelamento longo. Aí pula de uma vez.

## `CLOCK_CATCHUP_GAIN`

Quanto da diferença vira correção de VELOCIDADE, e os limites dela. 10% pra
cada lado é imperceptível numa animação e fecha um atraso de 100ms em ~1s.

## `_sync_animation_clock()`

CLIENTE: o relógio de animação do host, sem os solavancos.

Era `game.animation_clock = <valor do host>` cru, a cada retrato. O problema
é que entre um retrato e outro o cliente ADIANTA o relógio dele sozinho
(60fps), e aí o retrato seguinte — que carrega um valor montado ~100ms atrás
no host, mais o tempo de rede — EMPURRA O RELÓGIO PRA TRÁS. Tudo que é
desenhado a partir dele anda de ré por alguns frames: a posição interpolada
do herói (ver HeroMotion.draw_pos, que mede `animation_clock - walk_started`)
simplesmente PARA e volta, que é exatamente a queixa do usuário
(2026-09-03): "o herói do cliente dá umas paradinhas por uns poucos frames e
volta a andar", "teleportes curtos".

A ideia do usuário — deixar o cliente propositalmente um pouco atrás — está
certa, e é isto aqui: em vez de um atraso fixo, o relógio local NUNCA anda
pra trás e a diferença pro host vira uma correção de VELOCIDADE (±10%, ver
as consts). Ele se acomoda naturalmente uns milissegundos atrás do host e
fica lá, liso. Pulo seco só quando a diferença é grande demais pra ser
atraso de rede (começo de partida, reconexão, saída de um congelamento
longo).

Tipo explícito: `game` é Node2D puro pro compilador, então
`game.animation_clock` não tem tipo estático e o `:=` não infere nada
(mesma armadilha do `was_game_over` mais acima neste arquivo).

## `_interpolate_troop_positions()`

CLIENTE: roda TODO frame (60fps), diferente do retrato (~
TUNING.snapshots_per_second, hoje 10/s) — avança troop.x aos poucos rumo
a troop._net_x (o valor de rede mais recente, guardado por _reconcile_troops
em vez de escrever direto em troop.x). Sem isto a marcha só "pulava" pra
posição nova a cada retrato — lisa nas idle/ataque (calculadas na hora por
animation_clock) e nos projéteis (tween local de 60fps), só a marcha
dependia de um valor que só mudava ~10x/s, e lia como travada/baixo FPS
(relatado pelo usuário 2026-09-03). `factor` é a fração de UM INTERVALO DE
RETRATO que cabe neste frame — quanto mais frequente o retrato, mais curto
o intervalo e mais rápido cada frame precisa perseguir o alvo.

O fator é o quanto de UM INTERVALO DE RETRATO cabe neste frame — nem
mais, nem menos. A primeira versão disto (2026-09-03) usava
`delta * snapshots_per_second * 3.0`: a 60fps e 10 retratos/s isso dá
0,5 por frame, ou seja, a tropa cobria metade da distância que faltava
no PRIMEIRO frame, quase toda no segundo, e passava os outros 4 frames
do intervalo praticamente PARADA esperando o próximo retrato. Continuava
lendo como marcha travada — era essa a queixa que sobrou ("ainda
travadinha") depois da correção anterior. Sem o `* 3.0`, o alcance da
perseguição dura o intervalo inteiro: velocidade quase constante, que é
o que o olho lê como marcha lisa.

A ALTURA dentro da lane larga (ver game.wide_central_lane) é o outro
eixo da marcha em cena2 — sem suavizar ela junto, a tropa desliza
liso no horizontal e continua pulando de degrau em degrau no
vertical toda vez que um retrato chega. Faltava na primeira versão.

## `_replay_sfx()`

CLIENTE: toca cada som que o host disparou desde o retrato anterior, no
MESMO volume/bus que o host calculou (jitter, troca dano↔ataque etc. já
foram resolvidos lá). Ver AudioManager.play_networked.

## `_replay_vfx()`

CLIENTE: reproduz os efeitos que o host registrou desde o retrato anterior
— projéteis, sopros, o que for. A reprodução em si mora em
scripts/net/net_vfx_replay.gd (um tipo de efeito por função lá); aqui fica
só o guard de papel.

## `_sync_map_event_marker_hide()`

CLIENTE: esconde o marcador do evento de mapa quando o host diz que
game.map_event virou {} — SEMPRE depois de _replay_vfx no mesmo retrato
(ver client_process), pra dar chance ao "evgrant" desta mesma leva ligar o
estouro de vitória primeiro (ver map_event_system._start_grant_flash/
is_grant_flash_active). Se o "evgrant"/"evlost" daquele retrato específico
se perder no canal unreliable_ordered (mesma tolerância que projétil/ufx já
têm — ver o cabeçalho de net_vfx_replay.gd), este guard ainda esconde o
marcador sozinho assim que não houver estouro em andamento: nunca fica um
sprite órfão preso na tela só porque um pacote caiu.

## `_apply_snapshot()`

ECONOMIA EM DEGRAU (2026-09-04): renda e custo de ação mudam com a virada
(ver EconomyTuning). O cliente não roda `_start_beat` — sem esta linha a
HUD dele mostraria o preço da fase 1 a partida inteira, enquanto o host
cobra o da fase 2. Nada viaja no retrato além do `beat` que já viajava: os
dois lados calculam o mesmo número a partir dele.

A placa da ordem agendada vive enquanto o HOST ainda tiver a intenção
guardada (ver host_enemy_order / "red_queued"). Quem manda é o host, não
um palpite local: a ordem pode ficar esperando várias viradas até o ouro
fechar, exatamente como a do azul. Some quando ele consome (a ordem
virou red_active/red_project, que já vêm no retrato) ou descarta.

CARGAS DE INTERROMPER: só leitura no cliente. Ele não roda on_beat_start
nem spend — duas contas rodando dos dois lados divergiriam no primeiro
pacote perdido, e carga é o número em cima do qual o jogador decide.

PULSO DE DANO NO NÚCLEO (ver _client_prev_*_core): o host só chama
game._pulse_core dentro de troop_movement (que o cliente não roda), então
aqui a queda do valor É o evento. `_pulse_core` reempilha calor a cada
golpe sozinho, mas o retrato pode juntar vários golpes numa leva só —
chama uma vez por retrato em que caiu, o calor acumulado no host não
viaja e não faz falta pro efeito. Pula o PRIMEIRO retrato (prev == -1):
ali a "queda" seria só o cliente descobrindo o valor inicial.
via_lane = o golpe chegou pelo PORTAL da faixa de virada, não pelo campo
central (ver game._pulse_core): o host manda segundos-que-faltam no mesmo
retrato que carrega a queda, então > 0 aqui = esta queda foi pela faixa.

`game` é tipado Node2D puro aqui (sem class_name em arcane_feint_match.gd),
então `game.game_over` não tem tipo estático — := sozinho não infere e
quebra a compilação ("Cannot infer the type of was_game_over"). Tipo
explícito resolve sem precisar dar class_name pra partida inteira.

ANTES de game_over: a sequência de morte do núcleo abre a tela de fim
lendo `surrender_team` pro subtítulo — se chegasse depois, o painel já
teria nascido dizendo "Núcleo destruído".

Ver o comentário em build_snapshot() — sem isto o botão de ultimate do
CLIENTE nunca sabia que já tinha sido usado.

A TELA de fim de partida nunca aparecia pro cliente (relatado pelo
usuário 2026-09-02, mesmo vencendo): quem chama
match_ui._show_game_over_screen() é troop_movement._move_troops /
match_time_limit._finish_by_time, simulação HOST-ONLY que o cliente
nunca roda — `game.game_over` (este campo) já vinha sincronizado, só
faltava o EFEITO de mostrar a tela. blue_won/is_draw dão pra derivar
100% de blue_core/red_core (que já chegaram assim linhas acima) — são
exatamente a mesma conta que os dois lugares do host já fazem
(núcleo: blue_won = red_core<=0; tempo esgotado: por pontos, empate se
iguais) — não precisa mandar um campo novo só pra isso.

Pela sequência de morte do núcleo (2026-09-04), não direto pro
painel: senão o HOST veria o núcleo explodir e o CLIENTE pularia
para a tela de fim no mesmo instante, dois finais diferentes pra
mesma partida. Ver scripts/match/core_death_sequence.gd — empate
(fim por tempo) passa reto por ela e mostra o painel na hora.

TURNO ZERO: a fase da abertura e o resultado dos dois rolos. Aplicado
antes do resto do retrato por hábito de leitura — nada aqui depende de
ordem, o sistema só guarda estado e desenha (ver TurnZeroSystem.apply_net).

APAGÃO TOTAL — ver o comentário em build_snapshot: sem estes três o
cliente nunca via o evento acontecer.

Ver o comentário em build_snapshot() — sem isto, clicar numa torre
grande já pronta só abria o menu na célula-âncora exata.

Nó de torre NASCEU, sumiu ou trocou de nível/variante neste retrato:
_sync_tower_nodes() acabou de (re)criar corpo de torre, e um corpo novo
vem no estado padrão da CENA. Nesse caso reaplica o tower_fx INTEIRO em
vez de só as torres que a rede marcou como mudadas — senão uma torre
recriada ficaria com caixão/névoa/animação errados até o próximo
keyframe. Fora esse caso (o normal, quadro a quadro), só as mudadas.

Solta o fantasma de confirmação da torre assim que o host ACEITOU a ordem
(o time local já tem obra/ritual de construção rolando) — daí em diante
quem mostra "vai nascer torre aqui" é o anel de ritual, igual no host
(ver arcane_feint_match._start_beat). Espelha o _clear_tower_ghost de lá.

Host ainda não pegou a ordem — ou ela bateu (sem ouro / sem espaço)
e nunca vai virar obra. ~90 retratos (~6s) sem virar obra: solta.

RELÍQUIA + leilão + avisos flutuantes + provocações: o cliente não roda o
map_event_system, então recebe o estado pronto e só desenha (draw_marker /
world_alert_overlay já rodam no _redraw_world dos dois lados).
FAIXA DE VIRADA: o host decidiu abrir — o cliente roda o MESMO _open()
local com o lado que veio, e chega no mesmo tabuleiro. Ver
comeback_lane_system.open_from_host.

CHEGADA DE EVENTO — ver a chave "event_stage" em build_snapshot.

COMEMORAÇÃO DE CONQUISTA (ver scripts/events/event_grab.gd) — o nó da arte
acima da cabeça é criado/seguido/liberado por EventGrab.sync_visuals, que
o cliente chama todo frame em client_process lendo isto.

EMOTE DO HINO — a dupla de tocando.tscn (ver HeroAnthemSystem.sync_band,
chamado em client_process). O host limpa isto em on_beat_start; o cliente
só vê esvaziar aqui e sync_band solta o nó.

Cena de pagamento do leilão — o rio de moedas. Cru a cada retrato: quando
o host descongela e para de mandar, o cliente recebe {} e o desenho para.

Modal de confirmação dupla — ver o comentário em build_snapshot() e o
de _apply_dual_confirm logo abaixo (auditoria 2026-09-03: o prazo
precisa ser ANCORADO uma vez, não recalculado a cada retrato, senão o
teto de segurança dele nunca vence de verdade).

FASE DE REVELAÇÃO: reconstrói um prazo no relógio LOCAL a partir do tempo
que o host disse faltar. reveal_active() (== reveal_until_ms > 0) volta a
valer no cliente e renderer._draw_order_reveal desenha o véu/tracejado/
placas. As deixas de som vêm pelo canal de sfx (o host toca, streama).

Adota o carimbo de "esta virada já teve/pulou janela" do host — inclusive
quando a janela foi PULADA e nada mais viajou (ver "decision_window_beat"
em build_snapshot). Sem isto a válvula de can_act() destrava o dock no
combate do 2º turno. maxi() só como guarda contra retrato reordenado: o
cliente nunca fica à frente do host aqui.

Congelamento dramático — reconstrói início/fim no relógio local mantendo a
duração total, pra o zoom/véu (match_ui._update_event_dim_and_zoom) cair na
fração certa da rampa.

Acende o sprite do marcador da relíquia conforme o host. O lado de
ESCONDER mudou de casa (2026-09-05, ver record_event_grant/
record_event_lost acima e o comentário grande em _sync_map_event_
marker_hide, chamada em client_process DEPOIS de _replay_vfx): esconder
aqui, na hora que game.map_event vira {}, rodava ANTES de o evento
"evgrant" deste mesmo retrato ligar o estouro de vitória — o cliente
nunca via a cor, só o marcador sumindo seco.
"won_by" no retrato = relíquia JÁ CONQUISTADA (2026-09-05): o host já
escondeu o ícone do chão em map_event_system._grant e a arte está subindo
na cabeça do herói (EventGrab.sync_visuals, fase "carry", rodada logo
acima em client_process). Não reacender o marcador aqui — e apagá-lo se
um retrato anterior já o tinha criado.

## `CLIENT_ULT_PUNCH`

Tremor de câmera genérico aplicado a cada golpe detectado (ver
_apply_hero_ultimate), POR CIMA do que HeroUltimateFx.shake() já manda pro
cliente de verdade agora (cada `HeroUltimateFx.shake(game, amount)` de
dentro de uma receita chama `stage.punch(amount)` só no HOST — o cliente
nunca vê ESSE tremor específico, porque não roda a receita). Isto aqui é
só um reforço fixo, mais fraco que os reais (5.0-7.0), pra garantir ALGUM
peso mesmo se um evento de VFX específico se perder no canal
unreliable_ordered (o "ufx"/"utrv" do golpe pode não chegar; este pulso
genérico só depende de `tick` mudar, que é o próprio retrato).

## `_client_ult_hero`

Última fase/golpe/receita vistos, pra detectar TRANSIÇÃO (ver
_apply_hero_ultimate) — "-1"/"" = nenhum ultimate em andamento.

## `CLIENT_ULT_WATCHDOG_SECONDS`

TETO DE SEGURANÇA (2026-09-03, "o zoom out do host já foi feito, no
cliente o zoom ainda continua lá"): `hero_ultimate_active` é a ÚNICA parte
deste retrato que pode ficar PRA SEMPRE sem ser reenviada depois de UM
pacote perdido. Ele é uma chave de TOPO comum (não está em
NetSnapshotDelta._SUBDIFF_KEYS), e o diff de topo só inclui uma chave no
pacote quando ela DIFERE do que já foi mandado (ver
NetSnapshotDelta.build_packet, `full[key] != _last_sent.get(key)`) — e
`_last_sent` é atualizado como se TUDO que foi tentado tivesse chegado,
sem confirmação nenhuma (não existe ACK nesta camada). O golpe acontece 1x
na partida inteira: quando ele termina, `hero_ultimate_active` vira `{}` —
e depois disso NADA MAIS muda nele. Se o pacote que carrega ESSE `{}`
específico se perder no canal unreliable_ordered, o rastreador do host
NUNCA MAIS o inclui numa entrega futura (não há diferença pra detectar) —
o cliente só descobriria pelo próximo KEYFRAME (retrato inteiro,
incondicional), que pode levar vários segundos dependendo do tuning
(NetMatchTuning.keyframe_every_n_snapshots). Até lá, a câmera/zoom da
encenação (ver hero_ultimate_stage.gd) fica presa exatamente onde estava.

Este teto NÃO depende de nenhum pacote específico chegar: se a MESMA
identidade (hero+index) continuar "ativa" por mais tempo do que qualquer
receita de verdade dura, o cliente força o fim sozinho. Generoso de
propósito (a receita mais longa, Infernal, soma ~7,8s: FREEZE_SECONDS 1.7
+ LEAD_IN 0.3 + 5×0.74 + TAIL 1.15 + OUTRO_SECONDS 0.9) — só existe pra
cobrir a PERDA DE PACOTE, nunca deveria disparar numa rede saudável.

## `_client_ult_deadline_ms`

Quando a identidade atual (hero+index) vence este prazo, force-fecha (ver
acima). 0 = nenhum golpe rastreado ainda.

## `_force_end_hero_ultimate()`

Fecha a encenação e zera todo o rastreamento local — usado tanto pelo fim
NORMAL (retrato mostrou `hero_ultimate_active` vazio) quanto pelo TETO DE
SEGURANÇA (ver CLIENT_ULT_WATCHDOG_SECONDS). `stage.close()` já é seguro
de chamar mesmo se a cena não estiver de pé (ver hero_ultimate_stage.gd
`close()`, `if not _running: return`).

## `_apply_hero_ultimate()`

CLIENTE: aplica o retrato do ULTIMATE DE HERÓI (item 4/18 da fila) e dirige
a ENCENAÇÃO dele (câmera/tremor/tarjas/faixa, ver hero_ultimate_stage.gd) a
partir das TRANSIÇÕES do estado sincronizado.

No HOST, é `hero_ultimate_system._begin/_open_show/_advance/_finish` —
tudo dentro de `_process_ticks`, HOST-ONLY — quem chama
`stage.open/settle/set_focus/close` direto. O cliente NUNCA roda
`_process_ticks()` (regra do item 4: só `stage_process()`), então precisa
deste espelho aqui, comparando o retrato novo contra o que já tinha visto.

`recipe` é a ÚNICA chave que não viaja (referência viva de objeto,
descartada por _sanitize/_SKIP_KEYS — ver o comentário lá). Tudo que a
encenação lê dele são DUAS CONSTANTES por herói/golpe (ENTRY_DROP,
HERO_SCALE, ver hero_draw_offset/hero_draw_scale em hero_ultimate_system.gd)
— dado 100% público (a mesma tabela HeroUltimates.LOADOUT existe nos dois
lados), então o cliente reconstrói a SUA PRÓPRIA instância local só pra
isso. Ela nunca roda on_entry/run_tick/on_finish (dano e VFX de golpe —
isso é simulação, seria dobrar dano se rodasse aqui) — só existe pra
hero_draw_offset/hero_draw_scale terem o que ler.

TETO DE SEGURANÇA venceu (ver CLIENT_ULT_WATCHDOG_SECONDS) — o host
quase certamente já terminou o golpe há tempos e o pacote que
avisou isso se perdeu. Força o fim aqui, ignorando o que este
retrato específico ainda diz.

Recicla a receita local se for o MESMO golpe já em andamento — recriar
a cada retrato (10x/s) seria desperdício; ela é sem estado do lado do
cliente de qualquer jeito (só ENTRY_DROP/HERO_SCALE, ver acima).

Espelha HeroUltimateSystem._begin: abre a cena com a câmera indo pro
herói e a faixa com o nome do golpe estourando.
O CARTÃO também no cliente: hero_id e a duração da abertura vêm no
próprio retrato (entry_seconds é escrito por HeroUltimateSystem._begin).

Espelha HeroUltimateSystem._open_show: a câmera sai do zoom de
chegada e o show propriamente dito começa.

Espelha HeroUltimateSystem._advance: a câmera segue o herói andando
pela lane. Direto do retrato (10x/s, sem interpolação própria) —
suficiente pro passeio lento do golpe, não vale a complexidade extra
aqui.

Fase "outro" (saída): nada novo pra disparar aqui — a câmera já está
assentada por settle() e stage_process() sozinho conduz a saída quando
HeroUltimateSystem._finish (no host) chama stage.close(), espelhado
acima no ramo `incoming.is_empty()`.

## `_apply_dual_confirm()`

CLIENTE: aplica o AVISO DE CONFIRMAÇÃO DUPLA (leilão/célula de
atributo/faixa de virada — ver MatchUI._begin_dual_confirm) com um TETO DE
SEGURANÇA local, mesma família de correção que o hero_ultimate_active
recebeu (ver CLIENT_ULT_WATCHDOG_SECONDS) e reaproveitando a técnica de
"ancorar uma vez" que freeze_until_ms/reveal_until_ms já usam logo abaixo.

PROBLEMA (auditoria 2026-09-03, motivada pelo bug do hero_ultimate): a
versão antiga recalculava `dual_confirm_deadline_ms = agora +
dual_confirm_seconds_left` A CADA retrato, sem checar se já tinha um prazo
ancorado. `dual_confirm_kind`/`dual_confirm_seconds_left` são campos de
TOPO comuns (não estão em NetSnapshotDelta._ALWAYS_SEND_KEYS): o host só
os manda quando MUDAM desde o último envio, e `_last_sent` é atualizado
como se tudo tivesse chegado, sem ACK nenhum (mesma causa raiz do
hero_ultimate). Se o retrato que fecha o aviso (kind volta a "") se
perder no canal unreliable_ordered, o cliente fica com `_latest` PRESO no
kind antigo — e, pior, recalculando o prazo a cada retrato a partir de um
`dual_confirm_seconds_left` igualmente preso: `agora + valor_parado`
empurra o prazo PRA FRENTE pra sempre, ele NUNCA vence, e o modal nunca
fecha sozinho, mesmo tendo um cronômetro. Isso trava boa parte do input
do jogador enquanto durar (ver MatchUI._update_ui/_unhandled_input, que
leem `game.dual_confirm_kind` direto) — até o próximo KEYFRAME.

CORREÇÃO: ancora `dual_confirm_deadline_ms` só na TRANSIÇÃO pra um `kind`
novo (`_client_dual_confirm_active` != kind — mesma identidade que
`_client_freeze_seq`/`_client_ult_hero` usam), exatamente como
_apply_reveal_window fixa a janela uma vez em vez de recalcular. Dali em
diante o prazo só anda no relógio LOCAL — se ele vencer antes de um
retrato novo confirmar o fechamento, fecha aqui mesmo, sem depender de
mais nenhum pacote específico chegar (mesmo espírito do teto do
hero_ultimate, só que reaproveitando o prazo de verdade do aviso em vez
de uma constante arbitrária, porque aqui o prazo já é sincronizado).

TETO DE SEGURANÇA venceu: o host quase certamente já fechou este
aviso (por OK dos dois lados ou pelo próprio estouro de prazo, ver
MatchUI._finish_dual_confirm_if_ready) e o pacote que avisou disso
se perdeu. Fecha aqui, ignorando o `kind` que este retrato ainda
mostra.

## `_apply_match_clock()`

CLIENTE: o RELÓGIO DA PARTIDA (a contagem regressiva na caixa do dock, ver
scripts/ui/match_clock_dock.gd) ancorado no relógio local a cada retrato.

Reescrever `match_started_ms` — em vez de guardar o número e desviar
_match_elapsed_seconds — é de propósito: TODO mundo que conta tempo de
parede já lê aquele campo (MatchTimeLimit, ComebackLaneSystem, a própria
caixa do dock), então corrigir a ÂNCORA conserta os três de uma vez, sem
caminho novo. Entre dois retratos o relógio continua andando sozinho no
Time.get_ticks_msec local; cada retrato só reancora.

Não mexe no pause_clock: no cliente ele fica parado em 0 (MatchLoop.process
sai antes de tocar nele), e o valor que chega do host JÁ vem com a pausa
descontada — subtrair de novo contaria a mesma pausa duas vezes.

## `_apply_reveal_window()`

CLIENTE: monta a janela de revelação no relógio LOCAL. Duas correções em
cima do que existia (que era só `reveal_until_ms = agora + tempo_que_falta`):

1. RECONSTRÓI `reveal_started_ms`. Ele nunca viajava, ficava parado em 0 no
cliente, e é dele que MatchRenderer._draw_order_reveal tira a encenação
inteira (entrada escalonada das placas, fade de cada uma, piscada de
atenção aos 0,5s) — com 0, `elapsed` virava "tempo desde que o jogo
abriu", sempre depois do fim de todas essas animações, e as placas
apareciam de uma vez só, secas. O véu funcionava por acaso: ele só usa
a DIFERENÇA duration-elapsed, e o erro se cancelava ali.

2. FIXA A JANELA UMA VEZ, no instante em que ela começa pra este cliente, e
não recalcula a cada retrato. É isso que permite o piso de
TUNING.reveal_min_client_seconds valer de verdade: se o anúncio chegou
atrasado e sobrava meio segundo, o cliente mostra a janela por um tempo
legível em vez de um flash. Terminar um tico depois do host é
inofensivo — no cliente esta janela é só desenho, ele não simula virada.
O corte antecipado do host (ESPAÇO/ENTER, ver
reveal_phase._end_reveal_early) continua valendo na hora: ele chega como
tempo_que_falta = 0, e o `else` abaixo apaga a janela.

UMA revelação por virada (ver reveal_phase._begin_order_reveal, chamada
de _start_beat), então a VIRADA é a identidade da janela. Testar por
tempo em vez disso não serve: se o prazo local já venceu e um retrato
atrasado ainda trouxer "falta 0,05s" da MESMA virada, um teste de tempo
rearmaria a janela inteira de novo e a revelação apareceria duas vezes.

A encenação é medida a partir do COMEÇO da janela do host (duração
total), não do pedaço que sobrou — assim o escalonamento das placas cai
na mesma fração da janela que cai no host.

## `_apply_freeze_window()`

CLIENTE: o congelamento dramático (zoom + véu P&B da relíquia / do
INTERROMPER flagrado) no relógio LOCAL. Mesma armadilha que a janela de
revelação tinha, e aqui ela era MUITO mais visível porque o zoom é
contínuo:

A versão antiga recalculava `freeze_until_ms = agora + tempo_que_falta` a
CADA retrato. Como cada retrato leva um tempinho pra chegar, cada um deles
empurrava o prazo um pouco mais PRA FRENTE — e `t` (a fração do efeito, ver
MatchUI._update_event_dim_and_zoom) andava pra TRÁS a cada retrato novo. Na
rampa de saída isso lê exatamente como o usuário descreveu: a câmera começa
a voltar, "volta metade do caminho", um retrato chega e ela DÁ ZOOM DE NOVO
no mesmo lugar, e assim por diante. No fim, o host manda "acabou" enquanto o
zoom local ainda está no meio da rampa, e o `if not active` do
_update_event_dim_and_zoom devolve a câmera ao repouso de um frame pro
outro — o "volta 100% de um frame pro outro" da queixa.

Agora a janela é ANCORADA UMA VEZ, quando o congelamento começa (identidade
= game.freeze_seq), e roda no relógio local até o fim. `freeze_kind` e
`freeze_focus` são travados junto, porque são constantes durante o
congelamento no host e o _thaw() de lá os RESETA (focus vira (-1,-1)) — se
a gente continuasse copiando eles do retrato, a câmera passaria os últimos
frames da rampa mirando uma célula inválida.

E o fim: só apaga a janela quando o host disse que acabou E o relógio local
também já chegou lá. Assim a rampa de saída sempre termina inteira, em vez
de ser cortada no meio pelo aviso do host, que chega adiantado do ponto de
vista do cliente (ele começou tudo com o atraso da rede).

mesmo congelamento: quem manda daqui em diante é o relógio local

Travado junto com kind/focus e pelo mesmo motivo: o de/para da
investida é constante durante o congelamento dela, e o cliente desenha
a atravessada inteira (herói + clones) só com isso mais o relógio da
janela que acabou de ser ancorado logo acima. Ver
InterruptDash.draw_hero. Quem move a célula LÓGICA continua sendo o
host, e ela chega no retrato normal, no pouso.

O HOST DESCONGELOU ANTES DO PRAZO: ACABA AGORA
Bug de 2026-09-06, relatado assim: "as tropas ficam todas paradas durante
o COMBATE, e quando o turno de combate acaba elas se reposicionam em meio
segundo, tudo muito rápido".

A janela é ancorada UMA vez (o `return` do bloco acima) e daí em diante
quem manda é o relógio local — isso é certo pra encenação não tremer com
o jitter da rede. O que faltava era o outro lado da regra: a janela de
decisão TERMINA CEDO o tempo todo (os dois jogadores confirmam, ou o
ESPAÇO fecha, ver TurnPhase.commit_now), e o cliente não tinha como saber
— ele continuava contando os 20 segundos INTEIROS. Enquanto isso o host
já estava no combate: as tropas do cliente ficavam plantadas (o gate de
_client_world_frozen segura a interpolação, ver client_process) e, quando
o prazo local finalmente vencia, a perseguição exponencial jogava todas
elas de uma vez pra posição de agora — o "reposicionamento de meio
segundo". Ficou gritante quando a janela passou de 3s pra 20s.

`seq == _client_freeze_seq` é o que torna isto seguro: só encerra a
janela que EU ESTOU MOSTRANDO, e só quando o retrato daquele mesmo
congelamento chega dizendo que não sobra tempo nenhum. Retrato velho não
consegue disparar isto — o cliente recusa pacote fora de ordem (ver
NetSnapshotDelta.can_apply).

NÃO grava o seq aqui de propósito: só a ARMAÇÃO marca um congelamento
como visto. Gravar um seq que a gente nunca chegou a armar (porque o
retrato chegou antes do prazo existir, ou porque os retratos daquele
congelamento se perderam) faria o congelamento inteiro ser ignorado
depois, pelo teste de "mesmo seq" logo acima.

## `_client_world_frozen()`

CLIENTE: verdadeiro quando o congelamento dramático sincronizado (cancel/
reveal/event, ver freeze_kind) já passou da rampa de câmera lenta e está
TOTALMENTE parado — espelha exatamente o teste que
ritual_system._update_freeze() faz pra travar o Engine.time_scale do HOST
em 0.0 (`elapsed >= game.CANCEL_SLOWMO_SECONDS`, contado desde
freeze_started_ms). Não precisa de campo novo no retrato: freeze_started_ms/
freeze_until_ms já chegam ancorados no relógio de parede LOCAL por
_apply_freeze_window, com a MESMA duração total do congelamento do host —
então a mesma fórmula, calculada aqui, dá a mesma resposta. Ver
client_process, que usa isto pra gatear a ENCENAÇÃO (animation_clock,
interpolação de tropa) sem nunca tocar em Engine.time_scale.

INVESTIDA DO INTERROMPER: no host ela para o mundo SECO, sem a rampa de
câmera lenta (ver ritual_system._update_freeze) — o gesto é responder ao
clique no mesmo frame. Espelhar isso aqui é o que mantém os dois lados
vendo a mesma coisa; sem este caso o cliente continuaria simulando os
primeiros 0,3s de uma pausa que do outro lado já estava imóvel.

## `_apply_cancel_marks()`

CLIENTE: cacos do ritual cancelado, com o relógio convertido. Cada caco
carrega o `started_ms` do HOST; o retrato traz junto o "host_ms" (o relógio
do host no instante em que ele montou a foto), então a diferença entre os
dois relógios sai de uma subtração — sem precisar de sincronização de
relógio nenhuma, e sem nenhum campo que mude a cada tick dentro da lista.

Reancorar todo retrato é seguro aqui porque a conversão dá o MESMO instante
local toda vez (a defasagem entre os dois relógios é constante); e durante o
congelamento, quando não chega retrato nenhum, o cliente anima os cacos no
relógio dele — que é justamente o que a encenação precisa.

.clear()/.assign() e NUNCA `game.cancel_marks = <array>`: a propriedade é
Array[Dictionary] TIPADO e `game` é só Node2D pro compilador, então a
atribuição vira Variant e estoura "Invalid assignment" em tempo de
execução — a mesma armadilha já documentada aqui do lado pra
game.reveal_entries em ritual_system._thaw. Era por isso que os cacos
continuavam sem aparecer no cliente mesmo depois de eu passar a mandá-los.

## `_reconcile_troops()`

Tropa nova pro cliente: nasce já no x de verdade, sem suavizar
nada (ver _interpolate_troop_positions) — não tem "de onde"
suavizar ainda.

NÃO sobrescreve local.x direto aqui — guarda só o ALVO
de rede. _interpolate_troop_positions() (chamado todo
frame em client_process) que avança local.x até este
valor aos poucos, em vez do salto discreto de ~10x/s
que fazia a marcha parecer travada. Ver o comentário lá.

Mesmo tratamento do "x" acima, pro outro eixo da marcha
na lane larga (ver _interpolate_troop_positions).

"Esta tropa andou neste frame?" é a chave que decide
entre a animação de ANDAR e a de PARADO (ver
TroopVisuals._refresh_marching). Quem sabe a resposta é
o HOST, que roda a simulação a 60fps; o cliente, medindo
sozinho em cima de uma posição INTERPOLADA que só recebe
alvo novo 10x/s, respondia "não andou" na maioria dos
frames e a tropa piscava entre andar e parada — era
exatamente a marcha "em 5fps" relatada (e a razão de a
corrida do FLANCO parecer lisa no mesmo cliente: aquele
ramo da animação é escolhido ANTES do teste de "andou",
então nunca piscava). Guarda separado de "marching"
porque _sync_troop_visuals reescreve essa chave todo
frame com a medida local.

Religa o fio do vínculo de sangue na tropa LOCAL de verdade (ver
"blood_bond_ally" em _SKIP_KEYS). Só dá pra fazer depois do laço acima:
o aliado pode ter sido reconciliado só agora. TroopVisuals._sync_blood_bond
lê "blood_bond_ally" e desenha a linha entre os dois — com a tropa local,
o fio acompanha a posição interpolada, em vez de apontar pra uma cópia
congelada no instante do retrato.

troop_system._free_troop_visual em vez de só varrer "visual_nodes":
nem todo nó de uma tropa é filho do corpo dela. O FIO DO VÍNCULO DE
SANGUE do Vampiro (ver TroopVisuals._sync_blood_bond) é um Line2D
solto no `game`, guardado em troop["blood_bond_line"] — e o cliente
CRIA esse fio sozinho, porque ele roda _sync_troop_visuals igual ao
host. Liberando só "visual_nodes" (o que esta função fazia), o fio
ficava órfão na árvore quando o Vampiro morria: uma linha vermelha
parada no chão, pra sempre, uma por Vampiro morto. O host nunca teve
isso porque ele remove tropa por _set_troops, que já chama
_free_troop_visual — a limpeza existia, só não era usada aqui.

## `client_send_click()`

CLIENTE: manda um clique pro host. `action` = game.selected_action.

Variante da torre (ver game.pending_tower_variant). Na CONSTRUÇÃO ela
vem do loadout do cliente (MatchConfig.player_variant, ver
MatchUI._on_tower_slot_pressed); no UPGRADE, da variante que a torre
já tem (ver tower_context_menu._queue_tower_menu_action). É por este
campo que o host aprende a build do cliente, lance a lance — não
existe nada de variante no payload de lobby. FALTAVA aqui:
_translate_intent (abaixo) já sabia montar o campo "variant" do
pedido, mas nunca recebia o valor porque este dicionário não o
mandava — o upgrade do cliente sempre chegava no host SEM variante,
então _resolve_beat (ver ritual_system.gd) nunca tinha nada pra
gravar e a torre ficava sempre na variante atual (bug relatado pelo
usuário 2026-09-02: "não aparece as opções pra fazer upgrade pros
arquétipos"). O consumo do lado do host já valida a chave contra
TOWER_VARIANTS antes de gravar (ver ritual_system._resolve_beat),
então mandar a string crua aqui é seguro mesmo se vier vazia.

INTERROMPER é instantâneo e nunca entra em fila: não deixa prévia
tracejada no chão. A investida com time stop (ver interrupt_dash.gd) já é
o retorno visual do clique, e o retrato traz `interrupt_dash` logo em
seguida. Selar `queued_order` aqui deixava a rota tracejada da prévia
pendurada no mapa até a batida seguinte — só então _apply_net a limpa
(ver o teste com `_client_queued_beat`).

A ORDEM JÁ É A ENTREGA DESTA VIRADA: carimba o lado local pra a janela
morta não mandar um "PASSEI" redundante em cima dela (o host já carimba o
vermelho ao receber a ordem — ver _on_order_received). Só dentro da
janela: INTERROMPER e ULTIMATE são cliques de COMBATE e não decidem nada
de fase nenhuma.

## `_seal_client_preview()`

CLIENTE: prévia local da ordem que acabou de ser mandada — a placa
tracejada "PRONTA: PRÓXIMO TURNO" em cima do alvo e a rota tracejada até
ele (ver MatchRenderer._draw_premeditated_order_marker /
_draw_queued_move_preview). Sem isto o cliente clicava e o único retorno
era uma linha de texto no rodapé: nenhuma marca no mapa dizendo "sua ordem
pegou, vai acontecer aqui" (relatado pelo usuário — o time azul sempre
teve, o vermelho nunca).

Reusa `game.queued_order`/`game.order_sealed`, os MESMOS campos do time
azul, em vez de inventar um par paralelo pro vermelho. Dá pra fazer isso
porque no cliente esses dois campos são MORTOS: `_plan_at` desvia pro
caminho de rede antes de escrever neles (ver order_planning.gd), e nenhum
dos dois viaja no retrato (não estão em build_snapshot) — ninguém mais
disputa esses campos aqui. O desenho vira do lado certo sozinho porque as
funções de desenho passaram a ler `game._local_build_team()` em vez de
"blue" fixo.

A ordem desenhada é a TRADUZIDA (_translate_intent, a mesma conta que o
host vai fazer), não o clique cru: então a prévia mostra a âncora de torre
já resolvida, e some sozinha quando a ordem não é válida (sem ouro, sem
espaço, torre imune) — nesse caso o host também vai descartar, e não
mostrar nada é a resposta honesta.

IMPORTANTE, e é a diferença real entre os dois lados: o azul PODE deixar
uma ordem pré-marcada esperando ouro por N turnos ("AGENDADA: 3 Turnos",
ver _consume_blue_queued_order). O vermelho não — `host_enemy_order()`
consome a intenção do cliente na batida seguinte e ponto; sem ouro, ela é
simplesmente descartada. Por isso a prévia do cliente só existe quando a
ordem JÁ é pagável, e a placa dele sempre lê "PRONTA: PRÓXIMO TURNO".
Fazer o vermelho ter fila de espera de verdade seria mudança de REGRA de
jogo (dar ao cliente um poder que ele não tem hoje), não de interface.

## `client_send_pass()`

CLIENTE: "DECIDI, PODE PASSAR" sem ordem nenhuma — o ESPAÇO e a janela
morta que avança sozinha (ver TurnPhase.commit_now/_auto_advance_scheduled).

Vai pelo mesmo canal CONFIÁVEL das ordens de propósito: perder este aviso
custaria ao outro lado o teto inteiro de decision_seconds. O host trata em
_on_order_received (ramo "pass") e nunca vira ordem — quem passa a vez não
está mandando o herói fazer nada.

## `client_send_bid()`

CLIENTE: passo de lance de leilão (±5/±10). O host aplica em red_contest_bid
na hora (ver _on_order_received) e o valor volta no próximo retrato.
