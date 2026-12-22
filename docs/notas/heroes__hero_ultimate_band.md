# Notas de `scripts/heroes/hero_ultimate_band.gd`

<a id="cabecalho"></a>
## `cabecalho`

O golpe deixou de cair na LANE inteira e passou a valer só numa das DUAS
faixas de marcha (ver `troops__march_band.md`).

Pedido do usuário 2026-09-18: *"quando clicar pra usar não usa de imediato e
escolhe uma lane só pra causar o efeito."*

É o recorte que faz o ultimate deixar de ser SAFE: metade do campo em vez do
campo todo.

**2026-09-29: a escolha VOLTOU pela carta** — um toque na lane, sem OK (ver
`ui__card_hand__card_lane_pick.md`). O histórico abaixo é da 1ª tentativa.

**A ESCOLHA pelo jogador (mira + OK) durou uma tarde e foi tirada no mesmo
dia** — *"tá muito complicado isso de escolher lane e ter que confirmar, vamos
tirar isso! Clico lá já ulta, ela aparece na lane que tem mais tropas inimigas
e pronto."* O RECORTE ficou; o que saiu foi a etapa de escolha. A camada
`scripts/ui/hero_ultimate_aim.gd` foi apagada.

A faixa vale pra TRÊS coisas, e é de propósito que seja a mesma:
1. quem leva golpe (`_targets_in_reach`),
2. quem fica preso (`_hold_the_line`),
3. onde o herói fica de tropa depois (`HeroLaneUnit.deploy`).

<a id="tolerancia"></a>
## `tolerance`

Meia-distância entre duas faixas vizinhas (`MarchBand.min_march_gap`). O que
sobra de cada lado da faixa escolhida ainda conta como "dentro dela".

Sem esta folga, a tropa que está desencostando (`TroopBandDodge`) escaparia
do golpe por 0,02 de altura de marcha — e pro jogador ela está claramente
ali. Piso de 0,05 pra faixa nunca virar uma linha de espessura zero.

<a id="faixa-ameacada"></a>
## `threat_band`

A faixa com MAIS TROPAS INIMIGAS.

Vale quando ninguém escolheu: IA, fila, botão antigo (09-29: o jogador escolhe
pela carta).

A CONTAGEM manda e o progresso só desempata. Até 2026-09-18 o progresso era o
peso principal, e uma tropa quase pontuando ganhava de três recém-nascidas —
deixava de ser "a lane com mais tropas", que é o que o jogador lê na tela.

**A contagem NÃO usa `contains`** (2026-09-18, tarde). `contains` é um RAIO de
tolerância em volta da altura da faixa (0,085 hoje), e as tropas não marcham na
altura da faixa: marcham nos SUB-TRILHOS, `north ± 0.1` e `south ± 0.1` (ver
`MarchBand._sub_lane`). Metade delas ficava a 0,1 do centro da própria faixa —
fora da tolerância — e não era contada por NINGUÉM. Com as duas contagens em
zero, o desempate entregava sempre `options[0]`, a faixa do NORTE: o herói
descia na faixa vazia enquanto o perigo estava na outra.

Quem conta agora é `MarchBand.nearest_band(wide_offset)`: de que METADE do campo
a tropa está mais perto. Toda tropa pertence a exatamente uma, sem buraco entre
elas. `contains` continua servindo pro RECORTE do golpe antigo (quem leva dano),
onde o raio é o que se quer.

<a id="do-toque"></a>
## `from_world_point`

Converte o ponto onde o dedo encostou na faixa mais perto. Trabalha em
ALTURA DE MARCHA (0..1 dentro do campo), não em fileira — é a altura que
manda na regra em todo o resto do sistema de tropas.
