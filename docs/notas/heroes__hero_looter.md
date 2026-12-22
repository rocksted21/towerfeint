# Notas de `scripts/heroes/hero_looter.gd`

<a id="cabecalho"></a>
## `cabecalho`

O SAQUE é o quarto item de SKINS > ULTIMATE e foi o que o usuário mais quis
quando as ideias foram pro papel: *"saque, adorei!"*.

O herói desce na faixa e **atravessa a linha inimiga sem brigar** — é assalto,
não avanço (mesmo contrato do MAESTRO em trânsito, ver
`heroes__hero_maestro.md#travessia`). Assim que o ultimate começa, o herói
rival arremessa o baú até o último grid da lane. O SAQUE tenta recolhê-lo ao
chegar lá; no núcleo, leva uma fatia do ouro e volta para casa com o baú. Entra
com o HP normal desde 2026-09-23 (era metade, `hp_mult` 0.5): o nível pela
virada (ver `heroes__hero_lane_unit.md#nivel-pela-virada`) já o segura cedo.

### A troca

| ganha | paga |
| --- | --- |
| uma fatia do cofre inimigo (a única forma de tirar ouro do outro no jogo) | **zero dano no núcleo** — o ultimate normal chega e cobra; este não |
| ninguém o segura no caminho | ele também não revida: toda torre da rota atira de graça nele, e morrer no caminho não traz nada |

<a id="chegada"></a>
## `check_arrival`

Por quadro, e só pro herói. Não pode ir pra varredura de 0,5 s: a chegada é o
clímax do item, e meio segundo encostado no núcleo sem nada acontecer lê como
travamento. `scores_on_core` devolve **false** pra ele, então o núcleo nunca
chega a levar dano — quem trata a chegada é esta função, antes disso.

Depois do roubo ele sai de campo pelo caminho de sempre (`_finish` com
"score"), e o herói volta andando pra base com a lógica normal
(`HeroMotion`/`HeroHomecoming`). O baú acompanha essa caminhada.

<a id="roubo"></a>
## `_rob`

Quantidade fixa com teto (`steal_max`): se o cofre tiver menos que esse valor,
o SAQUE leva apenas o saldo disponível. Cofre vazio devolve 0 e o status diz
isso — a viagem foi à toa, que é parte do risco.

O ouro sai de um lado e entra no outro na mesma função, com
`game.cue_gold_reel` nos dois times: as duas placas giram juntas, e é isso que
conta a história sem texto.

<a id="bau"></a>
## `spawn_chest` / o baú

**IMPROVISO COMBINADO** (2026-09-21). O certo seria um estado novo do herói no
PixelLab ("carregando o saco", `create_character_state`), mas são 4 visuais
por herói × 4 heróis = 16 estados, 20-40 generations cada = **320 a 640**, e o
ciclo tinha 231. O usuário decidiu: *"como não podemos fazer os sprites, vamos
improvisar: pegue algum dos baús que temos e coloque ele andando junto com o
herói"*.

Então o baú é uma peça visual: `hero_loot_chest.gd`, um nó com `_process` que
faz o arco do arremesso, pousa no último grid da lane e depois segue a posição de desenho do
SAQUE, balançando no passo. Tem **prazo de morte** (`chest_max_seconds`) além
do sumiço normal ao chegar em casa — regra 9 do CLAUDE.md. A folha é a mesma do Turno Zero
(`treasure-32x32-objects-and-icons-pixel-pack`), coluna/linha escolhidas no
`.tres` (linha 3 = baú cheio).

Quando os créditos derem, o estado do herói entra e este arquivo sai. Nada
mais muda.

<a id="tuning"></a>
## `tuning`

`res://tuning/hero_looter_tuning.tres`, carregado na primeira leitura em vez
de `preload` (ver `heroes__hero_maestro.md#tuning`).
