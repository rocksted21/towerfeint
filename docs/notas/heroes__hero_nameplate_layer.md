# Notas de `scripts/heroes/hero_nameplate_layer.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_nameplate_layer.gd — a PLACA DE NOME do herói, um nó por time, filho da
HeroLayer (ver hero_layer.gd) desenhando em cima da cabeça dele.

Pedido do usuário 2026-09-03: "as músicas de ultimate e de hino falam o nome
do herói — quero o nome dele em cima da cabeça, pra quando a música tocar
ficar visível que ela fala DELE; e não um texto qualquer, tem que ser bonito,
com um efeitinho quando o hino/ultimate tocar".

─── POR QUE UM NÓ POR TIME (e não desenhar no _draw do herói) ───
Mesma razão do hero_outline_layer.gd: um CanvasItem carrega UM material, e
aqui o material é obrigatório (o shader tinge pelo modulate pra sombra/halo/
texto poderem ter cores diferentes no mesmo canvas — ver NameplateText). A
placa também não pode herdar o material de CONTORNO do herói — contorno em
letra de 11px vira borrão. Então: canvas próprio, com o
hero_nameplate.gdshader, um por time.

─── DE ONDE VEM O "ESTÁ TOCANDO A MÚSICA DELE" ───
De MusicManager.spotlight_hero() (deduzido do nome do nó da faixa que está
no ar — nenhum estado novo, nenhum campo novo de rede) e, pro ultimate do
jogador local, direto de game.hero_ultimate_active, que acende no MESMO
frame do golpe em vez de esperar o crossfade do grito. Se os dois jogadores
escolherem o MESMO herói, as duas placas acendem juntas — é o certo: a
música grita um nome só, e ele é dos dois.

─── O QUE A PLACA FAZ ───
Parada: nome em marfim translúcido com sombra dura, um risquinho na cor do
time embaixo (losango nas pontas), flutuando de leve. Acesa: vira ouro,
cresce, ganha halo, as letras ondulam em sequência (como vocal) e um brilho
corrido atravessa a palavra (o `sweep` do shader). O hino, que TOMA a trilha
até alguém tomar de volta, tem auge curto e depois assenta numa brasa baixa
(`crowned_heat`) — a placa fica marcando quem é o dono da trilha.

─── O NOME SAI DE CENA ENQUANTO ELE AGE (2026-09-04) ───
Pedido do usuário: com o herói construindo/upgradando/blefando, o nome se
RECOLHE (letras puxando de fora pra dentro, ver hero_nameplate_fold.gd) e
fica só a caixinha de ouro/vida; quando ele volta a andar, o nome renasce
do meio pras pontas. A caixinha nunca se mexe — é informação de jogo.

Todos os números moram em res://tuning/hero_nameplate_tuning.tres
(HeroNameplateTuning) — nada de const de tuning aqui, regra do projeto.
```

<a id="statuspip"></a>
## `StatusPip`

```
O OURO e a VIDA embaixo do nome (2026-09-04) — arquivo próprio porque é
informação de PARTIDA, não de placa; preload e não class_name pelo motivo
de sempre (arquivo novo só entra no cache de classes globais depois de uma
varredura do editor).
```

<a id="platemetrics"></a>
## `PlateMetrics`

```
A RÉGUA DA PLACA (2026-09-07) — quanto ela ocupa acima da cabeça. Saiu daqui
pra um arquivo próprio porque quem decide ONDE O HERÓI PARA (ver
scripts/rituals/ritual_column.gd) precisa da mesma conta antes de este nó
existir. Ver o cabeçalho de hero_plate_metrics.gd pro porquê de ser um
terceiro arquivo e não uma estática aqui.
```

<a id="fold"></a>
## `_fold`

```
RECOLHIMENTO: 0 nome inteiro, 1 nome guardado (só a plaquinha de ouro/vida
fica). Perseguido a cada frame igual o `_heat` e pelo mesmo motivo — o
herói pode começar e cancelar um ritual no meio da animação, e perseguir um
alvo é imune a isso; tween disparado por evento não seria.
```

<a id="skip-button-cover"></a>
## `skip_button_cover`

```
0..1 de "o botão de PULAR está ocupando a faixa do nome" (2026-09-07, ver
reveal_skip_button.gd). Escrito de fora pelo próprio botão, quadro a quadro.

Ele mora EXATAMENTE onde a palavra mora — foi a escolha do usuário, e é a
certa: aquele é o único espaço da coluna da cabeça que já está reservado e
que não carrega número nenhum. Mas dois inquilinos no mesmo espaço é o bug
de sempre, então o nome se recolhe pelo mecanismo que já existe pra isso
(`_fold`). [[feedback_rotulos_viram_icone]]
```

<a id="stage-hide"></a>
## `_stage_hide`

```
SAIR DA FRENTE DA CENA DE CANCELAMENTO (2026-09-05, pedido do usuário sobre
os prints do INTERROMPER: "podemos remover algumas coisas da tela, como a
caixa do inimigo com gold e vida, da mesma forma que o nome sai quando está
castando"). 0 = placa normal, 1 = placa inteira fora de cena.

NÃO é o mesmo mecanismo do `_fold` acima, e não dava pra reusar: o
recolhimento anda por `delta`, e a cena inteira do INTERROMPER acontece com
Engine.time_scale = 0, onde delta é ZERO — a placa ficaria congelada no
meio do caminho. Este aqui anda por relógio de parede, igual todo o resto
da cena (ver cancel_scene.gd).
```

<a id="is-acting"></a>
## `_is_acting`

```
"O herói está fazendo alguma coisa": construindo, upgradando, blefando,
capturando — qualquer ritual sustentado. Não é uma pergunta nova nem um
campo novo: é o MESMO `mode` que troca o sprite dele pra pose de cast (ver
game._update_hero_animation_modes), então a placa se recolhe no frame exato
em que ele começa a agir, e o cliente online sabe disso de graça.
```

<a id="target-fold"></a>
## `_target_fold`

```
O nome sai de cena enquanto ele age — MENOS quando a música dele está no
ar. Hino e ultimate são justamente o momento em que a placa existe (ver o
cabeçalho deste arquivo): se o grito falasse o nome dele e a placa
estivesse recolhida porque ele por acaso estava construindo, o efeito
inteiro se perderia. Então o calor manda no recolhimento, e não o
contrário.
```

<a id="target-heat"></a>
## `_target_heat`

```
O prazo é em VIRADAS (ver TUNING.ignite_beats): a placa acende na virada em
que a música do herói entra e apaga no começo da seguinte, mesmo que o
áudio continue rolando — a música do ultimate passa da encenação e o hino
fica no ar a partida inteira, então o fim do som não serve de limite.
```

<a id="update-stage-hide"></a>
## `_update_stage_hide`

```
Ver _stage_hide. `modulate` do nó (e não alfa em cada cor desenhada): a
placa é feita de nome + sombra + halo + floreio + plaquinha de ouro/vida,
cada um com sua própria cor e alguns passando por shader — multiplicar tudo
de uma vez no CanvasItem é a única forma que não deixa uma peça pra trás.
A PLACA SAI DA FRENTE DA CENA DO INTERROMPER — mas só o NOME (2026-09-07).

Ela sumia INTEIRA (modulate.a da camada), e isso enterrou o caça-níquel do
ouro assim que ele nasceu: o número gira exatamente durante o congelamento
do cancelamento, que é justo quando a placa estava invisível. O usuário:
"não estou conseguindo ver direito o placar do caça-níquel acontecer".

A correção não é trazer a placa toda de volta — ela sumia por um motivo bom,
a palavra grande cruzando a cena. É [[feedback_rotulos_viram_icone]] de
novo: o rótulo que atrapalha perde o TEXTO, não o espaço. Some o nome (e o
floreio), fica a linha de ouro e cargas, que é a informação que a cena
acabou de mudar e que o jogador precisa ler no exato instante em que ela
muda.
```

<a id="head-top"></a>
## `_head_top`

```
Canto superior esquerdo da palavra, já com a flutuação e o crescimento do
auge aplicados. Acompanha o herói pixel a pixel: posição INTERPOLADA (ver
HeroMotion), recuo da fileira 7, e — durante o ultimate — o mesmo
crescimento/deslize que o sprite recebe (ver hero_ultimate_system.
hero_draw_scale/hero_draw_offset), senão a placa descolaria da cabeça bem no
momento mais visível da partida.
```

<a id="head"></a>
## `head`

```
Não é "metade da altura do sprite": é metade MENOS a folga vazia que a
arte deixa acima da cabeça (ver TUNING.head_inset_ratio) — por isso a
conta é proporcional, e não um número fixo de pixels que teria que ser
diferente pro Infernal (box 88) e pro resto (box 64).
```

<a id="top"></a>
## `top`

```
A linha de ouro/vida (ver _draw_status_pip) mora ENTRE o floreio e a
cabeça — sem reservar altura pra ela, a placa continuaria colada no
herói e os números cairiam em cima do sprite (visto em print, 2026-09-04).
Quem não desenha a linha não paga o espaço: o herói local fica com a
placa na mesma altura de antes.
```

<a id="pull"></a>
## `pull`

```
A PLACA NÃO NASCE CORTADA (2026-09-07). Nas duas fileiras da zona NORTE a
borda de cima da câmera passa por dentro dela — e desde esta data o herói
PARA lá de propósito, no flanco da torre que ele está erguendo (ver
RitualColumn.stand_cost). Em vez de empurrar a placa pra baixo e jogá-la
na cara dele, ela devolve o AR que carrega de enfeite, e só ele.
A régua é a PLAQUINHA de ouro/cargas, não a palavra: o nome já se recolhe
sozinho enquanto o herói age e pode sair de quadro sem prejuízo — o que não
pode faltar na tela é o número que o adversário lê pra decidir.
```

<a id="hero-center"></a>
## `_hero_center`

```
Centro do sprite do herói em mundo — versão enxuta de _head_top, sem o auge
do ultimate. draw_pos já traz o deslocamento de estacionar embutido, então o
que se pendurar aqui nasce colado nele. Ver hero_motion.gd.

É a âncora da FAIXA de ouro/carga (hero_status_strip.gd) e da
plaquinha do herói estacionado. Ficar de fora do crescimento do ultimate é
de propósito: a faixa é leitura de partida e não pode inchar junto com a
cena, ou taparia o golpe que ela acompanha.
```

<a id="scene-lift"></a>
## `_scene_lift`

```
Quanto a placa SOBE durante a cena do blefe mordido (2026-09-07).

A primeira tentativa foi de z_index: placa atrás do herói. O usuário matou a
ideia na hora certa — "se fica atrás, o herói esconde o ouro e as cargas; se
fica em cima, esconde a animação". Ele está certo, e a conclusão é que o
problema nunca foi ordem de desenho: os dois querem o MESMO espaço, e
empilhar um sobre o outro só escolhe qual deles some.

Então a placa sai do caminho em vez de brigar por ele. As duas poses da cena
crescem PRA CIMA — o atordoado tem estrelas girando acima da cabeça, o
comemorante levanta os braços — e é exatamente essa faixa que a placa
ocupava. Subindo o valor de um selo, os dois cabem inteiros e a placa
continua na frente, legível, sem esconder nada.
```

<a id="pip-reserved-height"></a>
## `_pip_reserved_height`

```
Altura que a linha de ouro/vida ocupa embaixo do floreio, 0 quando ela não
vai ser desenhada nesta placa. Lida por _head_top (pra levantar a placa) e
por _draw_status_pip (pra saber onde escrever) — a MESMA conta nos dois,
senão eles descolam.
A conta em si mora em hero_plate_metrics.gd desde 2026-09-07 — quem escolhe
a célula do herói (RitualColumn) precisa dela antes deste nó existir.
status_pip_lift entra na altura RESERVADA, e não na posição da plaquinha:
assim a placa INTEIRA sobe junto (nome, floreio e números guardam as
distâncias entre si). Ver o campo no tuning: print do usuário 2026-09-04, a
caixa encostando nos chifres do vampiro.
```

<a id="plate-top"></a>
## `plate_top`

```
ONDE A PLACA TERMINA, EM CIMA (centro em X, topo em Y), em mundo.

Existe pro botão de PULAR poder morar logo acima dela sem duplicar a
matemática da flutuação, do recuo da fileira 7 e do crescimento do ultimate
(ver reveal_skip_button.gd). Devolve a linha do topo da PALAVRA no tamanho
parado — de propósito não acompanha o crescimento do auge: o botão subindo e
descendo junto com o hino leria como bug, e durante o hino ele nem está no
ar.
```

<a id="bloco-19"></a>
## `bloco-19`

```
A FAIXA PRIMEIRO, e fora de qualquer saída antecipada: ela é informação de
partida (ouro e carga), não enfeite de nome. Herói sem nome, placa
recolhida, herói estacionado, cena do INTERROMPER no ar — em todos esses
casos o resto deste _draw desiste, e o número não pode desistir junto.
Ver hero_status_strip.gd.
```

<a id="bloco-20"></a>
## `bloco-20`

```
O NOME PERDE A VAGA pra faixa quando ela espelha pra cima (herói ao sul da
relíquia, no evento): os dois moram acima da cabeça e o usuário já
escolheu quem fica — "pode remover o nome do herói daí". Ver
HeroStatusStrip.above_head.
```

<a id="size-px"></a>
## `size_px`

```
TAMANHO INTEIRO de fonte (2026-09-04, ver nameplate_text.gd): a Press
Start 2P é pixel de verdade — meio pixel de corpo borra a letra, que é
justamente o que o usuário reclamou da fonte antiga. Então o crescimento
do auge sobe de 1 em 1 px em vez de ser contínuo.
```

<a id="bloco-22"></a>
## `bloco-22`

```
ESTACIONADO NO DOCK (2026-09-08): o herói ocioso saiu de cima da zona de
construção (ver HeroMotion.parked / HeroMovementTuning.park_*). Ali a
palavra e o floreio só sujariam o canto — fica só a plaquinha de ouro e
cargas, ao LADO do herói (à direita do azul, à esquerda do vermelho), que
é a única coisa que precisa continuar legível. Mesmo espírito do
_stage_hidden: "o rótulo que atrapalha perde o TEXTO, não o espaço".
```

<a id="bloco-23"></a>
## `bloco-23`

```
O halo virou ANEL (a palavra repetida deslocada nas diagonais):
fonte de verdade não deixa inflar o quad do glifo como o pack de
texturas deixava. glow_expand vira raio em pixels, por isso a
multiplicação pela altura — o campo continua significando "quanto
do corpo da letra", e o .tres não precisou ser re-tunado.
```

<a id="draw-status-strip"></a>
## `_draw_status_strip`

```
OURO e VIDA do dono da placa, na linha abaixo do floreio (ver
hero_status_pip.gd). Desde 2026-09-06 os DOIS heróis mostram
(TUNING.status_pip_enemy_only virou false): o ouro do jogador saiu do dock
esquerdo e vive aqui também, senão ele olharia o ouro do P2 na cabeça do P2
e o próprio ouro em lugar nenhum. `_local_build_team()` continua sendo quem
responde "quem sou eu" quando o tuning volta a pedir só o inimigo — e não
"blue" fixo, porque no cliente online o adversário é o AZUL.
A faixa de ouro/cargas embaixo dos pés do herói. O rolo do ouro é o MESMO
`_gold_reel` da linha antiga: quem gira é o número, não o layout.
```

<a id="reserved-gold"></a>
## `reserved_gold`

```
RESERVA DA ORDEM SELADA (2026-09-06, bug do usuário: "o dinheiro gasto com
ações não está sendo descontado"). O ouro só sai de verdade na virada (ver
beat_cycle.consume_blue_queued_order — de propósito, pra cancelar não
precisar de reembolso), mas a renda da virada JÁ entrou quando a janela de
decisão abre. Com renda 20 e torre base 20 os dois se anulam e o número
nunca mexe: parece que a ação saiu de graça. Aqui a pílula mostra o ouro
JÁ menos o custo do que está selado — o var real não é tocado, então o
cancelamento continua sem reembolso. Só na pílula de quem está olhando a
tela (queued_order é sempre a ordem local).

─── SÓ QUANDO A ORDEM VAI MESMO SAIR (bug 2026-09-06: "o ouro chega em
ZERO e nunca mais sai de lá", e acontece no SOLO também) ───
Faltava a metade de baixo da regra. Uma ordem selada SEM ouro pra pagar
não é reserva nenhuma — ela fica "PRÉ-MARCADA" esperando (ver
BeatCycle.consume_blue_queued_order), e descontar um custo que ninguém
pagou punha a pílula em zero pelo `maxi`. Aí o número NUNCA mais saía do
zero, e não por engano de desenho: cada virada a renda entrava, a
subtração comia tudo de novo, e no instante em que o ouro finalmente
alcançava o custo a ordem executava e zerava de verdade. O jogador via
zero permanente e não tinha como saber quanto tinha — justamente o
número em cima do qual ele decide blefe e interromper.
Com ouro suficiente a reserva continua valendo, que é o pedido original
("o dinheiro gasto com ações não está sendo descontado"): a pílula mostra
o que SOBRA depois da ação. Sem ouro suficiente ela mostra o que ele tem
de verdade, que é a informação útil ali ("tenho 30, a torre custa 40").

─── O BLEFE SEGUE ESCONDIDO ATÉ TERMINAR (2026-09-08) ───
Quem decide quanto a pílula esconde — e por quanto tempo — é
GoldLedger.reserved_display: na fase de decisão, qualquer ordem selada;
depois do commit, só um FEINT, e só enquanto o ritual fingido vive. Sem
isso o número pulava de volta pro valor cheio no instante em que o
combate começava (o blefe nunca debita o cofre de verdade), e o pulo
entregava a mentira. Ver o cabeçalho de scripts/match/gold_ledger.gd.
```

<a id="ammo"></a>
## `ammo`

```
CARGAS DE INTERROMPER (2026-09-06, pedido do usuário: "podemos colocar as
cargas na própria barra de ouro e vida que fica acima da cabeça dele... na
verdade até tirar a vida, pois a vida é no core"). É a informação que faz o
core do jogo existir: ler a carga do adversário É o mindgame ("ele está a
zero, agora eu upo"). A vida saiu por padrão — ver
HeroNameplateTuning.status_pip_show_life, que a traz de volta.
```

<a id="left"></a>
## `left`

```
O MEDIDOR DE RECARGA em viradas INTEIRAS, não em fração (ver
InterruptChargePips, "COMO ELE MOSTRA 3 TURNOS"): são `recharge_beats`
bloquinhos e um acende por virada. `cooldown_left` conta pra baixo,
então o que já passou é o total menos ele.

A RÉGUA NÃO SOME MAIS (2026-09-07, mesma decisão do dock): com o
estoque cheio ela fica inteira acesa em vez de desaparecer. Sumir
fazia a placa mudar de altura a cada carga gasta, bem em cima da
cabeça do herói, e tirava da tela justamente a régua que ensina o
ritmo da recarga.
```

<a id="draw-word"></a>
## `_draw_word`

```
Desenha a palavra inteira uma vez, numa cor só (ver nameplate_text.gd — a
ondulação por letra e o anel do halo moram lá). O mesmo material serve pras
três passadas — sombra, halo e texto — porque o shader tira a cor do
modulate de cada draw (ver hero_nameplate.gdshader).
```

<a id="center-x"></a>
## `center_x`

```
Com o nome recolhido (ver hero_nameplate_fold.gd) o risco NÃO some junto:
encolhe até a largura de tampa da plaquinha de ouro/vida, puxando os dois
losangos pro meio. É ele que segura a cor do time em cima do herói
enquanto o nome não está lá — e é o mesmo movimento das letras, que
também vêm pro centro, então as duas coisas se recolhem juntas.
```
