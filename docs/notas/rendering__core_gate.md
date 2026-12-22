# Notas de `scripts/rendering/core_gate.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
core_gate.gd — o NÚCLEO de cada time desenhado no tabuleiro: a arte, a barra
de vida e o golpe.

Teve HALO (anel na cor do time no chão, 2026-09-06) por umas horas: era pra
responder "de quem é este núcleo" antes de qualquer número. Morreu no mesmo
dia — "remova esse colorrect em volta do núcleo, está feio". Estava certo: a
barra no pé do núcleo já é da cor do time e já responde a mesma pergunta, e
um aro geométrico em volta de arte de pixel é enfeite de engine, não de jogo.
Não ressuscite sem uma pergunta nova pra ele responder.

Um ponto só por lado, no centro da faixa das tropas (game.CORE_POS_BLUE /
CORE_POS_RED). O porquê de ser UM e não uma parede de 4 fileiras está por
extenso em core_gate_tuning.gd — resumo: objetivo é uma coisa, parede é o
que se atravessa.

─── QUEM DESENHA O QUÊ ───
  • a ARTE é cena do usuário (NucleoP1/NucleoP2), instanciada uma vez e
    mantida por sync_nodes() — mesma receita dos portais da faixa de virada
    (ComebackLaneSystem._spawn_portal_nodes), inclusive o z_index 1;
  • a BARRA DE VIDA (core_health_bar.gd) e o GOLPE são desenhados
    pela camada
    (scripts/core_gate_layer.gd), que fica ACIMA da tropa: um "-N" escondido
    atrás do pelotão que acabou de bater não serve pra nada.

─── ONLINE ───
Nada novo no retrato. blue_core/red_core já viajam em
NetMatch.build_snapshot, e o "-N" sai de blue_core_hit_amount, que o cliente
preenche sozinho com a QUEDA que ele mesmo observa (ver NetMatch, onde o
pulso do cliente também nasce). A geometria é fixa pelo tabuleiro — azul
sempre à esquerda —, então aqui não existe a armadilha do "blue" chumbado.
```

<a id="core-world"></a>
## `core_world`

```
Centro do núcleo daquele time, em mundo. Fonte única: game.CORE_POS_* — a
arte, o halo, a luz fixa de base (match_lighting_system) e o centro da
câmera saem todos daí.
ANCORADO NO VÃO DA DOCK, não numa coordenada de mundo fixa (2026-09-07):
CORE_POS_* viraram CALIBRAGEM, e quem converte pro mundo da câmera de
repouso atual é CoreDockAnchor. O porquê inteiro está lá.
```

<a id="art-host"></a>
## `_art_host`

```
A arte NÃO mora na camada do núcleo: mora na camada Y-ORDENADA das tropas
(game.troop_body_layer, y_sort_enabled). É a resposta certa pra "a tropa
deveria passar na frente do núcleo quando está mais ao SUL dele, e atrás
quando está mais ao NORTE" — z_index é um número só por nó e não sabe
dividir um pelotão em dois; y-sort sabe, porque compara o y de cada corpo
com o y do núcleo, quadro a quadro, de graça. Antes disso o núcleo tinha
z_index 1 fixo e TODA tropa passava na frente dele, inclusive a que estava
atrás — a arte parecia um adesivo colado no chão em vez de um prédio.
```

<a id="ensure-node"></a>
## `_ensure_node`

```
O nó devolvido é um INVÓLUCRO vazio, não a arte: y-sort ordena pela posição
do NÓ, então o invólucro é a "linha de corte" que art_sort_bias move —
enquanto a arte, filha dele, anda o mesmo tanto pro lado contrário e não sai
do lugar na tela. Sem esse par, tunar a ordem de desenho significaria mover
o núcleo, e o núcleo é o objetivo: não pode escorregar por causa de estética.
```

<a id="bloco-5"></a>
## `bloco-5`

```
z_index 0 RELATIVO dentro da camada Y-ordenada, igual ao corpo de tropa
(troop_visuals._update_troop_visual_node): irmãos de mesmo z é o que o
y-sort exige pra poder ordenar por y. Qualquer z próprio aqui desligaria
a ordenação e devolveria o bug.
```

<a id="shaken-center"></a>
## `_shaken_center`

```
Centro já com a tremida do golpe. Chão e alto PRECISAM usar o mesmo, senão
o halo fica parado enquanto a arte sacode e a peça se parte em duas.

GOLPE PELA FAIXA DE VIRADA: a tropa pontuou no PORTAL, não aqui — então o
núcleo do meio fica IMÓVEL (queixa do usuário 2026-09-06). Quem sacode é o nó
do portal (ver PortalPulseFx, que lê o mesmo game.*_core_pulse_via_lane).
```

<a id="bloco-7"></a>
## `bloco-7`

```
O "-N" sai pro lado DO CAMPO (ver TUNING.hit_side_offset): o azul mora
na borda esquerda, então o campo dele é pra direita, e vice-versa.
Num golpe pela FAIXA DE VIRADA o impacto inteiro migra pro portal —
senão o "-N" e as lascas saltavam de um núcleo que nem tremeu.
```

<a id="noise"></a>
## `_noise`

```
Hash de seno no lugar de um RandomNumberGenerator: isto roda todo quadro,
pros dois núcleos, e instanciar objeto por quadro só pra pegar meia dúzia de
números FIXOS seria lixo à toa. Fixos importa: lasca sorteada por quadro
treme em vez de saltar.
```

<a id="bloco-9"></a>
## `bloco-9`

```
O "-N". Fonte grande de propósito: os avisos flutuantes do jogo usam 6
(WorldAlertOverlay.WORLD_TAG_FONT_SIZE) porque falam de uma torre; este
fala do PLACAR, e tem que ser a coisa mais visível do quadro no instante
em que acontece.
```

<a id="hero-of"></a>
## `_hero_of`

```
Herói dono do núcleo de um time. MatchConfig.player_hero é o herói AZUL nos
DOIS aparelhos (apply_net_payload mantém os valores do host, ver
match_setup._build_hero_troop_roster). Até 2026-09-23 esta função trocava
azul/vermelho no cliente online, e o cliente via os núcleos invertidos — o
dele com a arte (ou a skin) do herói do host e vice-versa.
```
