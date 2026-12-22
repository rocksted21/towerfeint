# Notas de `scripts/heroes/hero_status_pip.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_status_pip.gd — o OURO e as CARGAS DE INTERROMPER do dono da placa,
desenhados logo abaixo do nome do herói.

2026-09-06: a VIDA DO NÚCLEO saiu daqui e as CARGAS entraram no lugar dela
(pedido do usuário, no mesmo dia em que interromper deixou de custar ouro —
ver scripts/match/interrupt_charges.gd): "podemos colocar as cargas na
própria barra de ouro e vida que fica acima da cabeça dele... na verdade até
TIRAR a vida, pois a vida é no core, ali que temos marcado".

Ele está certo nas duas pontas. A vida do núcleo já é desenhada no núcleo, e
repeti-la aqui gastava metade da plaquinha com o número menos acionável da
tela. A carga é o contrário: é a informação mais acionável que existe agora —
"ele está a zero, agora eu upo" é a leitura que faltava pro core do jogo
aparecer. LER A CARGA DO ADVERSÁRIO É O MINDGAME.

O coração não foi apagado: HeroNameplateTuning.status_pip_show_life traz a
vida de volta pelo Inspector, e a plaquinha cresce sozinha pra caber as duas
coisas.

Pedido do usuário 2026-09-04: "vamos tirar a vida e o gold da dock e botar
no próprio herói inimigo — a gente bate o olho no herói e já sabe quanto de
vida e gold ele tem, não fica caçando informação em dock". Antes esses dois
números do adversário viviam no dock direito, misturados com os botões do
JOGADOR, e ninguém sabia de quem eram.

2026-09-06: passou a valer pros DOIS heróis (status_pip_enemy_only virou
false). Enquanto só o inimigo mostrava, o jogador olhava o ouro do P2 em
cima da cabeça dele e depois olhava o próprio herói e não achava nada —
tinha que voltar pro dock. Agora é a mesma plaquinha nas duas cabeças, e o
dock ficou só com botão.

Mora fora de hero_nameplate_layer.gd de propósito: aquele arquivo é dono de
uma coisa só (a palavra e o efeito dela quando a música toca), e isto é
informação de PARTIDA. O layer só chama `draw_on` no fim do próprio _draw.

─── POR QUE NÃO USA OS ÍCONES DA HUD (moeda.png / vida.png) ───
O canvas da placa carrega o hero_nameplate.gdshader, que joga fora o RGB da
textura e fica só com o ALFA (ver o comentário grande lá) — é isso que
permite sombra/halo/texto em cores diferentes num CanvasItem só. Desenhar os
PNG ali sairia como silhueta chapada dos dois. Então a moeda é um círculo e
o coração é dois círculos + um triângulo, desenhados na mão: nesse tamanho
(uns 6px) a silhueta é tudo que se lê de qualquer jeito.

Os dígitos são a fonte do TÍTULO do jogo (Press Start 2P, via
NameplateText) — a MESMA do nome logo acima, então a linha inteira tem uma
família visual só. Trocada em 2026-09-04 junto com o nome: o pack de glifos
anterior era largo demais pra número pequeno em cima de sprite.
```

<a id="nameplatetext"></a>
## `NameplateText`

```
`layer`: o Node2D da placa (quem tem o material e o _draw aberto).
`top_y`: onde a linha começa, em coordenadas locais do layer — o chamador
passa o rodapé do floreio.
`center_x`: centro da palavra, pra linha nascer centrada com o nome.
`heat`: 0..1, o mesmo "calor" da placa — a linha acende junto quando o hino
ou o ultimate daquele herói está no ar, senão ficaria opaca no meio de uma
placa dourada e brilhando.
A fonte do TÍTULO do jogo escrevendo na placa (2026-09-04) — preload e não
class_name pelo motivo de sempre: arquivo novo só entra no cache de classes
globais depois de uma varredura do editor.
```

<a id="draw-on"></a>
## `draw_on`

```
`team_color`: a cor do time do DONO da placa — vira a borda da plaquinha.
Vem de fora (hero_nameplate_layer) e não de um campo do tuning de propósito:
é a MESMA cor do floreio logo acima, e duas fontes pro mesmo dado divergem
no dia em que uma das duas for mexida.
`charges`/`charge_max`: cargas de INTERROMPER na mão e o teto delas (ver
scripts/match/interrupt_charges.gd). `beats_done`/`beats_total`: quantas
viradas da recarga já passaram e quantas ela leva inteira — é esse par que
vira os bloquinhos do medidor e responde "faltam quantos turnos?".
`reel` é o CAÇA-NÍQUEL do número de ouro (scripts/heroes/gold_reel.gd), vivo
na placa porque animação precisa de estado entre quadros e este arquivo é
todo estático. Sem ele (null) a linha desenha o número parado de sempre.
```

<a id="gold-text"></a>
## `gold_text`

```
SEM maxi(gold, 0): desde a aposta espelhada (scripts/match/feint_stake.gd)
o ouro PODE ficar negativo — quem morde um blefe caro sem ter o dinheiro
fica devendo. Aparar no zero esconderia justamente a dívida, que é a
consequência mais importante que a placa tem a comunicar.
```

<a id="in-debt"></a>
## `in_debt`

```
DEVENDO = VERMELHO (2026-09-07). O saldo negativo já existia desde a
aposta espelhada, mas se anunciava só pelo sinal de menos — um caractere
de 6px no meio de uma cena com blefe, atordoamento e giro de caça-níquel
acontecendo ao mesmo tempo. A cor diz de longe o que o "-" dizia de perto.

É ESTADO, não momento: fica vermelha enquanto a dívida durar e volta ao
dourado sozinha quando a renda quitar. O vermelho do GoldReel continua
sendo outra coisa (o instante em que o dinheiro SAI, ver
scripts/heroes/gold_reel.gd) — e o rolo termina nesta cor quando o saldo
fecha negativo, então o giro da mordida desemboca direto na dívida.
```

<a id="gold-color"></a>
## `gold_color`

```
O calor da placa (hino/ultimate) puxa tudo pro dourado do ignite. Devendo,
esse puxão fica bem mais fraco: com o peso cheio o número acendia de volta
pra cor de moeda justamente na hora mais barulhenta da tela, e a dívida
sumia no meio do brilho.
```

<a id="coin-color"></a>
## `coin_color`

```
O NÚMERO GIRA quando o ouro salta (ver GoldReel). A MOEDINHA acompanha a
cor devolvida pelo rolo: no giro de perda o número fica vermelho, e uma
moeda dourada ao lado de um número vermelho seria a HUD se contradizendo
no mesmo instante.
```

<a id="bloco-8"></a>
## `bloco-8`

```
MEDIDOR ESPALHADO, igual ao do dock (2026-09-07). Ele nasceu embaixo
do primeiro selo VAZIO — "é ESTA carga que está voltando" — e com a
recarga em 5 viradas virou uma tirinha de bloquinhos de 2px embaixo
do segundo X, que o usuário não conseguia contar nem entender:
"não precisa ter um pra cada, pode ser um para os dois". Agora é UMA
régua só, começando embaixo do PRIMEIRO selo e indo até a borda do
último, exatamente como no botão.
```

<a id="content-width"></a>
## `content_width`

```
Altura da caixa de conteúdo da plaquinha. Fora do draw_on porque a placa
precisa dela ANTES de desenhar, pra reservar o ar acima da cabeça do herói
(ver hero_nameplate_layer._pip_reserved_height) — e as duas contas têm que
ser a MESMA, senão os números caem em cima do sprite.
LARGURA do conteúdo da linha, na mesma ordem em que draw_on desenha. Estática
e usada pelo próprio draw_on porque quem precisa saber se DUAS plaquinhas vão
se cobrir (ver HeroPlateMetrics.plate_half_width, 2026-09-07) tem que medir
exatamente o que vai sair na tela — largura chutada é placa se encavalando de
novo no dia em que o ouro passar de dois dígitos.
```

<a id="draw-heart"></a>
## `_draw_heart`

```
Coração de silhueta: dois lóbulos + a ponta. Não é bonito de perto e não
precisa ser — a esta altura (uns 6px de lado) o que o jogador lê é a FORMA
contra o chão, e ela tem que bater com o coração verde do dock pra ninguém
precisar aprender um símbolo novo.
```

<a id="draw-plaque"></a>
## `draw_plaque`

```
A plaquinha: borda na cor do time por baixo, fundo escuro por cima recuado
em `status_pip_plaque_border` — é assim que sai o contorno sem precisar de
um segundo desenho de linha (e sem cantos de linha se cruzando feio).

`content_left`/`content_width` são a caixa dos NÚMEROS; a folga
(status_pip_plaque_pad_*) é somada aqui.

`layer` é CanvasItem, e não Node2D, desde 2026-09-08: a MESMA caixa é
desenhada pela plaquinha do núcleo (ver core_status_pip.gd), que sai na
camada do portão. Só usa draw_rect/draw_circle, que são de CanvasItem.
```
