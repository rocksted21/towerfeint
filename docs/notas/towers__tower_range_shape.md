# Notas de `scripts/towers/tower_range_shape.gd` e `tower_range_shape_tuning.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
O ANEL de alcance, criado em 2026-09-11.

O QUE TINHA ANTES
Toda torre media um QUADRADO CHEIO em volta do corpo: N grids pra todo lado,
com N vindo de TOWER_RANGE_CELLS (2 pra base, 1 pra elite, 2 pra especial e 4
pra alcance).
Os quatro arquétipos faziam a MESMA forma, só com raio diferente — era a
queixa do usuário ("de uma torre base pra uma elite: nenhuma diferença; pra
alcance, nenhuma; pra especial, nenhuma").

A GRAMÁTICA NOVA
Alcance continua sendo RAIO (o usuário foi explícito: "2 grids DE RANGE, não
uma fileirinha") — o que muda é que cada arquétipo pega só uma FATIA dos
anéis, e quem começa longe fica CEGO no miolo:

  BASE      anéis 1-3   tudo até 3 grids. A régua: sem ponto cego.
  ELITE     COLUNA      7 grids de largura FIXOS; a profundidade é que cresce
                        com o nível (ver "ELITE virou COLUNA QUE AVANÇA").
                        Sem ponto cego, e acerta todos os alvos da janela.
  ESPECIAL  anéis 2-3   cega no 1: se chegou no pé dela, é indefesa.
  ALCANCE   anéis 3-4   cega no 1 e no 2: sozinha ela morre.

O ponto cego é o que obriga a compor torre — nenhuma cobre tudo.
O anel é do ARQUÉTIPO e é igual pros 4 heróis. O herói muda cor, textura e
verbo, nunca o raio.

ONDE MORA O QUÊ
- tower_range_shape_tuning.gd + tuning/tower_range_shape_tuning.tres: os
  raios `near`/`far` de cada arquétipo.
- tower_range_shape.gd: rect_for (o quadrado de FORA), hole_for (o buraco do
  meio) e reaches (dentro do de fora E fora do buraco).
- tower_geometry: só o footprint e o repasse.

CUIDADO AO MEXER
`rect_for` sozinho NÃO tem o buraco — ele é o gatilho grosso. Quem quer o anel
de verdade chama `reaches`, e é ele que _tower_reaches e _tower_range_cells
usam.

Quem ainda usa o rect cru, e por quê:
- a Névoa (vampiro, melee_especial): elite tem near == 1, então `hole_for`
  devolve vazio e rect e anel são a MESMA coisa. Inofensivo — mas repare que
  desde 2026-09-18 esse rect FUNDA com o nível, então a Névoa acompanha.

A Entrada da Caverna (orc) saiu desta lista em 2026-09-11. Ela era "especial"
medindo o quadrado inteiro, então agarrava tropa colada na boca — justamente
o ponto cego que o arquétipo dela promete. Hoje _orc_cave_pull_one chama
core._tower_reaches direto e _orc_cave_trigger_rect deixou de existir.
O Olho do Beholder nunca chegou a depender do rect no caminho de jogo: scan e
resolução do feixe sempre chamaram _tower_reaches.
```


<a id="far-for"></a>
## `far_for` e `level_bonus` — O NÍVEL ALARGA O ANEL PROS LADOS

```
VALE PRA BASE, ESPECIAL E ALCANCE. A ELITE é a exceção: nela
o nível empurra a coluna PRA FRENTE (eixo y) e a largura nunca muda — ver a
seção "ELITE virou COLUNA QUE AVANÇA" no fim do arquivo.

2026-09-16 (CORREÇÃO do 09-15). Pedido do usuário: o alcance escala com o
nível SÓ PARA OS LADOS — esquerda/direita na tela. NUNCA pra cima ou pra baixo.
A versão de 09-15 pôs o bônus no eixo y (entre fileiras) e a torre crescia
pra cima/baixo, exatamente o que não era pra fazer.

A REGRA
- eixo x (esquerda/direita na tela): far + bônus do nível
- eixo y (cima/baixo na tela): far, fixo, em qualquer nível
- `near` (ponto cego) NÃO muda

Antes dos bônus de nível, todos os arquétipos receberam +1 grid de raio
lateral na base (a Elite também). A partir daí:

  nível 2   +1 grid pra cada lado
  nível 3   +2 grids pra cada lado (total, não acumula com o 2)
  nível 4   igual ao 3 (só a Forja capturada chega lá)

Pros três arquétipos acima não existe knob de bônus vertical, de propósito. O
único bônus vertical do arquivo é o da elite (`elite_lv*_bonus_depth`).

OVERLAY LARANJA
As células que a torre ganhou por nível (alcance no nível atual que ela não
tinha no nível 1) pintam mais forte, e a coluna mais de fora de cada lado
leva uma setinha apontando pra fora — o jogador vê que o upgrade abriu pros
lados. Ver render_field._paint_range_cells.

CUIDADO AO MEXER
`hole_for` não recebe nível de propósito. Se um dia o buraco crescer junto, a
torre de alcance nível 3 fica cega numa faixa larga demais.
```

<a id="level-bonus"></a>
## `level_bonus`

```
Três números (lv2/lv3/lv4 _bonus_sides), ABSOLUTOS por nível: `lv3_bonus_sides`
já é o total do nível 3. Retorna Vector2i(sides, 0) — o y é sempre 0.
```


<a id="elite-coluna"></a>
## ELITE virou COLUNA QUE AVANÇA (2026-09-18)

```
Queixa dele: "essa torre muitas vezes fazendo nada". Geometria da cena2:
construção nas fileiras 0/1 e 6/7, marcha nas fileiras 2-5. Toda torre reserva
as DUAS fileiras da zona (footprint 1x2), então a elite com vertical 1
alcançava exatamente UMA fileira de marcha — enquanto a base, com raio 2 pra
todo lado, pegava DUAS e ainda alargava pros lados no upgrade. A elite era uma
base pior: mesma largura, menos profundidade, zero bônus de nível.

A REGRA NOVA
- elite_ring_far_sides = 3, FIXO. A largura da elite nunca cresce.
- 2026-09-21: o default no .gd estava em 1 de novo (a elite pegava UMA fileira
  de marcha e ficava parada). Voltou pra 2 — pedido dele.
- elite_ring_far_vertical = 2 no nível 1: começa igual à base. CUIDADO: o .tres
  ficou em 5 no dia da mudança e a torre nascia já no alcance máximo, sem nada
  pra ganhar no upgrade (corrigido pra 2 em 2026-09-18). Esse número é o nível
  1, não o teto — o teto sai do elite_depth_bonus.
- o bônus de nível da elite vai no eixo Y (elite_depth_bonus, exceção ao resto
  do arquivo): +1 no nível 2, +2 no 3/4 -> 2, 3 e 4 fileiras de marcha. O
  campo inteiro só no nível 3.

A leitura: base = LARGA e RASA, alarga pros lados; elite = ESTREITA e FUNDA,
avança campo adentro. A setinha laranja do overlay acompanha — para a elite ela
aponta pra cima/baixo (render_field._draw_level_side_arrows(vertical)).

OVERPOWER, o que olhar
DPS não mudou: elite 5/1,4s contra base 4/1,0s (nv1) e 11/1,4s contra 8/1,0s
(nv3) — um alvo por tiro (elite_shots = 1). O que cresceu é o TEMPO EM QUE ELA
ATIRA, que era o problema. Se ficar forte demais, o knob é elite_cooldown em
tower_baseline_tuning, não o alcance.
```
