# Notas de `scripts/ui/tutorial.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tutorial.gd — a partida guiada do botão TUTORIAL (ver Title.tscn e
MatchConfig.Mode.TUTORIAL).

NÃO é uma cena nova: é a MESMA partida de sempre (cena2.tscn) com três
travas por cima, e nada mais. Foi de propósito — um tutorial que roda num
simulador separado envelhece sozinho toda vez que o jogo muda, e este
aprende de graça qualquer regra nova.

  1. IA com ROTEIRO — ritual_system._choose_enemy_order devolve o que
     enemy_order() manda, em vez de pensar. O vermelho só faz o que o passo
     atual precisa mostrar.
  2. PASSO TRAVA A UI — só o botão daquele passo fica aceso (apply_gate,
     chamada na cauda de arcane_feint_match._update_ui). O jogador não
     consegue se perder porque não há onde errar.
  3. DUAS CAIXAS, NÃO UMA — 2026-08-26 (pedido do usuário: "não quero caixa
     de texto mudando o texto, cada etapa é uma caixa de texto"): a caixa
     de EXPLICAÇÃO (no topo da tela, ver `panel`) só troca de texto quando
     o passo traz uma explicação NOVA (`info`) e continua na tela por cima
     disso — se o jogador não teve tempo de ler, ela não sumiu debaixo do
     próximo passo. O pedido de AÇÃO (`action`) é uma segunda caixa, LOGO
     ABAIXO dela (ver `action_panel` — ordem de leitura, topo pra baixo),
     que pisca e só existe enquanto aquele passo pede uma ação — some
     quando o passo muda, a explicação não.
  4. SETA — passo de ação com `point_at` aponta pro botão certo (ver
     `arrow`), pra não depender só do texto.

O texto é curto de propósito. O jogo ensina jogando; as caixas só apontam.
```

<a id="lock-grace"></a>
## `LOCK_GRACE`

```
Quanto o passo espera o jogador agir POR CONTA antes de segurar o mundo
(ver _update_lock). Curto de propósito: a graça de um tutorial é a pessoa
fazer sozinha, então ele dá uma janela de verdade pra isso — só que uma
janela, não a partida inteira.
```

<a id="panel-line-height"></a>
## `PANEL_LINE_HEIGHT`

```
28/34 (eram 24/22) — pedido do usuário 2026-08-26: a caixa do primeiro
texto (o mais comprido do roteiro, ver _build_steps) nascia menor que o
próprio texto. A altura só conta "\n" (ver _resize_panel, de propósito —
o autowrap real só é conhecido depois de 1 frame de layout), então essa
folga extra por linha é a margem de segurança contra qualquer linha que
precise quebrar sozinha sem o roteiro ter previsto.
```

<a id="panel-top-margin"></a>
## `PANEL_TOP_MARGIN`

```
Distância fixa entre o topo da tela e o topo da caixa de AÇÃO (a caixa de
explicação pendura logo abaixo dela, ver _position_action_panel/_resize_panel).
2026-08-26 (pedido do usuário: "como vou ver os tiles de baixo com o texto
em cima" — as caixas moraram embaixo até aqui e tapavam a fileira de baixo
do tabuleiro, que é jogável). Ambas as caixas cresceram PRA BAIXO a partir
do topo, então elas nunca tocam a metade de baixo do tabuleiro.
```

<a id="feint-react-ratio"></a>
## `FEINT_REACT_RATIO`

```
Quanto o cast do BLEFE do jogador precisa estar andado antes da IA
resolver ir cancelar (ver enemy_order/_blue_feint_progress). "uns 40%",
pedido do usuário — mas a decisão da IA só é reavaliada 1x por virada
(mesmo cabo que toda ordem roteirizada usa, ver enemy_order), então na
prática ela reage no início da primeira virada em que a barra já passou
disso, não no instante exato.
```

<a id="feint-types"></a>
## `FEINT_TYPES`

```
Todo tipo de blefe do jogador (ver ritual_system._project_progress_ratio e
game._plan_at) — usado tanto pra IA observar o blefe (_blue_feint_progress)
quanto pra o passo do ATO 3 reconhecer que houve blefe (_step_is_done).
2026-08-26 (pedido do usuário): antes só "feint" (espaço vazio) contava, um
blefe na TORRE do vermelho (feint_capture/feint_upgrade/feint_profane)
nunca acendia a reação da IA nem fechava o passo.
```

<a id="saw-blue-interrupt"></a>
## `saw_blue_interrupt`

```
Mesma ideia do lado do jogador: o passo do INTERROMPER só pode se dar por
satisfeito se o ritual sumiu PORQUE ele cancelou. Sem isto, um ritual
vermelho que simplesmente terminou sozinho (jogador lento) faria a faixa
dizer "Cancelado!" mentindo na cara dele.
```

<a id="build-steps"></a>
## `_build_steps`

```
Três atos: ECONOMIA, INTERROMPER, BLEFE.

Chaves de cada passo:
  info        texto da caixa de EXPLICAÇÃO. Fica na tela até o próximo
              passo trazer um `info` novo — um passo sem `info` (só
              `action`) NÃO apaga o que já estava explicado.
  action      texto da caixa de AÇÃO (pisca, some quando o passo muda).
  point_at    "slot:<nome>" ou "action:<nome>" — bota a seta apontando pro
              botão daquele slot/ação (ver _resolve_point_at).
  secs        avança sozinho depois desse tempo.
  until       avança quando a condição bater (ver _step_is_done).
  slots       botões de TORRE liberados neste passo ([] = nenhum).
  actions     botões de AÇÃO liberados neste passo ([] = nenhum).
  ai          ordem roteirizada do vermelho ao entrar no passo.
  ai_repeat   recoloca a ordem sempre que o vermelho ficar sem ritual.
  watch_feint a IA fica parada observando o BLEFE do jogador e só decide
              cancelar quando ele estiver ~40% canalizado (ver
              enemy_order) — nenhuma ordem "ai" deste passo, de propósito.
2026-09-04: os números dentro dos textos (renda por turno, custo do
interromper, custo do blefe) são interpolados dos campos de verdade da
partida, não escritos à mão. Estavam mentindo — o roteiro dizia "+5 de ouro"
desde antes da economia em degrau, e o .tres padrão já dá 10 na fase 1 (ver
EconomySystem). Isto roda depois de economy.apply_to_beat em _ready, então
os valores da fase 1 já estão nos campos quando a lista é montada.
```

<a id="bloco-9"></a>
## `bloco-9`

```
2026-09-06: interromper deixou de custar OURO e passou a custar CARGA
(ver scripts/match/interrupt_charges.gd). O texto tinha que mudar
junto — é aqui que o jogador aprende qual é a moeda do cancelamento, e
ensinar a moeda errada estragaria as duas falas seguintes, que são o
núcleo do jogo.
```

<a id="bloco-10"></a>
## `bloco-10`

```
--- ATO 4: evoluir + a ordem agendada (uma coisa só) ---------
2026-09-05 (pedido do usuário): ensinar UPGRADE e AÇÃO AGENDADA
juntos, porque um é a consequência natural do outro. O passo de
ação força o ouro do jogador abaixo do preço do upgrade (ver
`skimp_gold` em _goto), então quando ele manda evoluir a ordem NÃO
é recusada — ela entra pra fila como "AGENDADA: N Turnos" e dispara
sozinha quando a renda por turno cobre o custo. Sem o `skimp_gold`
o upgrade sairia na hora (se o jogador tiver guardado ouro) e a
metade "agendada" da lição ficaria invisível.
```

<a id="grid-hint"></a>
## `_grid_hint`

```
O passo da GRADE (2026-09-04, pedido do usuário). O jogo tem duas pistas de
"onde dá pra agir" que o roteiro nunca apresentou, e sem elas o passo
seguinte manda clicar num tabuleiro que parece um desenho liso:

  1. No DESKTOP, a célula sob o mouse acende com as 4 vizinhas de leve
     (MatchRenderer._draw_grid_hover) — é a ÚNICA grade que aparece ali.
     No TOQUE esse realce não existe (não há hover): em troca a grade
     fraca inteira fica ligada a partida toda (o nó GridReferencia, ver
     arcane_feint_match._update_grid_reference).
  2. Com uma ação ARMADA, o tabuleiro escurece e só os alvos válidos ficam
     acesos (MatchRenderer._draw_targeting_overlay) — essa vale nos dois, e
     é apresentada no ato do INTERROMPER, quando há o que mirar.

Por isso o texto muda com o aparelho: prometer "passe o mouse" num celular
seria mandar procurar uma coisa que não vai acontecer.
```

<a id="bloco-12"></a>
## `bloco-12`

```
2026-09-08: no toque a grade deixou de ser só decoração — encostar o
dedo com uma torre armada MIRA (e arrastar move a mira) sem selar nada,
ver scripts/ui/touch_place_aim.gd. É a única pista do gesto novo, e o
passo seguinte do roteiro já manda construir.
```

<a id="bloco-13"></a>
## `bloco-13`

```
2026-08-26 (pedido do usuário: "ele só cancela quando o feint TERMINA,
faça cancelar com uns 40%"): a decisão da IA normal (enemy_order, ver
mais abaixo) só é reavaliada 1x por virada (ver
arcane_feint_match._start_beat) E o progresso que ela enxerga nesse
instante é o do FINAL da virada anterior — com PROJECT_TICKS=2 isso
significa que a primeira leitura ≥ 40% só chega já quase no fim do
cast (testado: a IA só reagia quando o blefe estava com a barra cheia).
Por isso este passo específico NÃO espera a próxima virada: ele mesmo
dispara o INTERROMPER no quadro em que a barra (ao vivo, com fração
real do tempo) cruza FEINT_REACT_RATIO, chamando o mesmo
ritual_system._begin_order que arcane_feint_match._start_beat chamaria.
```

<a id="note-interrupt-order"></a>
## `note_interrupt_order`

```
Empurrado por ritual_system._begin_order no INSTANTE em que um INTERROMPER
é disparado (ver o comentário longo lá). É o caminho confiável: a varredura
de tick() acima continua como rede de segurança, mas ela sozinha perde a
ordem porque a investida com time stop faz a ordem nascer e morrer no mesmo
quadro do clique — e durante o freeze o _process da partida nem chega a
chamar tick().
```

<a id="bloco-15"></a>
## `bloco-15`

```
ATO 4 (ver _build_steps): garante que o upgrade nasça AGENDADO. Só
ABAIXA o ouro, nunca dá — `mini` deixa quem já está pobre em paz e evita
o pop do contador subindo. O alvo (custo - renda - 1) faz a fila resolver
em ~2 turnos: curto o bastante pra não entediar, longo o bastante pra o
selo "AGENDADA: N Turnos" aparecer e contar na cara do jogador.
```

<a id="bloco-16"></a>
## `bloco-16`

```
Ordem importa: a caixa de AÇÃO pendura ABAIXO da de explicação (ver
_position_action_panel), então a explicação precisa estar reposicionada
primeiro — mesmo num passo que só muda o `action` e nem toca `info`,
porque a explicação pode não ter mudado de tamanho mas continua sendo a
referência de onde a de ação pendura.
```

<a id="bloco-17"></a>
## `bloco-17`

```
Basta a ordem de upgrade EXISTIR em qualquer estágio (preparada,
na fila esperando ouro, herói a caminho ou já canalizando) — ver
_blue_has_order_of_type. Com o ouro forçado pra baixo (skimp_gold)
ela cai em game.queued_order e fica de "AGENDADA" até a renda cobrir.
```

<a id="update-lock"></a>
## `_update_lock`

```
O TRANCO (pedido do usuário 2026-08-26): ele testou o passo do INTERROMPER,
NÃO interrompeu de propósito, e o vermelho simplesmente terminou a torre —
o tutorial seguiu ensinando o oposto do que a faixa dizia.

A resposta é segurar o mundo (Engine.time_scale = 0, mesmo truque do popup
de leilão em arcane_feint_match._show_contest_intro), NÃO travar o jogo
inteiro: o pedido foi explícito ("não o tutorial todo"). Três regras
mantêm isso pequeno:

  1. Só passo com "lock": true entra aqui. O passo da DECISÃO FINAL nunca
     trava: lá o certo é justamente o jogador escolher, inclusive escolher
     errado.
  2. Só depois de LOCK_GRACE segundos sem ele agir. Quem já entendeu não
     chega a ver o mundo parar.
  3. Só com o pré-requisito NA TELA (ver _lock_prerequisite_ready). Sem
     isso o passo do INTERROMPER congelaria o jogo ANTES de o vermelho
     começar a canalizar — e aí não haveria nada pra interromper: deadlock.

Solta no instante em que ele MANDA a ordem, não quando o passo termina.
Entre uma coisa e outra o herói ainda tem que atravessar o mapa a pé — com
o mundo parado ele nunca chegaria.
```

<a id="set-locked"></a>
## `_set_locked`

```
Com o mundo parado o delta chega zerado, então `elapsed` para de crescer e
a condição acima se sustenta sozinha — mas o time_scale é reescrito todo
quadro assim mesmo, senão o botão de velocidade da HUD (_toggle_game_speed,
que não está travado) destravaria o mundo sem querer.

EXCEÇÃO: enquanto houver um freeze de ritual em andamento (investida do
INTERROMPER, cancelamento etc. — ver ritual_system._begin_dramatic_freeze/
_update_freeze/_thaw), quem é dono exclusivo do time_scale é o próprio
ritual_system, do mesmo jeito que a carência de rede da Fusion. Sem essa
exceção, este _set_locked(false) reescrevia o time_scale de volta pra
game.speed_multiplier no mesmo quadro em que o freeze da investida
começava, desfazendo-o pra sempre e deixando o passo do INTERROMPER em
loop infinito.
```

<a id="player-acted"></a>
## `_player_acted`

```
O jogador já MANDOU o que o passo pediu? Não é o mesmo que "o passo
terminou": mandar INTERROMPER é instantâneo, mas o cancelamento só acontece
quando o herói chega do lado do alvo — e no BLEFE quem ainda falta agir é a
IA, não o jogador, então soltar o mundo assim que ELE manda o feint é
certo (senão o mundo ficaria travado esperando a IA, que é o oposto do
passo anterior).
```

<a id="blue-first-tower-cell"></a>
## `_blue_first_tower_cell`

```
A torre que o jogador ergueu no ATO 1 — no tutorial ele só constrói uma.
Alvo da seta e referência de custo/nível do ATO 4 (upgrade). Vector2i(-1,-1)
se ela ainda não existe (torre em construção não entra em game.towers até
_complete_project) — os chamadores tratam esse caso.
```

<a id="bloco-22"></a>
## `bloco-22`

```
2026-08-26 (pedido do usuário: no passo do FEINT a IA estava com um
roteiro de captura sobrando do passo anterior, "capturando uma torre"
no meio da lição errada). Agora esse passo não tem `ai` nenhum — a IA
fica parada observando até o blefe do jogador estar ~40% canalizado. A
reação em si NÃO mora aqui — mora em tick()/_trigger_ai_interrupt,
porque esta função só é chamada 1x por virada (ver comentário lá).
```

<a id="trigger-ai-interrupt"></a>
## `_trigger_ai_interrupt`

```
Injeta o INTERROMPER direto no estado do jogo, no MESMO frame em que a
barra cruza 40% — em vez de esperar a próxima virada decidir (ver tick()).
Espelha exatamente o que arcane_feint_match._start_beat faz quando o
enemy_order normal devolve um "interrupt": sem custo adiantado (só cobra
ao cancelar de verdade, ver ritual_system._try_resolve_interrupt) e
passando pelo mesmo _begin_order que resolve andar até lá/cancelar na
hora se o herói já estiver do lado.
```

<a id="resolve-ai"></a>
## `_resolve_ai`

```
2026-08-26 (pedido do usuário): os dois rituais do roteiro miravam a torre
NEUTRA do meio, que nasce fixa na fileira de cima do mapa (mesma célula em
toda partida, ver arcane_feint_match._move_starting_towers_to_zone) — daí a
caixa "CASTANDO TORRE"/"CAPTURANDO TORRE" e o resto do roteiro acontecerem
sempre lá em cima. Agora os dois miram uma construção de torre NOVA do
vermelho em vez da neutra — só troca a ação, não o ritmo da lição — e
_fallback_red_tower já planta essa torre na zona de BAIXO (ver forced_rows
logo abaixo), então o roteiro inteiro passa a acontecer na lane debaixo.
```

<a id="forced-rows"></a>
## `forced_rows`

```
Zona de baixo forçada (2026-08-26, pedido do usuário): sem forced_rows a
IA roteirizada monta essa torre-demo na zona de CIMA por padrão (ver
TowerSystem._wide_ai_tower_foot_rows, norte primeiro), que é exatamente a
fileira que a câmera larga corta no topo (ver comentário "CASTANDO
TORRE" em arcane_feint_match._ready) — a caixa de progresso da torre
nascia cortada pela borda da tela. A zona de baixo tem sobra embaixo,
então o rótulo cabe inteiro.
```

<a id="apply-gate"></a>
## `apply_gate`

```
Roda na CAUDA de arcane_feint_match._update_ui, nunca antes: aquele laço
reescreve .disabled/.modulate de todo botão a cada frame com a regra normal
(ouro/leilão), então uma trava aplicada antes dele seria apagada no mesmo
quadro.

Botão fora do passo não some, fica APAGADO (alpha baixo) — o jogador vê
desde o primeiro minuto que o jogo tem mais coisa do que ele está usando
agora, só não pode tocar ainda.
```

<a id="paint-panel"></a>
## `_paint_panel`

```
Faixas montadas em código (não em MatchHUD.tscn) por dois motivos: elas só
existem no modo tutorial, e assim a cena que o usuário edita à mão no
editor não ganha nós que só um modo usa.
Borda roxa = a caixa de explicação está só falando. Borda dourada pulsando
= o mundo parou e está esperando você (ver _update_lock).

O pulso conta Time.get_ticks_msec(), NUNCA delta: quando a trava entra,
Engine.time_scale vai a zero e o delta chega zerado — um pulso somado no
delta simplesmente não se mexeria, que é exatamente o momento em que ele
mais precisa se mexer. Mesma lógica pro pulso da caixa de ação e pro bote
da seta (ver _paint_action_panel/_update_arrow): eles têm que continuar se
mexendo mesmo com o mundo travado.
```

<a id="update-arrow-cell"></a>
## `_update_arrow_cell`

```
Seta apontando pra uma CÉLULA do tabuleiro (a torre do jogador, ATO 4).
_cell_to_pos devolve o CENTRO da célula em espaço-jogo; get_global_transform_
with_canvas leva esse ponto pra coordenada de tela, que é o que a CanvasLayer
da seta usa. Fica à ESQUERDA da torre apontando pra direita (pra dentro dela)
— mesmo lado/sentido dos botões do RightDock, pra "bicar" igual.
```

<a id="resize-panel"></a>
## `_resize_panel`

```
Altura da caixa vem só da contagem de "\n" no texto — nunca do autowrap
real: consultar quantas linhas o autowrap vai PRODUZIR exigiria o nó já
deitado na árvore (Label.get_line_count() só é confiável depois de um
layout pass), e isso trocaria "some no mesmo quadro que o texto muda" por
um frame de caixa errada. Como cada texto do roteiro já é escrito com
quebra manual pensada pra não estourar a largura, contar "\n" já cobre os
passos reais — o autowrap só existe como rede de segurança.

2026-08-26 (bug relatado pelo usuário: faixa sem texto/em outro lugar):
isto usava `.position`/`.size`, que são coordenadas ABSOLUTAS (já resolvidas
somando a âncora). Com anchor_top/bottom = 1.0 (âncora embaixo), um
`position.y` NEGATIVO — como o código antigo calculava — não fica "alguns
pixels acima do fundo", fica ACIMA DO TOPO DA TELA inteira (fora da
viewport por cima), invisível. Quem é relativo à âncora (e por isso aceita
valores negativos com esse significado) são os `offset_*`, não
`position`/`size`.
A caixa de EXPLICAÇÃO é sempre a de CIMA — mora fixa em PANEL_TOP_MARGIN.
2026-08-26 (pedido do usuário): a de AÇÃO tinha ficado em cima dela; ele
quer ler a explicação primeiro (ordem de leitura, topo pra baixo) e só
depois ver o pedido de ação piscando logo abaixo — daí quem pendura em
quem virou o oposto do que era (ver _position_action_panel).
```
