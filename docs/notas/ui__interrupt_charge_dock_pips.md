# Notas de `scripts/ui/interrupt_charge_dock_pips.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
interrupt_charge_dock_pips.gd — os SELOS DE CARGA dentro do botão
INTERROMPER do dock, no lugar onde vivia o chip de custo em ouro.

─────────────────── POR QUE (2026-09-06, jogando) ───────────────────
O usuário: "na dock marca 2 . . . e na barra de life é ícone... as cores são
até diferentes do botão da dock. Se eu sou um player novo e vejo esses 2
símbolos na barra, como é que eu vou adivinhar que isso é carga de
interromper?"

Ele está certo. Um número no dock e uma figura na cabeça do herói são dois
idiomas pro MESMO recurso, e nada na tela diz que são a mesma coisa. A
A correção é falar UMA língua: o botão mostra a mesma cor e o mesmo progresso
de recarga da placa do herói. No rodapé, as cargas prontas viram luzes
preenchidas e as vagas viram círculos contornados; nesse tamanho, o ícone de
interromper repetido ficava escuro e ilegível. A associação vem da cor, da
posição ao lado do medidor e da quantidade, sem depender de miniaturas do ícone.

O chip de ouro (moedinha + número) fica ESCONDIDO enquanto as cargas estão
ligadas, não apagado — a cena não muda, e desligar
InterruptChargeTuning.enabled devolve o botão de antes sozinho.

Nó próprio, criado em código e não na cena, pelo mesmo motivo do
ActionButtonAccent logo ao lado: é desenho, não layout, e ele precisa de um
`_draw` só dele.
```

<a id="gap"></a>
## `gap`

```
ONDE ELE MORA: uma RÉGUA DE PONTA A PONTA, logo acima da tarja do nome
(2026-09-07, pedido do usuário depois de ver os selos no canto: "não
precisa ter o ícone de interromper, esses dois que você colocou, porque o
próprio ícone do botão já é o ícone de interromper — vamos colocar apenas
as cargas de cooldown, desde o começo do botão até o final dele").

Ele está certo nas duas pontas. O selo era o ícone do INTERROMPER
desenhado DENTRO do botão do INTERROMPER: a mesma figura duas vezes, e a
pequena não acrescentava nada que a grande já não dissesse. E espremido
no canto o medidor tinha 30px pra cinco blocos. Ocupando a largura do
botão ele tem ~130 — dá pra contar de relance, que é a única coisa que
ele precisa fazer.

O botão agora separa os dois sinais: a régua de cima mostra o progresso da
próxima recarga, e uma fileira pequena no rodapé mostra quantas cargas já
estão prontas. Essa fileira continua vermelha e legível quando o botão fica
desabilitado; o jogador não precisa inferir o estoque pelo estado apagado.

NO TOPO fica a régua de recarga, e no rodapé do ícone entram os PIPs de
estoque, logo acima da tarja do nome. Cargas prontas são pontos vermelhos
preenchidos com núcleo claro; vagas são círculos de aro vermelho vivo e miolo
escuro. A base escura e o aro da fileira mantêm os marcadores visíveis mesmo
quando o botão está desabilitado.

Mesmos 3px de folga lateral da NameBand, pra régua e tarja ficarem no
mesmo prumo nas duas pontas.
```

<a id="icon"></a>
## `icon`

```
O ÍCONE DESCE ATÉ O VÃO QUE SOBROU (2026-09-07, pedido do usuário: "o
ícone do fundo do botão, quero que desça um pouco mais pra ficar
centralizado").

MatchUI._dress_action_button centra o ícone abaixo da régua superior. A
fileira nova de PIPs ocupa só o rodapé do ícone, sem empurrar o texto e sem
esconder as espadas no centro do botão.

Feito AQUI e não no MatchUI porque é uma correção do INTERROMPER: os
outros botões do dock não têm régua nenhuma no topo e ficariam com o
ícone torto pra baixo.
```

<a id="left"></a>
## `left`

```
Medidor em viradas INTEIRAS, igual ao da placa (ver InterruptChargePips):
`cooldown_left` conta pra baixo, o que já passou é o total menos ele.
O MEDIDOR NÃO SOME MAIS (2026-09-07, pedido do usuário: "as cargas do
cooldown, eu quero que ela fique sempre acesa, mesmo que tenha cinco
cargas já completas — fica mais simétrico").

Antes ele aparecia só com recarga andando, e a régua embaixo do botão
nascia e morria a cada carga gasta — o botão mudava de altura visual toda
hora. Agora a fileira de bloquinhos é fixa: com o estoque CHEIO ela fica
inteira acesa (não há o que esperar, e é isso que ela diz), e volta a
esvaziar assim que uma carga é gasta. Isto contraria a nota do
InterruptChargePips.draw_row sobre "barra parada é ruído" — a nota valia
quando o medidor era um retângulo espremido embaixo de um selo; espalhado
pela fileira inteira ele virou a régua do botão, e uma régua que pisca
fora é pior que uma parada.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Cor do recurso, a mesma do anel do botão e dos selos da plaquinha — é ela
que diz "esta régua é do INTERROMPER" agora que não há mais ícone aqui.
TRILHA ESCURA atrás da régua (2026-09-07). Sem ela a régua no topo do
botão encostava no anel colorido da moldura — que é do MESMO vermelho — e
os cinco blocos acesos liam como recortes na borda, não como um medidor.
É a mesma tarja preta que a NameBand usa embaixo: o botão passa a ter uma
faixa escura em cada ponta, e a régua vive dentro de uma delas.
```

<a id="estoque-em-numero"></a>
## Os pontinhos viraram "2/2" (2026-09-20)

```
"As cargas de interromper não dá pra ser visto direito do celular. Tira esse
desenho e coloca 2/2 bem legível e grande, fonte do jogo."

_draw_stock_pips não desenha mais círculo nenhum: escreve "<cargas>/<slots>" na
fonte pixel do jogo em corpo 20 (STOCK_FONT), com contorno preto, na mesma
plaquinha escura de antes, no mesmo lugar (rodapé do botão, acima da tarja do
nome). O ready_flash continua: quando uma carga volta, o número pisca branco.
Sem carga o número escurece junto com a ação.

O MEDIDOR DE RECARGA no topo do botão FICOU. Ele é uma barra, não um pontinho:
lê bem de longe e é o que diz "falta tanto pra próxima". Se ele também
incomodar, é outro pedido.
```
