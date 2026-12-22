# Notas de `scripts/troops/troop_level_tuning.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
A escada de nível da tropa saiu de TROOP_LEVEL_STATS (const em
troop_registry.gd) e virou Resource em 2026-09-09, junto com o buff de nv2/nv3
descrito abaixo. Motivo: é o knob que mais foi mexido no jogo inteiro e ele
vivia enterrado numa tabela de dado puro.

troop_registry.gd continua expondo `TROOP_LEVEL_STATS` — agora é um
`static var` que chama LEVEL_TUNING.level_stats(). Nada do lado consumidor
(troop_numbers._troop_level_stats, troop_spawn._make_troop,
projectile_imp_rojao) mudou.
```

<a id="pontos-e-nao-multiplicador"></a>
## `pontos, não multiplicador`

```
PRIMEIRA VERSÃO (2026-09-09, manhã) expunha hp_mult e attack_bonus crus no
Inspector — 2.0x de vida, +6 de ataque. O usuário mandou tirar na hora, e
tinha razão: "como é que eu vou adivinhar a vida base dele?". Multiplicador
só é legível pra quem já sabe o stat base de cor, e são 30+ tropas com vidas
base diferentes (7, 9, 12, 13, 25...).

Agora os quatro campos são PONTOS, do jeito que aparecem na tela: nv2 = 14 de
vida, 7 de ataque. A régua é a TROPA COMUM (Esqueleto/Espadachim, 7 de vida e
1 de ataque), e a conversão pra escada global mora em _hp_mult/_attack_bonus:
a vida vira multiplicador (14/7 = 2.0x) e o ataque vira soma (7-1 = +6). O
Dictionary que sai de level_stats() é idêntico ao de antes.

Por que a escada continua sendo UMA proporção e não uma tabela por tropa: o
nível é uma escada só — quem muda entre as tropas é o stat base (TROOP_TYPES,
troop_registry.gd). Um nv2 que desse 14 de vida pra TODA tropa achataria o
Gnoll de Pedra (25 base) no mesmo lugar do Esqueleto.

Vida e ataque MULTIPLICAM os dois (ver #ataque-multiplica).
```

<a id="nivel-1"></a>
## `nível 1 (os dois campos só-leitura no topo)`

```
Pedido do usuário no mesmo dia: "coloca os de nível 1 lá tb pra eu ter uma
noção do que to mexendo". Ele não é editável e nunca vai ser — o nível 1 NÃO é
um valor desta escada, é o stat base da tropa, que mora em TROOP_TYPES
(troop_registry.gd) e é diferente em cada uma. Os dois campos mostram a tropa
comum (7 de vida, 1 de ataque), que é contra quem os níveis 2 e 3 são
digitados. Quem quiser o resto lê a prévia logo abaixo.
```

<a id="ataque-multiplica"></a>
## `ataque multiplica (não soma)`

```
2026-09-09, decisão do usuário. Ele olhou a escada somada e perguntou: "então
eles vão bater tudo igual? não vamos ter diferenças". Estava certo — com uma
soma única, no nível 3 o Esqueleto batia 14 e o Gnoll de Pedra 16. A vida
mantinha a identidade (28 contra 100), o ataque apagava.

Escolhida a PROPORÇÃO: o ataque multiplica pelo mesmo fator que sai da tropa
comum. Com 1 → 7 → 14, o fator é 1x/7x/14x, e cada tropa continua sendo ela
mesma no topo:

  Esqueleto:        nv1 7 vida/1 atk    nv2 14/7    nv3 28/14
  Orc Recruta:      nv1 12/1            nv2 24/7    nv3 48/14
  Beholder Arcano:  nv1 13/2            nv2 26/14   nv3 52/28
  Gnoll de Pedra:   nv1 25/3            nv2 50/21   nv3 100/42

O preço disso, e é ALTO, está na última linha: uma especial de ataque base 3
chega a 42 no nível 3 — mata qualquer coisa do jogo em um golpe, e o Gnoll de
Pedra ainda tem splash. Se o nível 3 virar "quem chegou lá ganhou", o freio é
BAIXAR o ataque de nv3 no Inspector (o campo é a tropa comum: 14 → 10 já leva
o Gnoll de Pedra de 42 pra 30), não voltar pra soma.

A chave do Dictionary mudou junto: "attack_bonus" (somado) virou
"attack_mult". Quem lê é TroopNumbers._troop_attack, e só ele.

VOLTA ATRÁS NO MESMO DIA (2026-09-09, tarde). O preço avisado dois parágrafos
acima cobrou: o usuário olhou a especial do Orc e disse "ataques
desproporcional... o dano base de nv1 tá 3 e sobe pra 21". Multiplicar fazia o
ataque BASE virar multiplicador do salto, então a tropa cara subia o salto
inteiro de novo a cada ponto que ela tinha de vantagem.

Os dois jeitos viraram um botão em vez de uma escolha morta: `escala_do_ataque`
no Inspector, PONTOS (padrão) ou MULTIPLICA. PONTOS soma o ACRÉSCIMO da tropa
comum (+6 no nv2, +13 no nv3) em cima do ataque base — na tropa de ataque 1 sai
IDÊNTICO ao que multiplicar dava (1/7/14, não muda nada), e só as de ataque 2 e
3 desincham:

  Esqueleto:        nv1 7/1     nv2 14/7    nv3 28/14   (igual)
  Orc Recruta:      nv1 12/1    nv2 24/7    nv3 48/14   (igual)
  Beholder Arcano:  nv1 13/2    nv2 26/8    nv3 52/15   (era 14 e 28)
  Gnoll de Pedra:   nv1 25/3    nv2 50/9    nv3 100/16  (era 21 e 42)

Onda Gama e Pedregulho não têm número próprio: saem do ataque, então caíram
junto (Onda Gama nv3 4,8 de respingo por crista; Pedregulho nv3 10,7 central e
5,3 de respingo). O "eles vão bater tudo igual?" continua respondido pela VIDA,
que segue multiplicando (28 contra 100 no nv3), e pelas skills.

O Dictionary devolve as DUAS chaves agora — "attack_mult" e "attack_bonus" —
e só uma delas sai diferente de neutro, conforme o modo. Quem lê continua sendo
TroopNumbers._troop_attack, e só ele.
```

<a id="previa"></a>
## `previa`

```
Campo de texto read-only no fim do Inspector, atualizado por @tool a cada
mudança nos quatro campos. Mostra quatro tropas-régua (a comum, a de vida
alta, a de alcance e a de ataque alto) com a conta já feita nos três níveis —
é a resposta permanente pro "como eu adivinho a base dele". Com os valores de
hoje:

  Esqueleto:        nv1 7/1     nv2 14/7    nv3 28/14
  Orc Recruta:      nv1 12/1    nv2 24/7    nv3 48/14
  Beholder Arcano:  nv1 13/2    nv2 26/8    nv3 52/15
  Gnoll de Pedra:   nv1 25/3    nv2 50/9    nv3 100/16

_build_preview usa `load` em runtime, NÃO preload: troop_registry.gd faz
preload deste .tres, então um preload de volta fecharia ciclo em tempo de
parse.
```

<a id="nivel-2"></a>
<a id="nivel-3"></a>
## `os números`

```
BUFF DE 2026-09-09, resposta direta ao nerf da leva. Desde que
TOWER_PULSE_BATCH virou {1:[1], 2:[2], 3:[3]} — UMA tropa por batida, do
próprio nível da torre, pra parar o mar de corpos que sobrecarregava tela e
processamento — o nível deixou de comprar QUANTIDADE. Ele é a única coisa que
o upgrade compra, então precisa ser a única coisa que decide a briga.

Valores antigos → novos, na tropa comum (base 7 de vida, 1 de ataque):
  nv2: 14 de vida / 4 de ataque  →  14 de vida / 7 de ataque
  nv3: 21 de vida / 7 de ataque  →  28 de vida / 14 de ataque

A régua é a mesma da nota antiga (data__troop_registry.md#troop-level-stats):
"terreno só se compra matando mais rápido; vida nenhuma compra". Cada nível
MATA O DE BAIXO EM UM GOLPE, porque tropa engajada não avança (ver
TroopCombat._troop_is_blocked) — quem gasta dois golpes por corpo fica parado
no meio a partida inteira, que era exatamente a queixa.

Na tropa comum (base 7 de vida, 1 de ataque):
  nv1: 7 de vida, 1 de ataque
  nv2: 14 de vida, 7 de ataque  → mata o nv1 em 1 golpe
  nv3: 28 de vida, 14 de ataque → mata o nv2 em 1 golpe, o nv3 em 2

A vida do nv3 subiu de 3.0x pra 4.0x junto porque com um corpo só por batida
ele não tem mais fileira atrás pra absorver: se ele cair, a torre fica 7s sem
frente nenhuma. Vida aqui não é pra ganhar terreno, é pra o nv3 sobreviver ao
intervalo entre as batidas.

O ataque continua SOMADO, não multiplicado (Gnoll de Pedra e Lich, de ataque
base 3, ganham menos em proporção de propósito — já nascem fortes).
```

<a id="nivel-4"></a>
## nível 4 (2026-09-18)

Não existe tropa NASCIDA no nível 4. Ele é o degrau do HERÓI quando o ultimate
o coloca na faixa como unidade de combate (ver
`heroes__hero_lane_unit.md`), a pedido do usuário: *"faça com que seja uma
unidade melee base só que nível 4"*.

Defaults seguindo as duas escadas que já existiam — vida dobra (7, 14, 28,
**56**) e ataque sobe de 7 em 7 (1, 7, 14, **21**).

A ARTE não tem nível 4. Todo lugar que desenha continua travando em 3
(`render_troops`, `tower_combat`, `skeleton_reanimate`, `slime_*`), e isso é
correto: o herói nem usa corpo de tropa, quem desenha ele é a `HeroLayer`.

Os dois clamps que precisaram abrir pra 1..4 estão em `troop_spawn.gd`
(a vida em `_make_troop` e o `visual_level` gravado no Dictionary). Os outros
são de arte e ficam como estão.
