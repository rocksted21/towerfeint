# Notas de `scripts/heroes/hero_status_strip.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_status_strip.gd — UMA faixa embaixo dos pés do herói: o NÚMERO DE OURO
e, SUBLINHANDO ele, a régua de cargas de INTERROMPER.

ATENÇÃO (2026-09-21): a barra de cargas saiu DO LADO do número e virou o
SUBLINHADO dele — a faixa caiu de ~56px de mundo pra ~22 porque atropelava as
barras de vida das torres e o andaime. O desenho dela mudou de arquivo
(hero_charge_rule.gd, ver a nota dele); o texto abaixo continua valendo
inteiro pro QUE ela diz — só o formato do recipiente mudou.

─────────────────────────── A HISTÓRIA (2026-09-08) ───────────────────────
1. Linha horizontal ACIMA da cabeça — tapava a lane ("ela tapa tudo!! tropas
   e torres, projéteis").
2. Caixa no vão da dock, colada no núcleo — testada e reprovada: "precisamos
   da marcação nos heróis, não tem jeito, e tem que ser fixo lá com eles"
   (o código dormiu em core_status_pip.gd).
3. Duas colunas verticais nos flancos — "a barra de pips ficou bem legal!!"
   mas ainda estorvava: "quando passa tropa atrás, essas barras tapam a
   vista". Duas colunas ladeando o herói dobram a largura que ele ocupa.
4. ESTA: a régua deitada, embaixo dos pés, no vão que já existe entre o
   herói e a barra de progresso ("tem um espaço ali que podemos usar"), com
   o ouro do lado esquerdo — "assim fazemos essas duas barras virarem 1 só".

O que sumiu no caminho: os DOIS SELOS de interromper ("eliminar esses dois
símbolos pra limpar mais a visão"). Não se perdeu informação — eles diziam
quantas cargas há, e agora é a própria barra que diz, pela COR.

─────────────────────── A BARRA DE CARGAS DUPLA ───────────────────────────
Ideia do usuário: "e daí a gente poderia fazer uma barra de cargas dupla?
pips na cor verde tem duas cargas, aí quando gasta 1 carga vai pra vermelho,
e a cada turno carrega... daí fica 1 pip verde. E quando tem zero cargas
continuamos o que temos, que é o vermelho mais apagado".

Então UM bloco por CARGA (dois hoje, ver InterruptChargeTuning.max_charges),
e cada bloco conta a própria história:
  • VERMELHO CHEIO PISCANDO — carga na mão, pode interromper AGORA;
  • VERMELHO enchendo da esquerda pra direita — é esta carga que está
    voltando, e o quanto encheu são as viradas que já passaram
    (beats_done/beats_total). É a mesma régua de antes, só que agora ela
    mora DENTRO do bloco que ela vai acender;
  • VERMELHO APAGADO — carga que nem começou a voltar.

Duas leituras num desenho só: quantas eu tenho (quantos piscam) e quando vem
a próxima (quanto do vermelho encheu). É o que o dock já ensina no botão do
INTERROMPER, com a mesma cor de marca.

O VERDE MORREU (2026-09-08, no mesmo dia): a primeira versão pintava a carga
na mão de verde e o usuário matou na hora — "esse verde não ficou legal,
volte para o vermelho que já estamos usando, porém quando tiver a carga
pronta ela fica vermelha e piscando indicando que está pronta". Ele tem razão
e o motivo é de vocabulário: neste jogo vermelho JÁ É a cor do INTERROMPER
(o botão, o anel, o selo). Uma cor nova pra dizer a mesma coisa é um símbolo
a mais pra aprender. Quem separa "tenho" de "estou esperando" agora é
MOVIMENTO, não matiz — e movimento chama o olho de mais longe que cor, que é
exatamente o que se quer de "pode interromper agora".
```

<a id="bloco-2"></a>
## `bloco-2`

```
FORA DE TRÁS DA DOCK (2026-09-08). Estacionado, o herói fica uma célula pra
fora do campo (ver HeroMovementTuning.park_cell_*) e a faixa, centrada
nele, escorregava por baixo da coluna da dock — que é UI, desenhada por
cima, então ela comia o primeiro dígito do ouro. Pedido do usuário: "quando
o herói estiver na base, joga o posicionamento da barra de gold pra direita
pra sair de trás da dock (no P2 pra esquerda, lógico)".
```

<a id="top"></a>
## `top`

```
ABAIXO DOS PÉS DE VERDADE — não da CAIXA. A caixa de desenho é maior que a
arte (medido no jogo rodando, 2026-09-08: caixa de 48px, herói visível de
114.7 a 148.3 num centro em 132, ou seja 16.3 abaixo do centro e não 24), e
ancorar em `draw_size.y * 0.5` deixava 13px de nada entre a bota e a faixa
— espaço vazio que empurrava a faixa pra cima da barra de progresso da
construção. É a queixa do usuário: "a barra de pips está brigando com a
barra de progressão, coloca ela ENTRE o pé do herói e a barra".
strip_foot_ratio é essa proporção, irmã do head_inset_ratio da placa.
```

<a id="bloco-4"></a>
## `bloco-4`

```
ESPELHADA NO HERÓI DE BAIXO (2026-09-08). No evento os dois heróis param em
faces opostas da relíquia (ver MapEventSystem.stand_cell), e o de BAIXO
ficava com a faixa em cima da relíquia, da conexão e do nome do outro:
"nos eventos não consigo ver o quanto de gold o herói que está ao sul tem".
Pra ele, a faixa vira pra CIMA da cabeça — o único lado livre de quem está
na borda de baixo da cena. Ver above_head.
```

<a id="bloco-5"></a>
## `bloco-5`

```
ONDE MORA O OURO, pra a CENA DE PAGAMENTO DO LEILÃO saber de onde/pra onde
voam as moedas (ver scripts/match/auction_payout_scene.gd). Centro do
número; carimbado todo frame porque a faixa se move (herói andando,
estacionado, espelhada no evento).
```

<a id="bloco-6"></a>
## `bloco-6`

```
Durante o rio o número muda a cada moeda: o caça-níquel giraria em
cima de si mesmo o tempo todo. Assenta o rolo no valor da moeda (sem
giro e sem tilintar — a cena já tem o som de cada pouso) pra ele não
disparar um giro fantasma quando o deslocamento voltar a zero.
```

<a id="beat"></a>
## `beat`

```
O PISCA usa RELÓGIO DE PAREDE (Time.get_ticks_msec), e não o delta do
_process: na fase de decisão o jogo congela em time_scale 0 e um pulso
tocado por delta ficaria parado — justo quando o jogador está decidindo se
tem carga pra blefar. Mesma armadilha anotada no bloco congelado.
```

<a id="above-head"></a>
## `above_head`

```
A faixa deste herói vira pra CIMA da cabeça? Só enquanto ele está PLANTADO NA
FACE SUL DA RELÍQUIA — abaixo dele ali não sobra tela, é a borda da cena.

Pública porque a camada da placa pergunta antes de escrever o NOME: os dois
querem a mesma faixa acima da cabeça e o usuário já escolheu quem fica
("pode remover o nome do herói daí"). Nome é enfeite, ouro é decisão.

─── A COLUNA TEM QUE BATER (bug 2026-09-08, print do usuário) ───
A 1ª versão perguntava só "o herói está numa fileira ao sul da relíquia?", e
isso é verdade PRA CASA DELE: HERO_HOME_BLUE é (1,7) e a relíquia nasce na
fileira 6 (ver MapEventSystem.event_cell). Resultado: terminado o leilão, o
azul voltava pra base com a faixa espelhada pra cima da cabeça — e lá em cima
ela sumia atrás do botão de PASSAR e da dock. Foi a queixa "saí do leilão e
minha barra de gold sumiu", que não tinha nada a ver com a lane adicional.

Agora a pergunta é de POSIÇÃO, não de metade do mapa: mesma COLUNA da
relíquia (a do meio, que ninguém constrói) e ao sul dela. Só a face sul do
evento responde sim; a casa do herói, a zona de construção e o caminho de
volta respondem não.
```


<a id="regua"></a>
## `regua`

```
A LARGURA É A DO NÚMERO (2026-09-21). A caixa da faixa não soma mais número +
respiro + barra: ela é a largura do número (com o piso da régua, ver
HeroChargeRule.width) e mais nada. O número fica CENTRADO nela, porque com
ouro de 1 dígito quem manda na largura é a régua, não ele.

Por que isso importa fora daqui: `content_w` é o que decide o `left`, e o
`left` é o que a cena de pagamento do leilão persegue (hero_gold_anchor). Uma
largura que cresce com a barra fazia o número andar de lugar sempre que o
teto de cargas mudasse.
```

<a id="baseline"></a>
## `baseline`

```
A LINHA DE BASE dos dígitos dentro da caixa da faixa. A régua pendura DAQUI, e
não de `top + strip_gold_size`, porque a Press Start 2P desenha bem menor que
o corpo pedido (ver nameplate_text.gd): descer a régua pelo corpo deixaria um
vão morto entre o número e o sublinhado justamente na peça que a gente acabou
de encolher pra ganhar espaço.
```

<a id="content-height"></a>
## `content-height`

```
Altura da caixa: dos dígitos até o pé da régua. Existe como função porque DOIS
lugares precisam da MESMA conta — o desenho e `flips_above_for`, que decide se
a faixa espelha pra cima da cabeça do herói. Quando as duas contas divergiram
uma vez (2026-09-10, a faixa cortada na borda de baixo), o bug só aparecia com
o herói comemorando no sul.
```

<a id="plaque-rise"></a>
## `plaque-rise`

```
SÓ O TETO DA CAIXA SOBE — o conteúdo não anda.

Print do usuário (2026-09-21, o Infernal com ouro 30): "pode aumentar (subir)
a caixa preta 1 pixel pra cima, o número de gold não parece que tá dentro".
Ele está certo: a Press Start 2P encosta o topo do glifo praticamente na
linha do ascent, então o `top` da faixa É o topo dos dígitos, e o pad de
1,5px não dava respiro nenhum em cima. O número ficava lambendo a borda e
lia como se estivesse pousado na caixa em vez de dentro dela.

O conserto é no TETO e não no pad: subir o pad inteiro engordaria a faixa
embaixo também, e embaixo já está certo — a régua encosta no pad de baixo de
propósito, ela É o pé da peça. Daí `strip_plaque_rise`, que só empurra a
borda de cima e cresce a altura na mesma medida. O conteúdo (número, régua,
hero_gold_anchor) fica exatamente onde estava.
```

<a id="moeda"></a>
## `moeda`

```
A MOEDINHA ANTES DO NÚMERO (2026-09-26). Pedido do usuário depois que a régua
de cargas cresceu (strip_rule_beat_width 2 → 4, 09-25): "agora que aumentamos
o tamanho da carga, podemos colocar o ícone da moedinha antes do dinheiro,
simbolizando melhor". A régua ficou com ~50px (2 cargas × 5 viradas) e o
número de 2-3 dígitos com ~22-33px — sobrava vão dos dois lados do número, e
a moeda ocupa esse vão sem alargar a caixa.

Moeda + número são UM GRUPO: `group_w` = moeda + respiro + número, e é ele
que fica centrado na caixa e que a régua sublinha (ChargeRule.width recebe o
grupo, não só o número). Só com ouro de 4 dígitos o grupo passa da régua e a
caixa cresce — igual já acontecia antes com o número sozinho.

A moeda é a MESMA ui/icones/moeda.png do custo das torres, centrada na altura
do MEIO DOS DÍGITOS (top + baseline/2 — a Press Start 2P vai do ascent à
baseline) e leva a mesma sombra deslocada do número. Não arredonda posição:
o número também não arredonda, e arredondar só a moeda faria os dois
tremerem 1px um contra o outro com o herói andando.

hero_gold_anchor (a cena de pagamento do leilão) continua apontando pro
NÚMERO, não pra moeda. Desligar: strip_coin_icon = null ou strip_coin_size 0.
```
