# board_ring — o anel no tabuleiro (2026-09-24)

## cabecalho

Pedido dele depois de jogar Kingdom Rush no celular: "esse sistema de clicar
no grid e abrir o menu de construção fiquei com inveja... tirar a dock
esquerda e direita, dá pra fazer tudo via toque". E, na mesma conversa: "não
remova esse sistema que temos... dá pra deixar guardado caso eu queira
voltar?".

Então o anel é uma CAMADA POR CIMA do que já existia:

- toca no **chão vazio do seu lado** → anel com as 4 torres (base, elite,
  alcance, especial) nas diagonais, preço embaixo; a que não cabe ali sai
  apagada. Escolheu → a mira de construção (TouchPlaceAim) nasce NAQUELA
  célula e a barra do meio sela VERDADE ou MENTIRA, igual antes;
- toca na **sua torre** → EVOLUIR em cima, ENVIAR apontando pro inimigo
  (espelhado no vermelho), VENDER pequeno embaixo (ele já errou VENDER por
  ENVIAR no menu antigo — por isso separado e menor). Escolheu → TargetVerbAim
  arma o verbo com essa torre marcada (`arm_on`) e a barra sela;
- toca na **Forja** (ou na neutra que o rival tomou) → CAPTURAR;
- toca no **seu herói** → ULTIMATE e EMOTE. ULTIMATE só acende no combate,
  como sempre; apagado por blefe de pé mostra a caixa "ou blefa, ou ultimate"
  ao lado da opção (`InterruptLockNotice.show_at`). EMOTE abre o leque ao
  lado do herói (`EmoteSystem._open_flyout(anchor)`).
- **INTERROMPER continua botão** ("é gostoso de apertar") — desceu pro canto
  de baixo à direita, onde o polegar mora (ver dockless_hud).

Torre do rival continua abrindo a ficha (o resto do `_unhandled_input`).

**A chave:** `tuning/board_ring_tuning.tres` → `enabled`. Desligado, nenhum
arquivo do anel age e a dock volta inteira (nada foi apagado da cena).
`dock_in_tutorial` (ligado) mantém a dock no TUTORIAL e na partida de ensino,
porque a guia aponta pros botões dela.

### Fase

O anel abre em qualquer fase. Na janela a escolha age na hora; no COMBATE ela
cai no mesmo `TurnPhase.buffer` do clique guardado da dock e entra sozinha
quando a janela abre — com a célula/torre do anel guardada (`_wanted_cell` nas
duas miras). Um alfinete âmbar marca o chão enquanto a jogada espera
(`BoardRingView.set_mark`), já que não há mais botão âmbar na dock.

### Toque duplo

`emulate_touch_from_mouse` + `emulate_mouse_from_touch`: todo toque chega DUAS
vezes no `_unhandled_input` (o emulado primeiro). O anel guarda hora+posição
do último toque que ele atendeu e engole o eco (`DEDUPE_MS`/`DEDUPE_PX`). E as
opções nascem sem receber toque, só ligam no fim da entrada (~0,12 s) — senão
o eco do mesmo toque que abriu o anel caía numa opção que o empurrão da borda
tivesse posto debaixo do dedo.

### Mira no ar

Com fantasma ou verbo armado, o toque é da mira (reposicionar, trocar de
torre, largar) — o anel não abre. Largou tocando em outro lugar, o eco do mesmo
toque já abre o anel ali: um toque troca de ideia.

### PC

A mira de duas etapas (fantasma preso na célula + barra) passou a valer no PC
com o anel ligado (`TouchPlaceAim.armed`), porque a célula agora vem do toque
e não do mouse passeando.

Com um anel de construção aberto, a zona tocada fica vermelha e só a célula
exata tocada fica azul; as outras zonas mantêm a cor normal do jogador local.
Isso também vale no cliente online (grid normal vermelho). A área inteira do
leque, inclusive o centro vazio, recebe entrada: cliques/toques ali são
consumidos e não chegam ao tabuleiro. Fora do leque, o toque ainda pode escolher
outra coluna (o anel pula pra ela num toque só) — ver [pendurado](#pendurado).

## opcao

`board_ring_option.gd`: placa QUADRADA de canto suave (`option_corner` = o
`UIKit.BLOCK_CORNER` dos botões e cartões do jogo — regra do CLAUDE.md), aro
na cor do verbo (`ActionButtonAccent`) ou dourado nas torres. Ícone em escala
INTEIRA (regra dele: nunca redimensionar pixel art torto) — os `acao_*.png` de
64 saem 1x, os de 32 (arquétipos, EVOLUIR, ENVIAR, ultimate por herói) saem 2x.
Apagada = alfa baixo (`disabled_alpha`), a mesma leitura de "desligado" do jogo
inteiro; tocar numa apagada só toca "Erro".

**O preço** mora numa plaquinha escura própria, do tamanho do número, a
`price_gap` (8px) embaixo da placa. Na 1ª versão ele ficava colado na placa
redonda e o ícone "comia" o número (print dele, 2026-09-24). O raio subiu de
66 pra 84 junto: nas diagonais o preço da opção de cima caía em cima da placa
de baixo. Conta: placa 76 + respiro 8 + plaquinha 28 → as duas fileiras
precisam de ~116px entre centros = 1,41 × raio → raio ≥ 82.

Sem nome escrito nas opções (regra de ouro: texto curto). Quem diz o verbo é a
barra do meio logo depois ("EVOLUIR 20").

## vista

`board_ring_view.gd`. **Não é a corrente do Kingdom Rush** — a 1ª versão era
(aro escuro + metal + rebites + placas redondas) e ele cortou: "parece muito
cópia". Virou um CÍRCULO DE RITUAL (o jogo é construído em rituais): aro fino
na cor do time local, tracejado dourado por dentro, um losango dourado no meio
de cada vão entre opções e um fio do centro (a célula tocada) até cada opção.
Tudo em `BoardRingTuning` > Círculo. Desenhado UMA vez por abertura; opções
filhas dele pra escalar juntas na entrada (tween em relógio de parede,
`set_ignore_time_scale`). O anel escorrega pra dentro da tela até a caixa
inteira (opções + preços + círculo) caber (`_clamped_center`). Cantos em volta
da célula/torre servida. A marca da escolha guardada redesenha a 20 Hz
(UiRefresh), nunca por quadro.

## opcoes

`board_ring_options.gd`: só dados. Mesmas regras que a dock usava:
`is_valid_target` do OrderPlanning pra EVOLUIR/ENVIAR/VENDER/CAPTURAR,
`_resolve_tower_anchor` + `_is_tower_footprint_free` pra cada torre caber na
célula tocada, `coach_slot_locked`/`sell_coached_out` pras travas da guia.

## pendente

- Núcleo e herói continuam onde estavam (o núcleo no vão onde a dock ficava,
  agora sem moldura em volta). Onde eles moram sem dock é decisão visual dele.
- A aula (TUTORIAL) ainda é na dock: a guia aponta pros botões dela.
- Nada testado ao vivo.

## heroi-emote

2026-09-24: com o ULTIMATE virando botão fixo (canto de baixo à ESQUERDA,
espelho do INTERROMPER — "do outro lado, pra não clicar sem querer"), o anel
do herói ficaria com uma opção só. Tocar no herói abre DIRETO o leque de
emotes (`EmoteSystem._open_flyout`, ao lado dele). O leque abre na descida do
dedo, então o eco do mesmo toque é engolido por 250ms (`EmoteSystem.opened_ms`,
checado em `OrderPlanning._close_open_menus_if_pointer_outside`).

HINO: `_anthem_available` travava com qualquer `freeze_until_ms`, e o prazo da
janela de decisão usa esse campo (kind "reveal") — o HINO ficava apagado a
janela inteira. Agora "reveal" não conta (local e host online).

## convite

2026-09-25: `build()` também cria o CONVITE DA JANELA (`invite`, ver
`ui__board_ring__invite__invite_wave.md`): a onda que sai do herói quando a janela
abre, o brilho do que o ouro paga e o chão sem cor. `invite` fica `null` com o anel
desligado — quem lê (grid azul, selos) cai no jeito de antes.

2026-09-28: o grid da zona voltou a usar a cascata de turno do `RelightWave`,
independente do relógio do convite. A onda do convite continua desenhando o anel
e os realces dos alvos.

## espaco

2026-09-25, pedido dele: "quando apertar ESPAÇO no PC não passar a vez, mas abrir o
caldeirão, que é o novo passar". `toggle_base()`: ESPAÇO/ENTER fazem o mesmo que o
botão PASSAR (abrem o anel do PREPARAR) e, com ele já aberto, fecham. Sem base/anel
devolve false e a tecla passa a vez como antes. Segurar a tecla não repete.

<a id="acende-mana"></a>
## Acende com a mana (2026-09-27, playtest)

Sintoma: anel da torre aberto com 1 de mana, ESCUDO/ATACAR apagados; a mana
chegava a 2 e eles seguiam apagados (o `enabled` era decidido só na abertura).
Agora `tick()` reavalia, a cada 5 quadros (`MANA_CHECK_FRAMES`) e só com o anel
aberto, as opções de MANA (`Options.shield` no anel da torre sua, `Options.assault`
no da rival) e a vista (`set_enabled`) acende/apaga o botão e o `ring_enabled`
que o toque lê. Só essas duas ids; o resto (ouro etc.) segue como era.
Backup: `../backups/anel-acende-mana-2026-09-27/`. Não conferido rodando.

<a id="um-toque"></a>
## Um toque só: ATACAR e ESCUDO (2026-09-28)

Pedido: "muito clique pra atacar e muito clique pra defender". O anel do
ATACAR saiu do toque:

- **Torre do rival**: com mana, o toque já manda atacar (`_seal_assault`) E abre
  a ficha de sempre (nível, alcance). Sem mana, ou já atacando aquela mesma
  torre (`TowerAssault.engaged`), só abre a ficha — nada de cobrar de novo.
- **Torre sua**: se o herói rival está vindo/batendo nela (`engaged` do rival:
  aviso, caminho ou pancada) e dá pra erguer ESCUDO, o toque já ergue. Sem
  ameaça, sem mana ou já com escudo: abre o anel normal (EVOLUIR/ENVIAR/VENDER),
  que ainda tem o ESCUDO como opção.
- `Options.assault` ficou sem uso pelo toque (o `_kind == "assault"` do
  `_refresh_mana_options` não abre mais). Não apaguei: volta se desfizer.

Não rodado. Online: `engaged` lê `blue_active`/`red_active` do retrato.

<a id="escudo-agendado"></a>
## ESCUDO agendado (2026-09-28)

Pedido: rival batendo na torre, toquei pra defender SEM mana e abria o anel com
o ESCUDO apagado. Agora o toque não abre anel: o escudo fica AGENDADO
**DESLIGADO no mesmo dia** (chave `shield_queue`), trocado pelo tremor do painel: ver `ui__side_resources_hud.md#custos`.
(`scripts/ui/board_ring/shield_queue.gd`) e sobe sozinho quando
`tower_health.can_shield` virar true — a mesma pergunta do anel, na mesma
cadência (5 quadros).

- Aviso (refeito no mesmo dia; o selo com ícone+bolinhas "não ficou intuitivo"):
  plaquinha "ESCUDO EM:" em cima da torre e, embaixo, a MESMA barra de mana do
  painel do herói (`SideResourcesHud.draw_mana_row`), contando. Bateu o custo
  (2), o escudo sai. Posição: `queue_offset` no `tower_assault_tuning.tres`.
- Desiste sozinho se o ataque acabar (rival não está mais `engaged`), a torre
  cair/sumir ou já ter escudo. Um agendado por vez (tocar outra torre troca).
- Online: agenda no aparelho de quem tocou (mana vem do retrato); na hora,
  `_raise_shield` manda o pedido de sempre pro host.

## enviar-fora

2026-09-28: ENVIAR TORRE saiu do anel da torre sua. Chave `send_in_ring`
(default false) no `board_ring_tuning.gd`; `Options.without` tira a opção e o
ângulo dela juntos, então EVOLUIR (cima), VENDER (baixo) e ESCUDO (atrás) não
mudam de lugar. O verbo `send`, o botão da dock, `tower_march.gd` e o online
seguem inteiros — ligar a chave devolve.

<a id="pendurado"></a>
## pendurado (2026-09-28)

Pedido dele, testando no Mac: "ainda não tô conseguindo ter certeza se eu
cliquei certo... imagina alguém no celular". Causa: o anel abria EM CIMA do
toque, e em cena2 as zonas encostam na borda de cima e de baixo da tela — o
anel era empurrado pra dentro e as placas tampavam a casa tocada (tocar na
fileira de cima abria o anel centrado na de baixo). Mais o dedo por cima.

Agora (`BoardRingTuning` > Construção, `build_ring_hangs`):

- o anel da CONSTRUÇÃO pendura no vão ao lado da zona, pro meio da tela
  (zona de cima → desce; de baixo → sobe), a `hang_gap` px da zona. Em cena2
  (lanes largas, vão de 4 fileiras = 256px) o anel inteiro (230px com preço)
  cabe sem encostar na outra zona;
- a célula exata tocada fica azul; a zona dela fica vermelha (as duas fileiras
  que formam a zona), com cantos dourados que nascem `lock_on_from`× maiores e
  TRAVAM nela em `lock_on_seconds`, e um fio dourado até o aro;
- o retângulo que engole toque é o do leque (não mais um quadrado): a zona fica
  livre, então tocar outra coluna já pula o anel pra ela;
- tocar de novo na mesma coluna (qualquer das 2 casas) não faz nada.

Torre, Forja e base continuam abrindo em volta do alvo. `build_ring_hangs`
desligado = em volta da coluna tocada, como antes.

<a id="capturar-sem-a-barra"></a>
## CAPTURAR sem a barra (2026-09-28)

Pedido: "ao clicar na torre neutra pra capturar aparece uma janela depois pra
construir — não tem mais esse fluxo, remove essa última janela". A janela era
a barra do meio (VerbBar): tocar CAPTURAR no anel só ARMAVA o verbo
(`TargetVerbAim.arm_on`) e esperava um segundo toque em VERDADE/MENTIRA pra
selar — só o EVOLUIR já tinha ganho o atalho de selar na hora
(`_commit_upgrade_direct`, ver `um-toque` acima, mesma ideia pro ATACAR). Como
o botão VERDADE herda o desenho do antigo CONSTRUIR (ver `ui__verb_bar.md`) e
MENTIR não existe mais (`project_so_combate`), a barra só repetia o toque que
já tinha escolhido CAPTURAR — parecia "uma janela de construir" sobrando.

Fix: `_commit_upgrade_direct` virou `_commit_verb_direct` (o corpo já era
genérico, só o nome mentia) e o gate em `_on_chosen` passou a valer pra
`value == "upgrade" or value == "capture"`. ENVIAR e VENDER continuam pela
barra — não foi pedido.

## mao-de-cartas

2026-09-28: com a MÃO DE CARTAS de pé (`card_hand != null`) o UM TOQUE dorme —
torre do rival só abre a ficha, torre sua sob ataque abre o anel normal. Quem
ataca/defende são as cartas ATAQUE/DEFESA. O toque no tabuleiro passa antes pela
carta escolhida (`card_hand.board_tap`). Ver `ui__card_hand__card_hand.md`.

<a id="acende-ouro"></a>
## Apaga e acende com o OURO (2026-10-01)

CONSTRUIR e EVOLUIR passaram a apagar quando o ouro do painel não paga (com
`economy_tuning.schedule_without_gold` desligado), com o preço em vermelho e
`short` = quanto falta. O mesmo `tick()` de 5 em 5 quadros agora reavalia os
anéis "build" e "tower" (`_refresh_paid_options`, era `_refresh_mana_options`)
e repinta o preço (`set_enabled(states, prices)`). O anel de construção abre
mesmo com tudo apagado por ouro (`any_enabled` conta o `short`). Toque na
apagada por ouro: `SideResourcesHUD.refuse_gold`. Ver
docs/notas/ui__gold_flow_fx.md#sem-ouro.

<a id="cofre-e-cinza"></a>
## Cofre no meio + trancada cinza (2026-10-01)

Trancada virou CINZA OPACA (`disabled_grey`), não mais alfa baixo. O anel com
preço em ouro (CONSTRUIR, e EVOLUIR no anel da torre) ganhou o COFRE no centro:
o ouro girando e a moeda que voa até o preço quando ele destrava com o anel
aberto (`set_enabled(states, prices, shorts)` -> `ring_gold_core.ignite`). Ver
docs/notas/ui__board_ring__ring_gold_core.md.
