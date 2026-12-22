# Notas de `scripts/match/turn_zero/turn_zero_lane_dim.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
turn_zero_lane_dim.gd — ESCURECE A LANE DE COMBATE durante o TURNO ZERO
(2026-09-05, pedido do usuário: "pra ficar mais intuitivo, vamos escurecer
as lanes de combate nesse turno, pra mostrar que é pra construir as torres
no local certo").

O PROBLEMA. Na preparação o jogador vê o campo inteiro aceso e clica em
qualquer lugar — mas só a ZONA DE CONSTRUÇÃO (as bordas, no mapa de lane
larga) aceita torre. Nada na tela dizia isso. Em vez de mais texto na faixa
de preparação, o TABULEIRO passa a dizer: o miolo por onde as tropas marcham
fica na sombra, e o que sobra aceso é exatamente onde se constrói.

COMO. Cada cena de terreno (res://scenes/terrenos/) tem UMA camada que é o
chão da lane de combate, pintada à mão pelo usuário e com nome próprio em
cada cena — "chao claro" no vampire, "chao_claro" no infernal, "chao baixo"
no slime, "chao_marrom" no orc_e_slime. Este módulo procura essa camada
pelo nome (ver LANE_LAYER_NAMES) dentro dos dois terrenos instanciados por
MapLayout e mexe só no `modulate` dela. Nada de overlay novo por cima do
mapa: escurecer o nó que já existe respeita a arte e volta ao normal
restaurando o valor que estava lá.

Terreno sem camada de nome conhecido (chao_mage, chao_futurista) simplesmente
não escurece — a abertura roda igual. É de propósito: a dica é um bônus, não
um pré-requisito.

QUEM CHAMA. TurnZeroSystem: apply() quando a abertura sobe, release() no
_finish (o "voltar ao normal quando o jogo começar"). A volta é em TWEEN pra
o campo ACENDER junto com a primeira batida em vez de piscar num frame.

Cores e tempo saem de TurnZeroTuning (prep_lane_dim_color /
prep_lane_dim_fade_seconds) — ajustáveis no Inspector, sem tocar aqui.
```

<a id="lane-layer-names"></a>
## `LANE_LAYER_NAMES`

```
Os nomes que a camada do chão de combate tem em cada cena de terreno. É uma
lista e não um caminho porque cada cena foi pintada em uma sessão diferente,
com o nó em um lugar diferente da árvore — a busca é recursiva por NOME.
Os nomes que a camada do chão de combate tem em cada cena de terreno. É uma
lista e não um caminho porque cada cena foi pintada em uma sessão diferente,
com o nó em um lugar diferente da árvore — a busca é recursiva por NOME.

2026-09-08: virou casamento por PREFIXO (ver _collect). O usuário passou a
sufixar as camadas com o papel que elas têm — "chao_claro_COMBATE",
"chao escuro_CONSTRUCAO" — pra não confundir na hora de pintar, e com
comparação exata a camada renomeada simplesmente parava de escurecer, sem
erro nenhum. Prefixo deixa o sufixo ser documentação livre.
```

<a id="terrain-nodes"></a>
## `TERRAIN_NODES`

```
Os nós que TerrainArena cria pro chão (ver terrain_arena.build). Os
"Avental" são a extensão espelhada de cada lado pra fora da borda: quase
sempre fora de cena, mas se a abertura afastar a câmera eles têm que
escurecer junto — chão do mesmo terreno com brilho diferente leria como
emenda. Os "Adorno*" entram na lista de propósito: se um dia o adorno de um
herói cair dentro da lane de combate, ele escurece junto com o chão.
Os "TerrenoHeroi*" são os nomes ANTIGOS (até 2026-09-08) — ficam por não
custarem nada e cobrirem uma cena2 salva com a árvore velha.
```

<a id="collect-lane-layers"></a>
## `collect_lane_layers`

```
A MESMA busca, aberta pra quem mais precisar da lane de combate (desde
2026-09-08 o BuildFocus escurece as mesmas camadas em toda fase de decisão
— ver scripts/rendering/build_focus.gd). Estática porque é só leitura da
árvore: quem chama não precisa de uma sombra própria pra achar o chão.
```
