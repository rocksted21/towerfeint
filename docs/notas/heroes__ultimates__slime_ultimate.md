# Notas de `scripts/heroes/ultimates/slime_ultimate.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
slime_ultimate.gd — "ERUPÇÃO ÁCIDA". Uma das 4 receitas de ultimate de herói
(registro em scripts/data/hero_ultimates.gd, contrato documentado em
scripts/heroes/hero_ultimate_system.gd).

O usuário detalhou Orc e Infernal e pediu "algo à altura" pros outros dois
(2026-08-31). A ASSINATURA escolhida pro Slime, e o que a separa das outras
três (a queixa da 1ª versão era "slime, mesma coisa que o orc" — e era
mesmo: a receita antiga não instanciava NENHUM efeito, só aplicava status,
então o que aparecia na tela era o herói socando o ar):
 - ele é o único que deixa RASTRO: cada célula por onde passa vira poça
   ácida, e as poças ficam lá depois que o golpe acaba. No fim a lane
   inteira que ele atravessou está coberta;
 - é o mais RÁPIDO e o mais FRACO por golpe (6 golpes de 3, contra 5 de 5
   do Orc): o estrago dele não é o número, é o que sobra grudado — CORROÍDO
   (o ataque do pelotão desmoronando, empilha até 4x) e GRUDADO (metade da
   velocidade). O que passar vivo pela erupção sai manco e sem dente;
 - não empurra ninguém (o Orc empurra) e não queima nada (o Infernal
   queima): ele DERRETE no lugar.

Sem arte nova: a poça/borda/pingos que os projéteis de gosma já deixam, os
espinhos de cristal e a bomba do exército Slime. As bolhas ácidas e a
gosma no CORPO de quem levou aparecem sozinhas quando o status é aplicado —
quem liga isso é o sistema de status em troop_visuals.gd, não este arquivo.
```

<a id="plant-count"></a>
## `PLANT_COUNT`

```
─────────── O PASSEIO E O ESTOURO (2026-09-07) ───────────
A intro da música dela tem QUATRO segundos — o dobro das outras três. Segurar
a tela parada esse tempo todo seria um teste de paciência, então o cartão
fecha em 2,11s e os dois segundos que sobram viram JOGO. O desenho é do
usuário, e resolve de uma vez o "ele está bem sem identidade":

  "veja que o atk dela não é um ataque, é ela simplesmente andando de um
   jeito fofo... quem sabe nesses 2 segundos fazemos ela andando pelo campo
   e jogando alguns slimes explosivos, que ficam em standby, e quando entrar
   a batida forte da música eles estourarem (não todos no mesmo frame, para
   não sobrecarregar o CPU)".

É a única das quatro receitas em que o herói FAZ ALGUMA COISA antes do
primeiro golpe — e é o que ela tinha pra ser: as outras três batem, ela
PREPARA. A animação de "ataque" dela é um andar bobo; agora o andar é o
golpe, e a pancada é o campo inteiro subindo junto na batida.

Quantas gosmas ela larga no caminho. Uma por tempo da música (ver
PLANT_INTERVAL) — quatro tempos é exatamente o que sobra entre o fim do
cartão e o downbeat.
```

<a id="plant-slots"></a>
## `PLANT_SLOTS`

```
ONDE cada uma cai: [coluna, fileira] à frente dela. Ela ARREMESSA em vez de
largar no pé — a 1ª versão plantava na posição exata dela e, como o motor só
a faz andar quando tem inimigo à frente (ver HeroUltimateSystem._advance),
rodei o jogo e vi as quatro empilhadas no mesmo ponto. Arremessando, o
espalhamento é garantido, e "jogando alguns slimes explosivos" é exatamente
o que o usuário descreveu.

As fileiras alternam pelos dois lados da faixa pelo mesmo motivo dos caixões
da Velara: a lane tem 4 fileiras de largura, e quatro bombas em linha reta
deixam o caminho por cima e por baixo aberto.
```

<a id="chain-stagger"></a>
## `CHAIN_STAGGER`

```
O ESTOURO EM CADEIA: uma bomba a cada 80ms, não as quatro no mesmo quadro
(pedido explícito do usuário — quatro estouros grandes num frame só é pico de
CPU garantido). E de quebra é melhor assim: cadeia lê como "pá-pá-pá-pá",
quatro ao mesmo tempo leem como um "pum" só.
```

<a id="pool-size"></a>
## `POOL_SIZE`

```
TAMANHO dos efeitos (2026-08-31, pedido do usuário: "as gosmas acho q
deveriam ser maiores, aumente em 3x"). A poça do rastro é a que mais cresce:
ela é o que fica na tela depois do golpe, e a 1x virava um pingo perdido no
meio do tabuleiro. O estouro em cima do inimigo cresce menos — a 3x ele
cobria o corpo de quem está apanhando.
```

<a id="on-charge"></a>
## `on_charge`

```
A CARGA — chamada no instante em que a cena abre, com o mundo AINDA PARADO
(ver HeroUltimateSystem._begin). É a parte dela que nenhuma outra receita
tem: enquanto o cartão está na tela e depois dele, ela atravessa a lane
arremessando gosma, sendo a única coisa que se mexe num mundo congelado.

Os relógios aqui são SceneTreeTimer, que continuam correndo durante o
congelamento dramático (ele para o _process da partida, não a árvore) — é o
mesmo motivo de a encenação da câmera funcionar ali.
```

<a id="bloco-7"></a>
## `bloco-7`

```
ignore_time_scale (4º argumento): o congelamento da cena é medido em
tempo de PAREDE e o 1x/3x do jogador mexe em Engine.time_scale — sem
isto, no 3x ela plantaria as quatro em um terço do tempo e a cadeia
não cairia mais na batida.
```

<a id="plant-walk"></a>
## `_plant_walk`

```
Uma gosma por tempo da música, na posição em que ela ESTIVER naquele
instante — como o motor a faz deslizar pela lane enquanto isso (ver
HeroUltimateSystem._advance), as quatro saem espalhadas pelo caminho dela
sem ninguém precisar escolher onde.

Guardadas em coordenada de GRID (coluna/fileira), não em pixel: é assim que
o estouro consegue perguntar quem está por perto sem converter nada.
```

<a id="step-forward"></a>
## `_step_forward`

```
Uma gosma ARREMESSADA pra frente, no arco que o golpe dela já usa (ver
slime_acid_bomb.gd — a mesma bola da Catapulta, com luz de trajeto). Onde ela
pousa vira poça: é a gosma em ESPERA, e é de lá que o estouro vai nascer na
batida.
UM PASSO PRA FRENTE, do jeito que o motor anda com ela em campo aberto (ver
HeroUltimateSystem._advance): coluna contínua, célula arredondada e a
posição "oficial" do herói junto — o resto do jogo lê dessa célula.
Presa no meio-campo pelo mesmo teto de sempre (MAX_STRIKE_COLUMN): o passeio
é dentro da própria metade, o golpe dela é defensivo.
```

<a id="bloco-10"></a>
## `bloco-10`

```
SEM A BOMBA AVULSA de golpes alternados (2026-09-07, pedido do usuário:
"remova os projéteis antigos que ele soltava, vamos deixar ele
arremessando apenas os slimezinhos"). Aquela bomba nasceu quando o golpe
dela não tinha ideia própria; agora tem, e são as gosmas da carga — um
segundo tipo de projétil por cima só embaralhava a leitura.
```

<a id="splat"></a>
## `_splat`

```
O respingo tem dois campos que precisam entrar ANTES do add_child: o
_ready dele é quem lê tint/impact_scale pra pintar e redimensionar os
emissores (ver impacto_slime.gd — a mesma armadilha que fazia metade do
respingo nascer no canto do mapa). spawn_ex() faz essa ordem certa e de
quebra registra o efeito pro cliente (ver hero_ultimate_fx.gd) — o "tint"
aqui é uma PROPRIEDADE da cena (ver impacto_slime.gd), sem relação com o
parâmetro `apply_color` de spawn()/spawn_ex() (esse chama `.apply()`/
`.modulate` DEPOIS do add_child, pro anel de choque; o respingo não tem
esse método, por isso "tint" vai por dentro de `props`).
```
