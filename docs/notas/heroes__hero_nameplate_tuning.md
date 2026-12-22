# Notas de `scripts/heroes/hero_nameplate_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_nameplate_tuning.gd — todos os números da PLACA DE NOME do herói (ver
scripts/heroes/hero_nameplate_layer.gd) num Resource editável pelo
Inspector, regra do projeto: valor de tuning vira .tres, não const
espalhado pelo script (mesmo padrão de TroopVisualTuning/ComebackLaneTuning).
Instância padrão em res://tuning/hero_nameplate_tuning.tres.

Pedido do usuário 2026-09-03: "as músicas de ultimate e hino falam o nome do
herói — quero o nome dele em cima da cabeça, bem feito, e um efeito quando
a música tocar". Daí a divisão dos campos abaixo em REPOUSO (a placa
discreta que fica lá a partida inteira, sem poluir o tabuleiro) e IGNIÇÃO
(o que acontece quando o hino/ultimate daquele herói está no ar).
```

<a id="head-inset-ratio"></a>
## `head_inset_ratio`

```
FOLGA VAZIA NO TOPO DO SPRITE, em fração da altura de desenho dele
(2026-09-03, print do usuário: "ficou muito pra cima"). A arte dos heróis
não preenche o quadro — sobra transparência acima da cabeça, e o Infernal
é desenhado num box maior que os outros (88 contra 64, ver
MatchRenderer.HERO_DRAW_SIZE) justamente porque tem MAIS respiro. Então a
placa não pode partir de "metade da altura do sprite": ela desce esta
fração, que por ser proporcional acerta os dois tamanhos de uma vez. Suba
o valor pra colar mais na cabeça, abaixe pra afastar.
```

<a id="ignite-beats"></a>
## `ignite_beats`

```
──────────────────── QUANTO DURA A IGNIÇÃO ────────────────────
Em VIRADAS, não em segundos (2026-09-03, pedido do usuário: "quando o nome
para de fazer efeito depois que o ult acaba? acho que no próximo turno né").
O relógio da MÚSICA não serve de limite: o grito do ultimate continua
tocando depois da encenação acabar (ver MusicManager.end_ultimate_stinger)
e o hino TOMA a trilha até alguém roubar de volta (_anthem_locked) — dos
dois jeitos a placa ficaria acesa tempo demais. Com 1, ela acende na virada
em que a música entra e apaga no começo da virada seguinte.
```

<a id="status-pip-enabled"></a>
## `status_pip_enabled`

```
────────────────── OURO E VIDA NA PLACA (2026-09-04) ──────────────────
Pedido do usuário: "vamos tirar a vida e o gold da dock e botar no próprio
herói inimigo — a gente bate o olho no herói e já sabe quanto de vida e
gold ele tem, não fica caçando informação em dock". A linha fica logo
abaixo do floreio da placa: moedinha + ouro, coração + vida do núcleo.
Ver scripts/heroes/hero_status_pip.gd.
```

<a id="strip-enabled"></a>
## `strip_enabled`

```
─────────── A FAIXA EMBAIXO DOS PÉS DO HERÓI (2026-09-08) ───────────
O layout que está no ar: ouro à esquerda, barra de cargas à direita, numa
peça horizontal só, no vão entre os pés do herói e a barra de progresso.
Quem desenha é scripts/heroes/hero_status_strip.gd — o cabeçalho de lá conta
as quatro tentativas e por que esta ganhou. Desligue pra cair no layout que
status_pip_at_core escolher.
```

<a id="strip-foot-ratio"></a>
## `strip_foot_ratio`

```
Onde ficam os PÉS dentro da caixa de desenho do herói, em fração da altura
dela, contada a partir do CENTRO. Medido no jogo rodando: caixa de 48px e
herói visível até 16.3px abaixo do centro — 0.34, e não os 0.5 da caixa. A
arte não é centrada na vertical (sobra ar embaixo), então este número existe
pelo mesmo motivo do head_inset_ratio lá em cima.
```

<a id="strip-parked-shift"></a>
## `strip_parked_shift`

```
Quanto a faixa anda pra FORA DA DOCK quando o herói está estacionado na base.

ZERO desde 2026-09-21. Valia 10px desde 2026-09-08 por um motivo que morreu
com a barra lateral: a faixa tinha ~56px de mundo, metade dela (28) passava
por baixo da dock — que é UI desenhada POR CIMA do campo — e a dock comia o
primeiro dígito do ouro. Empurrar pra fora era o remendo.

Com a régua embaixo do número a faixa tem ~30px: 15 pra cada lado, menos que
os 20 que o remendo antigo deixava sobrar. Não há mais nada pra empurrar — e
o empurrão virou o defeito, com print do usuário: "quando o herói está na
base fica torta, e só acerta quando está construindo". Uma faixa que muda de
lugar conforme o herói está parado ou trabalhando não lê como parte dele.

O knob fica: se um dia o número passar de 3 dígitos ou a dock crescer, é aqui
que se conserta — mas o conserto certo é voltar a caber, não voltar a torcer.
```

<a id="strip-rule-height"></a>
## `strip_rule_height`

```
A RÉGUA DE CARGAS: o sublinhado do número de ouro, um segmento por carga (ver
InterruptChargeTuning.max_charges e hero_charge_rule.gd).

O que havia aqui antes: `strip_slot_width/height/gap/radius`, blocos de 16x7
numa fileira AO LADO do número, mais `strip_gold_gap` de respiro entre os
dois. Apagados em 2026-09-21 — a fileira dobrava a largura da faixa e ela
atropelava as barras de vida das torres na hora de construir.

Os quatro knobs novos são o mesmo desenho deitado embaixo do número:
  • strip_rule_height — o corpo, 4px. Continua valendo o motivo antigo pro
    bloco ser gordo em vez de fino: no celular se lê ÁREA de cor, não
    contagem. 4px é o mínimo que ainda é área a essa distância;
  • strip_rule_lift — a folga entre a base dos dígitos e a régua;
  • strip_rule_gap — o corte entre um segmento e o seguinte. A separação É a
    informação: quem conta as cargas conta os cortes, então nunca vai a zero;
  • strip_rule_min_width — o piso, pra ouro de 1 dígito não espremer os
    segmentos (ver HeroChargeRule#width).
```

<a id="strip-ready-blink-hz"></a>
## `strip_ready_blink_hz`

```
O PISCA DA CARGA PRONTA. Cor não há: os três estados usam o MESMO vermelho
do botão de INTERROMPER (InterruptChargePips.mark_color), pra barra e botão
serem a mesma coisa aos olhos do jogador. Quem diz "esta carga está na mão" é
o bloco PISCANDO — o verde da primeira versão foi reprovado no mesmo dia
("esse verde não ficou legal, volte para o vermelho que já estamos usando").
`hz` é a velocidade do pulso (1.1 = pouco mais de uma piscada por segundo) e
`min` é quanto o alfa cai no vale — nunca 0, senão o bloco SOME e "pronta"
viraria "vazia" em metade dos quadros.
```

<a id="status-pip-at-core"></a>
## `status_pip_at_core`

```
ONDE a plaquinha mora: no VÃO DA DOCK, colada no núcleo (true), ou acima da
cabeça do herói, como nasceu (false).

Virou true em 2026-09-08 a pedido do usuário, com print: "não dá pra ter
essa barra, ela tapa tudo!! tropas e torres, projéteis". A faixa acima do
herói é LANE — a caixa ficava parada no corredor por onde o combate passa.
A informação não mudou (ouro e carga do adversário continuam sendo o
mindgame); mudou o endereço, pro único pedaço de tela do time que não é
tabuleiro. Ver scripts/rendering/core_status_pip.gd.

Falso devolve a plaquinha pra cabeça do herói e apaga a do núcleo: é UMA
chave pros dois lados (CoreStatusPip.enabled e
HeroPlateMetrics.shows_status_pip perguntam a ela), pra nunca existir nos
dois lugares nem em nenhum.
```

<a id="status-pip-enemy-only"></a>
## `status_pip_enemy_only`

```
DESLIGADO desde 2026-09-06: os DOIS heróis mostram a plaquinha. Era `true`
enquanto o ouro/vida do jogador viviam no dock esquerdo — hoje não vivem
mais (pedido do usuário: "tirar o ouro da dock e botar no meu herói, igual
fica o do P2, pra ficar simétrico e uniforme; tá estranho olhar pro ouro do
P2 e depois pro meu herói e não ter nada"). Ligue de volta só se o ouro do
jogador voltar pra alguma dock — senão ele fica sem lugar nenhum pra ler o
próprio ouro.
```

<a id="status-pip-debt-color"></a>
## `status_pip_debt_color`

```
COR DA DÍVIDA (2026-09-07). Com o ouro podendo ficar negativo (a aposta
espelhada, ver scripts/match/feint_stake.gd), o único aviso de que o jogador
está DEVENDO era o sinal de menos na frente do número — pedido do usuário:
"acha que devemos deixar o contador na cor vermelha quando está devendo? Do
que ter que prestar atenção só no sinal de menos".

Por que ESTE vermelho e não outro: a placa já tem dois vermelhos disputando
o mesmo canto de tela, e este precisa não ser confundido com nenhum dos
dois. O do time é #ff6579 (rosado, claro) e o das CARGAS DE INTERROMPER é o
#ff5959 do botão (ActionButtonTuning.interrupt_color) — os dois são vermelhos
CLAROS e dessaturados pro lado do rosa. A dívida é o oposto na mesma família:
carmim fundo e saturado, cor de tinta vermelha de livro-caixa. Lado a lado
com os selos de carga na mesma plaquinha, a diferença é de TOM, não de matiz
— que é o que o usuário pediu ("um vermelho da paleta, tom, mas tem que ficar
diferente do vermelho das cargas de interromper").
```

<a id="bloco-13"></a>
## `bloco-13`

```
────────────── CARGAS DE INTERROMPER NA PLACA (2026-09-06) ──────────────
Pedido do usuário, no mesmo dia em que interromper deixou de custar ouro
(ver scripts/match/interrupt_charges.gd): "podemos colocar as cargas na
própria barra de ouro e vida dele que fica acima da cabeça do herói... na
verdade até TIRAR a vida, pois a vida é no core, ali que temos marcado".

Ele está certo nas duas pontas. A vida do núcleo já é desenhada no núcleo, e
repeti-la na cabeça do herói gastava metade da plaquinha com o número menos
acionável da tela. Já a carga é a informação MAIS acionável que existe agora:
"ele está a zero, agora eu upo" é a leitura que o jogo inteiro estava sem.
Ler a carga do adversário É o mindgame.
```

<a id="status-pip-charges-enabled"></a>
## `status_pip_charges_enabled`

```
Mostra as CARGAS DE INTERROMPER. Uma losango por carga do teto
(InterruptChargeTuning.max_charges): cheio = na mão, vazio = gasto. O
próximo losango a voltar se PREENCHE de baixo pra cima conforme a recarga
anda, então dá pra ler "falta pouco" sem número nenhum.
```

<a id="status-pip-charge-size"></a>
## `status_pip_charge_size`

```
Lado do selo de carga (a cruz de espadas, ver
scripts/ui/interrupt_charge_pips.gd). MAIOR que o ícone de ouro, e de
propósito: depois de 2026-09-06 a carga é o dado mais acionável da placa —
é ela que responde "dá pra ele me cancelar agora?".
```

<a id="bloco-16"></a>
## `bloco-16`

```
A COR DA CARGA NÃO MORA AQUI (2026-09-06, 2ª passada). Ela vem de
ActionButtonTuning.interrupt_color — a MESMA que pinta o anel e o nome do
botão INTERROMPER no dock. O usuário pegou exatamente isto jogando: "as cores
são até diferentes do botão da dock". Duas fontes pro mesmo recurso é o
jogador aprendendo duas línguas pra uma coisa só; quem quiser trocar a cor
troca em tuning/action_button_tuning.tres e os dois lugares acompanham.
```

<a id="status-pip-lift"></a>
## `status_pip_lift`

```
SUBIDA da placa, em pixels (2026-09-04, print do usuário: "a
caixa de gold e vida está em cima da cabeça do sprite dele"). Ar puro
somado ACIMA da cabeça, então a placa inteira (nome, floreio e números)
sobe junta, sem mudar a distância entre as três coisas. Desde 2026-09-06 os
dois heróis desenham a linha, então os dois sobem igual — que é justamente
a simetria pedida. Ver hero_nameplate_layer._pip_reserved_height.
```

<a id="parked-pip-side-offset"></a>
## `parked_pip_side_offset`

```
─────────────── ESTACIONADO NO DOCK (2026-09-08) ───────────────
Quando o herói OCIOSO está parado no canto ao lado do dock (ver
HeroMotion.parked / HeroMovementTuning.park_*), a placa some com o nome e o
floreio e mostra SÓ a plaquinha de ouro/cargas, ao LADO do herói em vez de
acima — à direita do azul, à esquerda do vermelho. É o mesmo espírito do
_stage_hidden: o rótulo que atrapalha perde o TEXTO, não o espaço.
`parked_pip_side_offset`: distância lateral do centro do herói ao centro da
plaquinha, em px de mundo (o sinal vira sozinho por time).
```

<a id="status-pip-plaque-enabled"></a>
## `status_pip_plaque_enabled`

```
─────────────────── PLAQUINHA DA LINHA (2026-09-04) ───────────────────
Um retângulo escuro arredondado atrás do ouro/vida, com borda fina na cor
do time do herói. Sem ele os quatro elementos flutuam soltos em cima do
cenário; com ele a linha lê como "a ficha DAQUELE herói", que é o que o
usuário pediu ("tipo dentro"). Ver hero_status_pip.gd.
```

<a id="fold-enabled"></a>
## `fold_enabled`

```
─────────────── RECOLHIMENTO DO NOME (2026-09-04) ───────────────
Pedido do usuário: "quando o herói estiver fazendo uma ação — construir,
feint, upgrade, seja lá o que for — tirar o nome dele de lá, deixar apenas
a caixa com dinheiro e vida, e fazer o nome se recolhendo de forma bonita;
quando ele estiver se movendo pra base, o nome volta". Ver
scripts/heroes/hero_nameplate_fold.gd.

O gatilho é `hero_animation[team].mode == "attack"` — o mesmo campo que
troca o sprite do herói pra pose de cast, então placa e sprite entram e
saem do "agindo" no MESMO frame, e online funciona sem campo novo (o modo
já viaja no retrato e o cliente ainda recalcula sozinho).
```

<a id="fold-flourish-width"></a>
## `fold_flourish_width`

```
Largura que o floreio assume quando o nome está todo recolhido — ele não
some junto: encolhe até virar a TAMPA da plaquinha de ouro/vida, com os
losangos das pontas quase se encostando. É o que mantém a marca do time em
cima do herói enquanto o nome não está lá.
```

<a id="strip-rule-beat-width"></a>
## `strip_rule_beat_width`

```
OS ENTALHES DAS VIRADAS dentro do segmento que está recarregando (ver
HeroChargeRule#cuts pro desenho e pro porquê).

  • strip_rule_beat_width — o MÍNIMO de pixels de uma virada. É ele que
    manda na largura da régua quando o número é curto: o segmento é a soma
    das viradas, a régua é a soma dos segmentos. Com os 5 beats de
    InterruptChargeTuning.recharge_beats e 2 cargas, 2px por virada dão 30px
    de régua. Subir pra 3 leva a régua a 40 — mexa aqui, e não na fonte, se
    no celular 2px não der pra contar;
  • strip_rule_cut — a espessura do fio escuro entre uma virada e a
    seguinte;
  • strip_rule_cut_color — tinta do fio, quase preta. Não é a cor da
    plaquinha (preto a 50%): meio-tom em cima de vermelho vira marrom, e
    marrom não corta;
  • strip_rule_cut_overshoot — quanto o fio sobra pra fora do corpo da
    régua, em cima e embaixo. Ver #cuts: é isto que faz o fio ler como corte
    e não como sujeira de pixel.
```

<a id="strip-plaque-rise"></a>
## `strip_plaque_rise`

```
Quanto o TETO da caixa preta sobe além do pad, sem mover o conteúdo.

A Press Start 2P encosta o topo do glifo na linha do ascent, então o topo da
faixa é o topo dos dígitos e o `strip_pad.y` de 1,5 não dava respiro em cima.
Ver HeroStatusStrip#plaque-rise pro porquê de ser um knob separado e não um
pad maior: embaixo a régua encosta na borda de propósito.
```

<a id="strip-rule-empty-color"></a>
## `strip_rule_empty_color`

```
A RÉGUA É OPACA (ver HeroChargeRule#opaca — a faixa mora em cima do CHÃO, e
alfa baixo em cima de grama vira grama avermelhada, não carga apagada).

  • strip_rule_empty_color — o trilho: a cor sólida da carga que não está na
    mão. Vermelho bem escuro, da mesma família do INTERROMPER, pra o trilho e
    a carga cheia lerem como a mesma peça em dois estados;
  • strip_rule_dim_mix — a PROFUNDIDADE do pisca, agora que ele anda no
    brilho e não no alfa: é quanto a carga cheia caminha na direção do trilho
    no fundo do ciclo. 0 não pisca; 1 faz a carga cheia sumir dentro do
    trilho. Quem controla o QUANTO do ciclo ela desce continua sendo
    strip_ready_blink_min, e a velocidade, strip_ready_blink_hz.
```

<a id="strip-coin-icon"></a>
## `strip_coin_icon`

```
A MOEDINHA antes do número de ouro na plaquinha (2026-09-26, pedido do
usuário quando a régua de cargas cresceu e sobrou vão do lado do número).
strip_coin_size 12 = caixa da textura em mundo; a arte da moeda ocupa ~26 dos
32px dela, então a moeda visível fica ~10px, da altura dos dígitos do corpo
11. strip_coin_gap 1 = respiro até o primeiro dígito. null ou size 0 desliga.
Detalhe do desenho em heroes__hero_status_strip.md#moeda.
```
