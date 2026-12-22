# Notas de `scripts/ui/lobby/lobby_layout.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
lobby_layout.gd — o DESENHO da tela ONLINE (hospedar / entrar em sala),
2026-09-03.

POR QUE ELE EXISTE. O resto do jogo já fala uma língua só: título, escolha
de herói e codex são montados em código com as peças do UIKit (pílula,
cartão, rótulo com contorno) sobre o fundo tinta do jogo. O Online era a
última tela de fora — Button e Label crus do tema dentro de um painel
centralizado, sem cabeçalho, sem pílula, sem a fonte da marca. Pedido do
usuário: "padronização de layout... o codex, tela inicial, tudo segue um
padrão; quero que faça isso na parte do online, onde hospeda ou entra em
sala, e a tela seguinte também".

AS DUAS TELAS SÃO A MESMA CENA. "Onde hospeda ou entra" e "a tela seguinte"
(a SALA aberta: código, convidado conectado, COMEÇAR) são dois ESTADOS do
mesmo Lobby — ver `set_room_state` no fim do arquivo. Os dois recebem o
mesmo cabeçalho, os mesmos cartões e as mesmas pílulas; o que muda é o que
está aceso.

SEPARADO de lobby_screen.gd de propósito, mesmo motivo de MetaCard e
CodexTabs: aquele arquivo cuida de REDE (sinais do NetManager, quem é host,
quando dá pra começar) e este cuida de LAYOUT. São dois assuntos que mudam
por motivos diferentes.

A CENA (scenes/ui/Lobby.tscn) NÃO é editada — regra do projeto: a cena é do
usuário, o código é meu. O painel antigo dela é dispensado em runtime e
esta montagem entra no lugar, exatamente como title_screen.gd faz com os
quatro botões do título.

─── PASSADA DE 2026-09-09 (REGRA ZERO + BUILDS) ───
Pedido do usuário, com o print da janela de BUILDS na mão: "melhore o
layout/design da parte de ONLINE baseado nessa tela, e remova todas as
letras miúdas". Duas coisas:
  · TODO texto subiu pro piso da REGRA ZERO — título de tela 22→26 na fonte
    da marca (o mesmo corpo do nome do herói no topo de BUILDS), chip
    13→17, rótulo de botão 17→18, e os cinco textos de status/legenda que
    estavam em 12-14 (nota de salas, linha de modo, status do host, status
    geral, botão COPIAR, botão aceitar-novato) foram todos pra 18. Nenhuma
    frase precisou ser cortada — as pílulas é que cresceram pra caber.
  · O FIO FINO sob o cabeçalho (`_rule`), a única peça de desenho que BUILDS
    tinha e esta tela não — agora as duas abrem igual: cabeçalho, fio,
    conteúdo.
```

<a id="lanes"></a>
## `lanes`

```
OS DOIS CAMINHOS LADO A LADO, e não um embaixo do outro como na versão
antiga: hospedar e entrar são a MESMA decisão tomada uma vez, e empilhados
eles pareciam um passo depois do outro (o convidado descia até o campo de
código passando por um botão de hospedar que não era pra ele).
```

<a id="header"></a>
## `_header`

```
─────────────────────────── CABEÇALHO ───────────────────────────
Mesma linha do codex: VOLTAR em pílula à esquerda, o nome da tela no meio na
fonte da MARCA (Press Start 2P, a do logo do título) e um chip de estado à
direita, onde o codex põe o nível da conta.
```

<a id="card"></a>
## `_card`

```
─────────────────────────── OS CARTÕES ───────────────────────────
A casca é a MESMA do cartão de BUILDS (MetaCard): a moldura da pílula do
kit com o canto suave `UIKit.BLOCK_CORNER` no lugar do raio redondo — miolo,
borda e halo vêm todos de `UIKit.pill_style`, só o canto muda. Antes era o
`chip_style` (canto 6, borda fininha), de outra família que os blocos de
BUILDS.
```

<a id="set-room-state"></a>
## `set_room_state`

```
─────────────────────────── OS DOIS ESTADOS ───────────────────────────
`state`: "livre" (nada aberto), "sala" (a sala existe, esperando o outro) e
"pronto" (os dois na sala). É a "tela seguinte" do pedido do usuário — só
que sem trocar de tela: o mesmo layout, com as peças que deixaram de fazer
sentido apagadas.
```

<a id="set-accept"></a>
## `set_accept`

```
─────────────────── ACEITAR NOVATO (a preferência) ───────────────────
Ver Progression.accepts_beginners. É a resposta DADA ANTES — o que vale
sozinho no dia em que existir PROCURAR SALA, onde não há a quem perguntar na
hora. Fica no rodapé, e não dentro de um dos dois cartões, porque vale pros
dois caminhos: hospedando ou entrando.

Só faz sentido pra quem já saiu do aprendizado: pra quem nunca venceu, a
partida é simplificada de qualquer jeito e o botão prometeria uma escolha
que não existe. Por isso `visible` depende de `is_veteran`.
```

<a id="a-fila-e-a-tela"></a>
## `a-fila-e-a-tela`

```
2026-09-22. Print dele da tela ONLINE, com a frase: "nosso jogo vai ser
baseado em RANQUEADA... falta um PESO a ser aplicado na ranqueada, tá sem
peso, sem importância".

O DIAGNÓSTICO NÃO ERA FALTA DE ARTE. A tela tinha seis controles — VOLTAR,
NOME, CONTA, RANQUEADA, TEMPORADA, CRIAR SALA, ENTRAR CÓDIGO, RANKING — e
TODOS eram a mesma pílula de contorno vazio, empilhados, com a mesma altura
e a mesma cor. Quando tudo tem a mesma moldura, nada é o principal: o olho
não tem onde cair primeiro. Trocar PNG não resolveria isso sozinho.

O QUE MUDOU:
- A ranqueada virou um CARTAZ (ranked_banner.gd): emblema da faixa em 128px,
  os pontos em corpo 40, a barra até o próximo degrau e UM botão preenchido
  (SolidButton) em vez de pílula. Ocupa o meio da tela inteiro.
- TEMPORADA, RANKING e SALA DE AMIGO viraram três pílulas baixas no rodapé.
  São o contraste que faz o cartaz pesar — se elas crescerem, ele encolhe.
- A lista de salas, CRIAR SALA e ENTRAR CÓDIGO saíram da primeira dobra e
  moram atrás de SALA DE AMIGO (ver ui__lobby__lobby_sections.md).

Dos quatro mockups feitos antes de mexer no código (canvas "Mockups ONLINE /
RANQUEADA"), este é o A. O B (placa do jogador com retrato + top 3) e o C
(abas RANQUEADA|SALA e a escada das seis faixas) continuam em pé como
próximos passos — o B pede retrato de herói, o C pede os seis emblemas.
```

<a id="nome-saiu"></a>
## `nome-saiu`

```
2026-09-22, no mesmo pedido: "aquele botão NOME pode ser removido agora que
temos a conta funcionando".

A tela CONTA (email_prompt.gd) tem "NOME NAS RANQUEADAS" com SALVAR NOME, e é
esse nome que o ranking mostra. O botão NOME do cabeçalho abria um segundo
caminho pro mesmo dado — e gastava a linha de cima, que é a mais cara da
tela. Saiu o botão, saiu o `_open_player_name_prompt` do lobby_screen; o
online_name_prompt.gd continua no repositório, sem chamador.
```

<a id="retratos-da-sala"></a>
## `retratos-da-sala`

```
2026-09-24. Pedido dele, com print: "quero que apareça o herói escolhido do
lado esquerdo, nesse espaço vazio, e do oponente do lado direito".

LAYOUT: [meu retrato] [título / código / VOCÊ-OUTRO / status / modo] [retrato
do oponente]. Os retratos moram no VÃO LATERAL do bloco de texto; o bloco
tem ~150px de altura e o retrato 152, então a sala NÃO cresce por causa deles.

Histórico do tamanho (duas reprovações no mesmo dia):
1. 76px ao lado só do título/código: "o herói tá minúsculo, dá pra aumentar
   o dobro disso, deixe alinhado".
2. 152px na MESMA linha do título/código: o herói dobrou, mas a linha passou
   a ter a altura do retrato e empurrou VOCÊ/OUTRO/status pra baixo — a sala
   inteira cresceu ~75px. "Você aumentou o tamanho do herói mas aumentou o
   layout de tudo."
Regra que ficou: retrato grande SIM, mas ao lado do bloco INTEIRO de texto.
Se um dia o bloco encolher, o retrato encolhe junto (ROOM_PORTRAIT_BOX ~ a
altura do bloco), nunca o contrário.

SHRINK_CENTER nos dois retratos: com o FILL padrão o botão esticava pra
altura do bloco e deformava o quadrado.

OPONENTE desconhecido = retrato "?" na cor apagada (TINT_IDLE). Host sabe o
herói do convidado por client_hero_received; convidado sabe o do host por
host_hero_received (ver net__NetManager.md#send-host-hero).
```
