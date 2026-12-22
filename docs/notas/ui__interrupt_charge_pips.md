# Notas de `scripts/ui/interrupt_charge_pips.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
interrupt_charge_pips.gd — O SELO DA CARGA DE INTERROMPER, desenhado do mesmo
jeito nos DOIS lugares em que ele aparece: no botão INTERROMPER do dock e na
plaquinha acima da cabeça dos dois heróis.

─────────────────── POR QUE ISTO EXISTE (2026-09-06) ───────────────────
Um dia depois das cargas entrarem, o usuário jogou e apontou o buraco:
"se eu sou um player novo e vejo esses 2 símbolos na barra, como é que eu vou
adivinhar que isso é carga de interromper? as cores são até diferentes do
botão da dock. Na dock marca 2, e na barra é ícone. E como fazemos pra
demonstrar visualmente que precisa de 3 turnos pra carregar?"

Ele está certo nos três pontos, e os três são o MESMO erro: eu tinha inventado
uma representação nova (losango roxo) em vez de reusar a que o jogo já ensina.
O jogador aprende "INTERROMPER" pelo botão do dock — pelo ÍCONE (a cruz de
espadas de ui/icones/botoes_ui/acao_interromper.png) e pela COR (o vermelho de
negação de ActionButtonTuning.interrupt_color, que já pinta o anel e o nome do
botão). Qualquer outro símbolo pra esse mesmo recurso é uma segunda língua
pra dizer a mesma coisa.

─────────────────── AS TRÊS DECISÕES ───────────────────
1. UM SELO SÓ, NOS DOIS LUGARES. O dock parou de escrever "2" e passou a
   desenhar os mesmos selos que a placa desenha. Nada de número num lado e
   figura no outro: é a MESMA imagem em cima do herói e dentro do botão, e é
   essa repetição que gruda a associação sem tutorial.

2. A COR VEM DO BOTÃO, não daqui. `mark_color()` lê
   ActionButtonTuning.interrupt_color — a mesma fonte que pinta o anel do
   botão. Uma cópia local divergiria no primeiro ajuste do Inspector, e aí o
   jogador estaria de novo olhando duas cores pro mesmo recurso.

3. O SELO É O PRÓPRIO PNG DO BOTÃO (TowerStats.ACTION_ICONS["interrupt"], as
   duas espadas cruzadas), e não um desenho parecido. Cheguei a traçar um X à
   mão — mais nítido em tamanho pequeno — e o usuário cortou: "mas acho que
   ainda devemos usar o mesmo ícone". Ele está certo sobre o que importa
   aqui: "parecido" é justamente o que obriga o jogador a fazer a ligação
   sozinho, e a ligação é a coisa inteira que esta tela precisa entregar.

   O que muda entre os dois lugares é só o que o canvas permite. No DOCK o
   ícone sai colorido, idêntico ao do botão logo acima dele. Na PLACA do
   herói o material joga fora o RGB e fica só com o alfa (ver
   hero_nameplate.gdshader: `COLOR = vec4(tint.rgb, texture.a)`), então o
   mesmo arquivo sai como SILHUETA tingida de vermelho — mesma forma, mesma
   cor do botão, sem RGB. Não é uma escolha de estilo: é o único jeito de
   aquele canvas desenhar textura, e por isso o selo pequeno pede um tamanho
   generoso (ver status_pip_charge_size) pra a silhueta não virar borrão.

─────────────────── COMO ELE MOSTRA "3 TURNOS" ───────────────────
A pergunta mais difícil dele, e a resposta é: com TRÊS COISAS, não com uma
barra contínua. Debaixo do primeiro selo apagado (o próximo a voltar) fica um
medidor de `recharge_beats` BLOQUINHOS separados, e um deles acende por
virada. Três bloquinhos são literalmente o número três na tela: o jogador não
precisa contar turnos nem ler texto — ele vê três casas, vê uma acender, e a
conta se faz sozinha. Uma barra lisa enchendo diria "está carregando" mas
nunca diria "em três".

O medidor mora embaixo do selo QUE ESTÁ VOLTANDO, e não embaixo do grupo
inteiro, de propósito: assim ele responde "este aqui volta em tanto", e não
"alguma coisa está acontecendo".
```

<a id="draw-row"></a>
## `draw_row`

```
Desenha a fileira inteira. `left`/`top` é o canto superior esquerdo do
primeiro selo; o medidor de recarga desce abaixo dessa linha.

`charges`/`slots`: cargas na mão e o teto delas.
`beats_done`/`beats_total`: quantas viradas da recarga já passaram e quantas
  a recarga inteira leva — é isto que o medidor de bloquinhos mostra.
`tint`: MODULATE do selo cheio. No dock vai branco (o ícone sai nas cores
  dele, idêntico ao do botão); na placa do herói vai o vermelho do
  INTERROMPER, porque lá o shader troca o RGB da textura pelo modulate.
`dim_alpha`: opacidade do selo vazio, como fração de `tint`.
`meter_color`: cor dos bloquinhos de recarga. Sempre a cor do recurso, nos
  dois lugares — é ela que diz "isto aqui é do INTERROMPER" no dock, onde o
  selo em si vai branco.
`meter_spans_row`: o medidor ocupa a fileira TODA (do canto do primeiro selo
  até a borda do último) em vez de só a largura do selo que está carregando.
  É o desenho do dock desde 2026-09-07 — ver ActionButtonTuning.
  charge_meter_spans_row pro porquê. A placa do herói continua em false.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Com o medidor espalhado pela fileira (meter_spans_row) ele não pertence
mais a um selo específico, então sai do laço: um desenho só, embaixo de
tudo, e independente de haver ou não um selo vazio pra ancorá-lo — que é
o que deixa a régua sempre na tela.
```

<a id="bloco-4"></a>
## `bloco-4`

```
O medidor só existe embaixo do PRIMEIRO selo vazio, e só quando há
recarga andando. Estoque cheio não mostra medidor nenhum — não há o
que esperar, e uma barra parada na tela é ruído que o jogador aprende
a ignorar (e aí ela não serve quando importa).
Modo antigo (a placa do herói): o medidor mora embaixo do primeiro
selo VAZIO, e some com o estoque cheio. Lá a fileira é minúscula e a
leitura é de relance — uma régua permanente viraria sujeira em cima
do sprite.
```

<a id="draw-row-shadow"></a>
## `draw_row_shadow`

```
SOMBRA da fileira: os selos todos CHEIOS, na cor da sombra. É o contorno
escuro que segura a forma contra o sprite do herói e contra qualquer chão —
um contorno que sumisse junto com a carga gasta deixaria ilegível justamente
o selo vazio, que é o que o adversário mais precisa enxergar. (No dock não
faz falta: lá o selo cai em cima da moldura escura do botão, não em cima de
um sprite, e o chamador simplesmente não pede a sombra.)
```

<a id="draw-mark"></a>
## `draw_mark`

```
O selo: o ícone do botão INTERROMPER desenhado no tamanho do pip (ver a
decisão 3 no cabeçalho). `color` chega como modulate — no dock ele tinge o
ícone colorido, na placa do herói ele É a cor, porque lá o shader só aproveita
o alfa da textura.
```

<a id="draw-meter"></a>
## `draw_meter`

```
O medidor de recarga: `total` bloquinhos, `done` acesos, da esquerda pra
direita. Ver "COMO ELE MOSTRA 3 TURNOS" no cabeçalho — a separação entre os
bloquinhos É a informação, então a folga entre eles nunca pode virar zero por
arredondamento (daí o piso de 1px).
Público desde 2026-09-07: o botão do dock desenha SÓ o medidor, sem selo
nenhum (o ícone do próprio botão já é o do INTERROMPER — ver
InterruptChargeDockPips), então ele precisa chamar isto direto em vez de
passar por draw_row.
```

<a id="gap"></a>
## `gap`

```
A folga entre bloquinhos é proporcional à largura, com piso de 1px (a
separação É a informação) e TETO de 3px: sem o teto, a barra espalhada
pela fileira inteira gastaria quase 3px de folga por bloco e devolveria
em espaço vazio o tamanho que ela acabou de ganhar.
```
