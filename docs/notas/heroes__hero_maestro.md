# Notas de `scripts/heroes/hero_maestro.gd`

<a id="cabecalho"></a>
## `cabecalho`

O MAESTRO é o **primeiro item de loja que muda regra** (2026-09-21). O
princípio que o usuário fixou vale pro próximo item também:

> *"se for pra ter vantagem assim tem q ter desvantagem"*

Ideias recusadas antes de chegar nesta, com o motivo:

- **O golpe antigo de volta** (`legacy_strikes_enabled`) — *"ele limpava as
  duas lanes e prolongava muito o jogo"*; nerfar o dano *"acaba deixando ele
  ruim demais"*. O que ele gosta ali é **a arte**, não a regra.
- **Escolta / coroa antecipada / congelar a faixa** — o ultimate normal com um
  degrau a mais: *"deixando na vantagem quem já joga há mais tempo contra um
  novato"*.
- **Subir na torre** — inviável: *"tenho torres que nem são torres, são
  personagens"*. Ele fica **na lane**, com animação nova, e o inimigo ataca
  ele do jeito simples.
- **Reger uma torre DELE, parado na coluna de entrada** — foi implementado e
  reprovado no primeiro playtest, por um motivo que vale guardar: **herói
  parado lê como bug**. *"o herói nasce e fica parado"* / *"pq ele não tá indo
  pra torre inimiga?"*. A correção: **nasce onde sempre nasceu e CAMINHA até a
  torre inimiga** — não nasce lá.

### ATUALIZAÇÃO 2026-09-30 — 3 torres, parado no meio da zona

*"muito fraco, deveria pegar pelo menos 3 torres da lane, aleatórias; ele
para no grid do meio do adversário (5 grids, o terceiro) e solta os raios e as
torres ficam dominadas"*. Agora: ele caminha até a **coluna do meio da zona
inimiga** (`stop_column`, `ZONE_COLS / 2`), sorteia até `tower_count` (3)
torres inimigas daquela metade (`_pick_towers`) e solta **um raio por torre**;
todas viram dele enquanto ele viver. Menos de 3 lá = toma as que houver; caiu
uma no caminho = segue com as outras; nenhuma = marcha pro núcleo. As células
viajam na tropa em `hero_maestro_cells` (ints x*100+y). O resto do texto abaixo
fala "a torre" no singular — leia "as torres". Sem teste rodado.

### Atualização 2026-10-02 — casa → centro → lane → torres

O Maestro entra imediatamente, sem a encenação que sobrescrevia a célula
da casa pela coluna junto ao núcleo. `deploy` preserva a posição visual atual,
incluindo os offsets do corpo e da casa. Dois trechos retos passam pelo centro
do campo e depois pela faixa escolhida, sem pausa na mudança de direção.
`entry_seconds` controla essa entrada (1,1 s); `travel_speed_mult` controla
a marcha até as torres (1,8x a tropa). As poses acompanham cada trecho.

Validação: `tests/maestro_route_runtime_probe.tscn`, Godot 4.7.2, turno 5,
azul/vermelho × norte/sul. Origem exata, passagem pelo centro, faixa escolhida
e domínio confirmados; chegada em aproximadamente 3,08 s neste cenário.

### Atualização 2026-10-03 — card e tela parada de volta

A entrada imediata de 10-02 tinha pulado o CARTÃO do ultimate e o
congelamento. Voltaram em `HeroUltimateSystem._maestro_show`: música do golpe,
card e tela parada pelo `card_seconds` do herói; a cena baixa em
`stage_process` quando a tela solta. A rota casa → centro → lane continua.
Sem teste rodado; no cliente online o card do Maestro ainda não aparece.

### Como é

1. Sai da casa atual, passa pelo centro e entra na faixa escolhida.
2. Marcha até a coluna do meio da zona de construção inimiga.
3. Os alvos são até três torres inimigas daquela faixa, sorteadas.
4. **Não briga no caminho** — atravessa (ver [`#travessia`](#travessia)).
5. Chegando, encosta na torre e planta os pés: arco de luz entre os dois, e
   **ela vira dele** — atira contra quem a construiu.
6. Morreu, ou a virada fechou: a torre volta pro dono na mesma hora.

### A troca

| ganha | paga |
| --- | --- |
| **toma** a torre inimiga da faixa: ela atira pro lado dele enquanto ele estiver vivo lá | **não chega no núcleo** — abre mão da pontuação, que é o ganho do ultimate normal |
| vida extra pra travessia (`hp_mult`) | fica **parado em território inimigo**, e quem chega engaja 1x1 pela regra de sempre |

E o freio contra pay-to-win: **sem torre inimiga naquela metade, não há
MAESTRO** — o ultimate cai no normal. Contra um novato que ainda não
construiu, o item simplesmente não faz nada.

### O que ainda falta

- **A animação.** `HeroLaneBody.sync` procura `maestro_side` e cai sozinho em
  `idle_side`; enquanto isso a pose é `attack` (ver [`#pose`](#pose)).
- **Online/IA** — ver [`#escolha`](#escolha).

<a id="chegada"></a>
## `check_arrival`

Medida **por quadro**, e só pro herói (uma tropa, dois floats). Não pode ir
pra varredura de 0,5 s: nesse meio segundo ele anda perto de uma célula e
plantaria os pés do outro lado da torre. A folga (`stop_slack_cells`, 0,45) é
o que faz ele parar NA FRENTE dela e não em cima.

No CLIENTE a função sai na porta: quem decide que chegou é o host, e o cliente
acende o arco pelo carimbo que veio no retrato (ver [`#sweep`](#sweep)).

<a id="escolha"></a>
## `selected`

Hoje só o lado **azul** lê a compra (`Progression.selected_cosmetic`), porque
a escolha do adversário não entra no retrato e a IA não tem carteira. Isso
significa que, no online, um cliente que comprou o MAESTRO **não** rege — o
host é quem simula, e ele só conhece a escolha do próprio jogador.

Quando for a hora de ligar no online, o caminho é o de sempre (item 1 do
checklist do CLAUDE.md): a escolha vira um campo de `MatchConfig` mandado no
aperto de mão da sala, ao lado de `ai_hero`/`ai_ultimate_index`, e
`selected()` passa a ler dele em vez de `MatchConfig.player_*`.

Pra testar antes disso existe a chave de obra **MAESTRO** nas Opções
(`MatchDebug.maestro_always`): liga pros dois lados, que é o único jeito de
ver o contra-jogo — o inimigo pagando uma tropa da marcha pra ir nele.

<a id="begin"></a>
## `begin`

`HeroLaneUnit.deploy` monta a tropa inteira e só então chama `begin`, que
carimba `hero_maestro`, engrossa a vida e guarda a célula alvo em DOIS INTS
dentro da tropa (`hero_maestro_col/row`). São ints de propósito: atravessam o
`_sanitize` do retrato, e é assim que o cliente sabe qual torre acender sem
simular nada (item 1 do checklist online do CLAUDE.md).

Ele **não** congela aqui. Congelar é coisa de `_hold`, quando chega.

<a id="pick"></a>
## `_pick_tower`

A torre **inimiga** da mesma metade do campo em que ele desceu, a mais perto
dele — a primeira que ele encontraria marchando. "Perto" é medido na direção
da marcha do dono (`COLS - 1 - x` no azul), porque a coluna crua mentiria pro
lado que ataca da direita pra esquerda.

`_tower_side` devolve 0 pra qualquer célula entre `FIELD_LANE` e
`FIELD_LANE + FIELD_SPAN`: isso é campo, não zona de construção, e não
pertence a faixa nenhuma.

<a id="sweep"></a>
## `sweep`

0,5 s, nunca por quadro. No HOST:

- renova o selo da torre calada — ele é descontado por VIRADA
  (`tower_arcane_events._tick_disabled_towers`) e expiraria sozinho;
- fecha tudo quando o herói sai de campo;
- **solta** o herói se a torre que ele segurava caiu, foi vendida ou mudou de
  dono: `_release` devolve a velocidade guardada e ele volta a ser a entrada
  normal, marchando pro núcleo.

No CLIENTE ela só acende o visual (arco + pulso) a partir dos carimbos da
tropa, e não toca em `game.disabled_towers` — o selo chega pronto no retrato.

<a id="travessia"></a>
## `walks_through`

*"o herói ainda está atacando inimigos durante o caminho até a torre, não
pode"* (2026-09-21). Enquanto não chegou, ele usa o mesmo contrato da TORRE
MARCHANDO (`TowerMarch.is_walker`), nos três pontos em que aquele já era
respeitado: `TroopCombat` (não bate), `TroopPairing._eligible` (não ocupa vaga
de briga, nem a dele nem a do inimigo) e `TroopMovement` (não desvia nem para
na fila). Ele tem compromisso do outro lado do campo.

Chegando, o carimbo `hero_maestro_hold` desliga isto e ele vira alvo parado
como qualquer outro: quem chega nele engaja 1x1 pela regra de sempre.

<a id="tomada"></a>
## `_take` / `_give_back`

Toda a artilharia do jogo sai de `game.towers[cell]`: quem a torre mira, de
que cor ela é, que reforço ela cospe. Então "ela atira pra ele" **é** trocar o
dono — um dicionário, não um caso especial novo espalhado pelo `TowerCombat`.
`_give_back` devolve, e só se a torre ainda estiver nas mãos dele (caiu ou
mudou de mão no meio, não há o que desfazer).

A primeira versão só CALAVA a torre (`game.disabled_towers`, o selo do Surto
Arcano) e o usuário cortou na hora: *"tá só desligando a torre, não tá fazendo
ela atacar"*. O modo antigo continua atrás do `steal_tower` desligado, porque
é o nerf mais óbvio se a tomada se mostrar forte demais.

**Efeito colateral conhecido**: a torre tomada também REFORÇA ele se uma
virada começar durante a tomada (o spawn lê o dono). Fica assim de propósito
até o playtest dizer se incomoda.

<a id="arco"></a>
## o arco

`ConexaoEvento` entra **como a cena é**, sem nenhum ajuste nosso (2026-09-21:
uma versão engrossava `amount` e `scale_amount_*` da cópia, e o usuário pediu
de volta o padrão). Ela só acende quando ele **chega e para** na torre — o
arco atravessando meio campo enquanto ele marchava era justamente o que
parecia defeito.

<a id="encosto"></a>
## `_step_to_edge`

Parar na coluna da torre não basta: ele continuava no meio da faixa, duas ou
três células abaixo dela — *"ele tá mto longe"*. A faixa vai de 0 (encostada
na borda de cima do campo) a 1 (na de baixo), então a beirada virada pra zona
da torre é o mais perto que dá **sem sair da lane**, ~1 grid.

É andado, não teleportado: `hold_step_seconds` (0,35 s) de passo, movendo
`wide_offset` **e** `home_band` juntos — sem o segundo, a coleira da faixa
(`TroopBandLock`) puxa ele de volta pro meio no quadro seguinte.

<a id="cara"></a>
## `hold_facing`

As quatro folhas de herói têm `attack_up`/`attack_down`/`idle_up`/`idle_down`
além das `_side` (ver `scenes/herois/<Herói>/spritesnovos/*_frames.tres`).
Segurando a torre ele encara **ela**: `up` pra torre do norte, `down` pra do
sul. Ficar de lado batendo no vazio foi a queixa do usuário no primeiro
playtest, e não era falta de arte — era a pose sendo escolhida com `facing`
travado em `side` depois da entrada.

<a id="pose"></a>
## `pose_mode`

Mesma queixa, outra metade: *"o herói nasce e fica parado no lugar"*. Sem a
folha `maestro_side` ele caía em `idle_side`, e herói parado em idle no meio
da lane lê como **bug**, não como escolha. Enquanto a animação nova não
existe, a pose é `attack` (o herói canalizando), trocável no Inspector — e no
dia em que a folha entrar, é um clique, não uma linha de código.

O terceiro sinal é a própria torre: ela **pulsa na cor do herói** enquanto
está sendo regida (`tower_pulse_*`). Junto com o arco, responde sem texto
nenhum as duas perguntas do jogador: *o que ele está fazendo* e *em qual
torre*.

<a id="tuning"></a>
## `tuning()`

`res://tuning/hero_maestro_tuning.tres` (`HeroMaestroTuning`), carregado na
primeira leitura em vez de `preload`. O motivo é prático: o .tres foi escrito
à mão, e enquanto o editor não registra a classe nova o preload devolve um
recurso **sem propriedades** — todo campo vira `null` e o parser cospe oito
erros de uma vez ("Invalid operands float and null"). Com a carga tardia o
arquivo continua editável no Inspector e, se ele sumir ou não abrir, valem os
padrões do próprio script.

O número que decide se o item é forte demais NÃO é `silence_beats` (o selo é
renovado enquanto ele estiver vivo lá): é **quanto tempo ele sobrevive na
torre**, e isso se ajusta em `hp_mult`. Primeiro corte, se for demais: baixar
`hp_mult`.

<a id="selo"></a>
## a plaquinha DOMINADA (2026-09-30)

*"o adversário pode nunca ter visto esse ultimate — como mostrar que as torres
foram dominadas?"* Cada torre tomada ganha uma plaquinha "DOMINADA" (EN
"SEIZED") na cor do herói, `HeroMaestroSeal`, filha do jogo e não da torre (o
pulso mexe no modulate da torre e apagaria o texto). Nasce com um pop de 0,25 s
e fica parada — nada por quadro. Alterna a altura por coluna
(`seal_stagger_px`) porque torres coladas na mesma fileira se cobririam.
Nasce/morre junto do raio (`_sync_visuals`, `end`, poda da varredura), então o
cliente a acende pelo mesmo carimbo. **Altura e tamanho chutados, sem ver na
tela**: ajustar `seal_lift_px`/`seal_font_size` no Inspector.
Ideias guardadas pra depois: flash + cartaz "MAESTRO DOMINOU 3 TORRES!" na
hora da tomada; selo que quebra quando ele morre.

**2026-10-01 — UMA plaquinha só.** *"dois ou três modais desse no mesmo lugar
não fica bom"*: agora é uma por time, na primeira torre tomada
(`_spawn_seal` recusa se o time já tem uma). As outras se denunciam pela barra
de vida, que troca pra cor dele quando `_take` muda o dono. Se a torre da
plaquinha cair, a poda chama `_sync_visuals` e ela reaparece em outra.
`seal_stagger_px` saiu (não há mais plaquinhas pra desencontrar).
