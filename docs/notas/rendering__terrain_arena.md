# Notas de `scripts/rendering/terrain_arena.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
terrain_arena.gd — monta o CHÃO da partida (2026-09-08). Saiu de
map_layout.gd (_apply_hero_terrain_skins), que continua sendo quem chama.

─── O QUE MUDOU ───
Antes: cada herói trazia a cena de terreno DELE pra própria metade. Os
biomas não conversam (cemitério cinza x campina verde) e o resultado é uma
reta no meio da tela — "parece que a tela está dividida", relato do usuário
com print, 2026-09-08.

Agora, cada cena de terreno é lida como DUAS coisas:
  CHÃO  — todo TileMapLayer que não é adorno. Vira a ARENA: uma cena só,
          instanciada nos dois lados (a da direita espelhada). Não existe
          emenda entre biomas porque só existe um bioma.
  ADORNO — os nós "Adornos_*" (tumbas, ossos, esqueleto) e os props/velas.
          Continuam POR HERÓI, cada um só na metade do dono. É o que mantém
          a identidade: o vampiro joga no pântano do slime e a metade dele
          tem cemitério.

Ou seja: nada do que o usuário pintou muda de arquivo, só de papel. A mesma
cena chao_vampire.tscn serve de arena numa partida e de adorno na outra.

─── COMO FICA A ÁRVORE ───
  ArenaBlue / ArenaRed              (cópia da cena da arena, só o chão)
  ArenaBlueAvental / ArenaRedAvental (o avental de sempre, ver _spawn_apron)
  AdornoBlue / AdornoRed            (cópia da cena do herói, só o adorno)

O AVENTAL (a cópia espelhada na borda de fora, pra o mapa não terminar em
buraco preto quando a câmera afasta) continua existindo e continua sendo só
chão — o caso inteiro está documentado em map_layout._spawn_terrain_apron,
que este arquivo substitui.
```

<a id="arena-hero-id"></a>
## `_arena_hero_id`

```
Qual bioma vira a arena. Sempre um dos DOIS heróis em jogo — nunca um
terceiro, senão o campo não teria nada a ver com quem está lá.

O sorteio é DETERMINÍSTICO a partir do par de heróis, e não `randi()`, por
causa do online: as duas máquinas rodam este mesmo código sem trocar recado
nenhum e precisam cair no mesmo bioma. `randi()` local daria arenas
diferentes nos dois lados — exatamente o bug que a música já teve (ver
NetManager.music_received, "a trilha era sorteada localmente em CADA
máquina"). Ordenar o par antes do hash é o que faz azul e vermelho, que
enxergam player/ai trocados, chegarem na mesma resposta.
```

<a id="blue-hero-id"></a>
## `_blue_hero_id`

```
Herói do time AZUL, visto de QUALQUER uma das duas máquinas. O cliente de
uma sala online é o vermelho: pra ele `player_hero` é o próprio herói e
`ai_hero` é o do host — ou seja, invertido em relação ao host. Sem esta
troca, os dois lados da mesma partida pintariam arenas diferentes.
```

<a id="spawn-apron"></a>
## `_spawn_apron`

```
AVENTAL: uma segunda cópia do MESMO chão, espelhada na borda de fora, só pra
o mapa não terminar em buraco preto quando a câmera afasta.

Cada cena de chão tem 15 tiles de 16px = 240px pintados, e as duas juntas
cobrem exatamente -64..416 — que é EXATAMENTE o que a câmera de repouso
enquadra (zoom 2 num viewport de 960 = 480px de mundo, centrados em 176).
Quando a faixa de virada abre, a câmera vai pra zoom 1.6 (ver
ComebackLaneTuning.opened_camera_zoom) e passa a enquadrar 600px: sobram
~60px sem chão de cada lado.

Não dá pra só empurrar o chão 2 grids pra fora: os 240px de cada lado
terminam EXATAMENTE no meio do tabuleiro, então empurrar tapa a borda e abre
buraco NO MEIO, que é onde o jogo acontece. Então em vez de mover, se
ESTENDE: a mesma cena, espelhada em torno da própria borda externa.
Espelhar (e não repetir) é o que garante que o encaixe seja invisível — o
tile que encosta na costura é ele mesmo do outro lado.

Adorno NÃO vem junto: tumba duplicada em espelho na beirada leria como bug,
e PointLight2D repetida é custo por nada num pedaço de mapa que quase sempre
está fora de cena.
```

<a id="strip"></a>
## `_strip`

```
Deixa na cópia só a metade que interessa. `keep_adorno` true guarda o
adorno e esvazia o chão; false faz o contrário.

Camada de chão numa cópia de ADORNO é ESVAZIADA (clear()), não escondida:
os "Adornos_*" moram DENTRO da árvore do chão em algumas cenas, e esconder
o pai apagaria o filho junto. Limpar os tiles deixa o nó vivo servindo só de
cabide pro adorno.
```

<a id="parent"></a>
## `parent`

```
Prop do herói numa cópia de CHÃO some de vez em vez de ficar
invisível: PointLight2D acesa custa por quadro mesmo escondida.
remove_child ANTES do free porque com queue_free o nó ainda
entraria na árvore por um quadro (a vela acenderia e apagaria).
```

<a id="place"></a>
## `_place`

```
As cenas de terreno nasceram 1 grid abaixo do tabuleiro e o usuário estendeu
cada uma em +2 tiles de 16px (= 1 CELL) à direita. A borda ÚTIL do chão cai
exatamente no meio do tabuleiro: o lado esquerdo termina lá, o direito
(espelhado) começa lá.
```

<a id="confronto-espelhado"></a>
## `_confronto_espelhado` / `_flip_adornos_vertical`

```
2026-09-09, pedido do usuário: "quando cair o mesmo herói contra o mesmo
herói, troca os Adornos_fixos e Adornos_sair do sul pro norte, pra não
ficar igualzinho". Em partida-espelho o _place sozinho produz um decalque
perfeito do outro lado e o campo perde a graça.

CADA CAMADA VIRA COM ELA MESMA ("um com um, outro com outro"):
Adornos_fixos vermelho reflete o Adornos_fixos dele, Adornos_sair reflete o
Adornos_sair dele. As duas camadas NÃO trocam de conteúdo entre si — a
_sair é a que a torre esmaga (ver TerrainAdornoSair) e misturar as duas
mudaria regra de jogo, não só arte.

O QUE SE MOVE É A CÉLULA, NÃO A ARTE. scale.y = -1 no nó seria uma linha só
e deixaria toda tumba de cabeça pra baixo; então o código lê get_used_cells,
reflete cada posição em torno do meio do campo (ROWS*CELL/2) e reescreve.
O ida-e-volta é por to_global/map_to_local justamente porque as camadas de
adorno têm position própria fora da grade (Adornos_fixos nasce em y=49) —
fazer a conta em coordenada de tile erraria por alguns pixels.

Roda DEPOIS do _place: to_global precisa do nó já na árvore.
Desliga em vira_adorno_no_confronto_igual (terrain_arena_tuning.tres).
```

<a id="velas-sao-adorno"></a>
## velas dentro de `Adornos_*`

```
2026-09-09. Houve uma tentativa de dar às velas um sistema PRÓPRIO de
coordenada (um _anchor_props que reancorava os props do herói em coordenada
de tabuleiro, porque a cena de terreno nasce 2 células à esquerda). Foi
removido no mesmo dia: o usuário tinha posto as velas DENTRO do
Adornos_fixos, e a resposta certa era "elas são adorno" — nada de categoria
paralela.

REGRA: vela/tocha é filha da camada de adorno e segue a camada. Mesma
coordenada dos tiles que estão do lado dela no editor, mesmo espelho, mesma
metade. Não existe conta pra fazer.

A única coisa que o código faz por elas é no confronto espelhado: quando o
Adornos_* vermelho vira sul<->norte, as velas de dentro viram junto
(_flip_node_vertical). Sem isso o tile ia pro norte e a chama ficava no sul.
nos_prop_do_heroi continua existindo só pro _strip — é o que decide que a
vela é arte do HERÓI (vai na cópia de adorno) e não do chão.
```

```
2026-09-09, parte 2 — ONDE a vela pode ficar. O adorno azul nasce em
x = -2 células (-64) e o vermelho espelhado em x = (COLS+2)*CELL (416), então
para um filho em coordenada de cena `local`:

    mundo azul     = local - 64
    mundo vermelho = 416 - local

O campo vai de 0 a 352 e a metade do herói é 0..176 (azul) / 176..352
(vermelho). As duas contas dão a MESMA faixa: **local x de 64 a 240**. Fora
dela a vela existe, gasta luz e não aparece pra ninguém — era o caso de duas
das oito velas do chao_infernal (local x = 16 -> mundo -48).

Cuidado com o nó-pai: no chao_vampire as velas moram num `Velas` que já tem
position (-176, 47), e aí a faixa do FILHO vira 240..416.

Ficaram 6 por chão (3 por fileira, mundo x 8/80/152), nas fileiras de cima e
de baixo — a do meio é a lane, vela ali fica embaixo de tropa.
```

<a id="quadrante-de-render"></a>
## `quadrante_de_render` (o retângulo pálido perto do núcleo)

```
2026-09-09. O usuário via um RETÂNGULO pálido em volta do núcleo azul e
achava que era culpa de dois tiles do Adornos_fixos (apagar o nó fazia
sumir). Era luz, mas não do jeito que parecia: o renderizador 2D do Godot
aceita no máximo **16 luzes por ITEM desenhado**. Passou disso, ele não
avisa — simplesmente larga luz fora. A que sobrou de fora era a luz de
AMBIENTE (MIX), e sem ela aquele item desenha o terreno cru: pálido,
lavado, sem o banho de cor. O formato é retangular porque o item de um
TileMapLayer é o QUADRANTE de render, e `rendering_quadrant_size` vinha no
padrão 16 tiles = 256px.

Por isso apagar as velas "consertava": tirava 6 luzes e o quadrante voltava
pra dentro do teto. Não era o tile.

Pior caso medido (bancada tools/LightShot.tscn, modo=contar):

    quadrante   rig de ambiente atual (8 luzes)   rig pela metade (4)
    256px                20  (estoura)                    16
    128px                16  (no limite)                  12
     64px                12                                8

Ficou em 4 tiles (64px) — 4 vagas de folga. É a razão de existir do knob:
se um dia a contagem de draw call incomodar no celular, subir pra 8 é
seguro DESDE QUE o AmbienteRig caia pra 1 coluna por lado
(tuning/ambient_rig_tuning.tres), senão volta pro limite.

As luzes de tropa/tiro/status já são POOL de tamanho fixo
(troop_body_light_pool_size, status_light_pool_size...), então 20 tropas em
campo NÃO viram 20 luzes — esse lado já estava resolvido.
```
