# Notas de `scripts/rendering/tower_base_badges.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_base_badges.gd — a fileira de selos no PÉ da torre (2026-09-05).

Dono ÚNICO daquele espaço, que é o ponto do arquivo: antes
MatchRenderer._draw_tower_variant_tag e _draw_tower_buff_badge_row
desenhavam os dois centrados no MESMO ponto (tower_pos.x, +13) e se
sobrepunham em qualquer torre que tivesse variante E buff. Agora quem mede
e distribui é uma função só.

Duas fileiras, de propósito:
  1. IDENTIDADE (sempre, em toda torre): ícone da variante + pips de nível.
     É a herdeira do rótulo de hover "Nv 1 · PORRADA · PÓLVORA", que foi
     deletado — o arquétipo (PORRADA/ELITE/DISTÂNCIA/ESPECIAL) já se lê
     pelo SPRITE da torre e a variante já tinha ícone; só o NÍVEL não tinha
     figura nenhuma, e era só por causa dele que o texto existia. O nome
     por extenso continua vivo no menu de clique (TowerContextMenu, ver
     TowerSystem._tower_info_line).
  2. BUFFS (só na torre em foco): ícone + número, como sempre foram. Ficam
     numa fileira SEPARADA, abaixo, pra a de cima não mudar de largura
     quando o mouse entra e sai da torre.

Desenha no canvas da tower_badge_layer (z 6), nunca no do tabuleiro (z -1),
pelo mesmo motivo de sempre: senão fica atrás da arte da torre.

Números todos em res://tuning/tower_badge_tuning.tres.
```

<a id="footprint-center-x"></a>
## `_footprint_center_x`

```
X do CENTRO real do footprint — é daqui que as duas fileiras de selo
penduram, NÃO de foot_pos.x. foot_pos devolve o centro da célula-PÉ, que na
torre de alcance (footprint 2 de largura) é a coluna da ESQUERDA das duas:
o selo saía colado na borda esquerda em vez de no vão entre os dois tiles
(pedido do usuário 2026-09-05, print da torre de alcance). Só as larguras
PARES precisam do empurrão de meia célula — melee (1) e especial (3) já
caem no centro sozinhas. A conta é a diferença entre o centro geométrico
(w-1)/2.0 e o shift inteiro int((w-1)/2) que _tower_foot_cell aplica.
```

<a id="north"></a>
## `north`

```
Base diferente por lado: a do norte vive presa na trava de tela, a do sul
desce até quase encostar na barra de progresso do turno (ver
TowerBadgeTuning.identity_offset_y_south). O passo até a fileira de buffs
é o mesmo nos dois, pra as duas fileiras não mudarem de distância entre si.
```

<a id="step"></a>
## `step`

```
A fileira de buffs (index 1) senta SEMPRE mais abaixo NA TELA que a de
identidade (2026-09-08, pedido do usuário: "esse demonstrativo está acima
dos ícones de nível e tipo de torre, posiciona mais abaixo"). "Mais
abaixo na tela" tem sinal oposto nos dois lados: no norte as fileiras
crescem pra CIMA (offset menor = mais baixo), no sul crescem pra BAIXO
(offset maior = mais baixo). Por isso o passo entra invertido no norte.
```

<a id="half"></a>
## `half`

```
Presa dentro da TELA, não do tabuleiro. A torre do norte fica colada na
borda de cima e "acima do topo do footprint" cai fora do quadro — a chapa
saía cortada pela metade; a do sul, pelo contrário, tinha chão de sobra
abaixo da última fileira e a trava do tabuleiro a puxava pra cima à toa.
Ler a tela acerta os dois casos com a mesma conta, e continua certo
quando a câmera dá zoom-out na faixa de virada.
```

<a id="bloco-6"></a>
## `bloco-6`

```
TORRE EM RITUAL não mostra ESTA fileira — mas não é mais porque o nível
"não cabe" (regra de 2026-09-05). Desde 2026-09-08 o nível da torre em
ritual é desenhado DENTRO da pilha do próprio ritual, como o par
"1 -> 2" (ver MatchRenderer._draw_ritual_level_pair): lá ele fica colado
na seta, diz mais (de onde PRA ONDE) e espelha certo nos dois lados. Duas
fileiras dizendo nível ao mesmo tempo seria o desenho ruim que o usuário
apontou no print da torre ao sul.
```

<a id="alpha"></a>
## `alpha`

```
A torre em FOCO pulsa (2026-09-05, pedido do usuário: "quando passamos o
mouse em cima de alguma torre ou clicamos, faça a barra de tipo e nível
pulsar"). Em tempo REAL, igual aos selos de canto: o pulso não pode
congelar junto com o jogo numa pausa dramática, senão some justo quando o
jogador está parado olhando.
```

<a id="level-color"></a>
## `_level_color`

```
Cor do número pelo nível. A tabela mora em RitualLevelPair.level_color
porque os DOIS desenhos que mostram nível — esta fileira e o par "1 -> 2" da
torre em ritual — têm que concordar: o mesmo 2 não pode ser dourado aqui e
branco lá.
```

<a id="draw-pip"></a>
## `_draw_pip`

```
Losango, não círculo: círculo de 2px em pixel art vira um quadradinho
borrado. Mesmo desenho dos losangos da placa do herói (ver
hero_nameplate_layer._draw_flourish), pra as duas marcas de "quantos" do
jogo terem a mesma silhueta.

Dormente enquanto TowerBadgeTuning.level_as_number estiver ligado — o pip
por nível virou um dígito em 2026-09-05, com muitas torres em pé.
```

<a id="identity-icon"></a>
## `_identity_icon`

```
O ícone do selo. Por padrão o do ARQUÉTIPO (TowerStats.ARCHETYPE_ICONS) —
o MESMO PNG do botão do dock esquerdo que construiu aquela torre, que é o
laço que ele fecha: aperto este botão, nasce uma torre com este símbolo.
Ver TowerBadgeTuning.identity_use_archetype_icon pro porquê de não ser o
ícone da VARIANTE (que era o que estava aqui até 2026-09-05).

O emoji que ficava aqui antes disso tudo ("🛡") saiu junto: emoji na fonte
de fallback não combina com pixel art e muda de desenho conforme o sistema.

ARCHETYPE_ICONS é HERO-AGNÓSTICO de propósito (2026-09-05, pedido do
usuário: "deixar todos os botões de torres iguais para todos os heróis,
exatamente como na dock direita, padronizar"). O caminho por herói
(TowerStats.hero_button_icon) continua existindo pro dia em que a arte de
cada herói estiver completa — hoje ele fazia o mesmo arquétipo mudar de
símbolo conforme quem você escolheu, e nada no tabuleiro se reconhecia.
```

<a id="bloco-11"></a>
## `bloco-11`

```
A FORJA não tem ícone de arquétipo (2026-09-05). Ela é ancorada
internamente como "melee_base" por conveniência de geometria, mas não é
uma torre de PORRADA — mostrar o punho ali era informação errada, o mesmo
engano que TowerSystem._tower_info_line já corrigia no texto ("FORJA", e
não "PORRADA"). Sem ícone, o selo dela fica só com o número do nível: mais
estreito, e ainda sobra espaço pro selo de capturável logo acima.
```

<a id="value-pos"></a>
## `value_pos`

```
Baseline PROPORCIONAL à fonte, não o "+3,5" chumbado que existia aqui
(ele era o meio do dígito quando a fonte era 9; com ela em 16 o número
escorregava pra baixo do ícone). 0,38 devolve exatamente 3,4 no
tamanho antigo, então isto não move nada de quem não mexeu na fonte.
```

<a id="hold-pips"></a>
## `_hold_pips` / `_draw_hold_pips`

```
2026-09-14, com o JUNTAR (ver docs/notas/match__wave_hold.md). Os losangos
VERDES da leva guardada entram na MESMA placa da identidade, depois do nível e
depois de um vão maior (TUNING.hold_gap) pra ninguém ler "nível 4".

Placa própria estava fora de questão: o arquivo inteiro existe porque duas
coisas desenhavam centradas no mesmo ponto do pé da torre e se sobrepunham
(ver o cabeçalho). Uma terceira placa repetiria o bug.

A leitura é do TIME, não da torre: o JUNTAR é decisão do exército inteiro,
então todas as torres do dono mostram o mesmo número. É isso que faz o
oponente ler a ameaça olhando qualquer uma delas — inclusive as do lado dele
da tela.

CUIDADO: esta fileira mora numa camada que só redesenha quando a assinatura
muda (ver tower_static_badge_layer.gd). Os pips estão na assinatura; tirar de
lá faz a leva ser presa e solta sem ninguém ver.
```

