# Notas de `scripts/heroes/hero_ultimate_queue.gd`

<a id="cabecalho"></a>
## `cabecalho`

Pedido do usuário 2026-09-18: *"se eu usar o ultimate pra chamar ele, daí o
outro player pode usar também... e fica na fila, quando acabar a
apresentação de um o outro entra. Acho que isso já arruma o problema de ter
dois cards: aí só usa um."*

Antes disso a conversa passou por empilhar dois cards na tela (o de baixo
entrando como surpresa, com a música alternando). A fila resolveu melhor: um
card de cada vez, e num celular dois cards empilhados não cabiam sem encolher
a letra — o que a REGRA ZERO do CLAUDE.md proíbe.

### Reativo, não simultâneo

A alternativa era declarar o ultimate na fase de construção, às cegas. O
usuário preferiu reativo, e a razão é que reativo fala a língua que o jogo já
fala: o ultimate vira uma **resposta**, igual ao INTERROMPER (ver
`project_cargas_de_interromper` na memória).

<a id="janela"></a>
## `window_open`

A regra que faz a fila valer alguma coisa: **só entra na fila quem clicar
DURANTE a apresentação do adversário.** Clicou depois que a cena baixou, é um
ultimate solo comum, pelo caminho de sempre.

Essa janela curta é o que transforma o segundo golpe numa resposta em vez de
uma coincidência.

É por isso que `HeroUltimateSystem.is_ready` deixou de exigir
`hero_ultimate_active.is_empty()`: o show do OUTRO time não trava mais o
botão — ele É a janela. O que continua travado é o meu próprio show e uma
resposta já guardada.

<a id="release"></a>
## `release`

Chamado pelo fim da apresentação (`HeroUltimateSystem._finish`), DEPOIS de o
herói do primeiro já ter virado tropa — assim o segundo entra num campo onde
o primeiro já está, e a chance de duelo no meio da faixa é real.

`_activate_now` revalida tudo (uso gasto, fase, atordoado): se a janela
fechou nesse meio tempo o segundo simplesmente não sai, sem estado pendurado.

### A vantagem do segundo é de propósito

Quem responde chega inteiro e escolhe onde cair sabendo onde o outro está.
Isso é bom: faz pensar duas vezes antes de ultar cedo, que é justo o que este
redesenho quer.
