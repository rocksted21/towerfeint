# Notas de `scripts/match/match_geometry.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
match_geometry.gd — a RÉGUA do tabuleiro (quebra de arcane_feint_match.gd,
2026-09-09). Converte célula <-> mundo, diz que fileira é lane, acha a lane
mais perto, monta caminho em L, resolve a célula sob o ponteiro, nomeia
célula/lane/time e responde se um alvo serve pra ação escolhida.

Nenhuma função aqui muta a partida — são as contas que todo mundo faz o dia
inteiro. Continuam chamáveis como `game.<nome>()` de qualquer lugar: o
arcane_feint_match.gd guarda um repasse de 1 linha pra cada.
```

<a id="pointer-cell"></a>
## `_pointer_cell`

```
A CÉLULA QUE A MIRA APONTA AGORA — a única pergunta que o desenho faz (o
fantasma em tower_ghost.gd, o realce de grade e a prévia de footprint em
match_renderer.gd).

No mouse é a célula sob o cursor, como sempre foi. No CELULAR, enquanto a
mira de duas etapas está no ar (ver scripts/ui/touch_place_aim.gd), é a
célula onde o dedo parou o fantasma — que fica PARADA depois que o dedo
levanta, e é justamente esse "parada" que dá ao jogador a chance de olhar
antes de confirmar. Sem este desvio o fantasma voltaria a colar na última
posição do mouse emulado e a mira não sobreviveria ao dedo sair da tela.
```

<a id="local-build-team"></a>
## `_local_build_team`

```
O time que o jogador LOCAL comanda. "blue" em tudo (AI/tutorial/host online);
"red" só no cliente online, que joga o lado direito (ver net_match). Usado
pelas prévias de colocação de torre no renderer pra elas aparecerem no lado
certo pra quem está olhando.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Mesmo raciocínio pro "outro" da Entrada da Caverna do orc
(game.tower_system._orc_cave_fire): outro_target_lane já é a fileira
física exata da boca da caverna, então somar wide_offset em cima
também estaria dobrando o deslocamento.
```

<a id="forge-halo"></a>
## `forge-halo` (halo da Forja em `_resolve_cell`)

```
A arte da Forja é mais alta e mais larga que a célula lógica dela, então o
clique em volta da âncora resolve pra Forja — é o que faz CAPTURAR abrir
clicando no corpo do prédio, e não só no pé.

BUG RELATADO EM 2026-09-22 (playtest com amigo do usuário): "tava tentando
clicar na torre do lado da neutra e não conseguia". Procede. O halo era
3 colunas (x-1 .. x+1) x 4 fileiras (y-2 .. y+1) e vinha ANTES de
tower_footprint_owner, então as células (4,0), (4,1), (6,0) e (6,1) — as
quatro células de construção coladas na Forja, com lanes largas — eram
engolidas: clicar na torre construída ali abria o menu da Forja, e clicar
na célula vazia ali também.

CORREÇÃO (1ª tentativa, no mesmo dia): de lado, o halo só ficava com
célula em que ninguém constrói.

CORREÇÃO FINAL (2026-09-22, pedido dele: "fazer igual fizemos nas torres
normais"): o halo SAIU inteiro. A Forja é a única torre que nasce pronta,
então ela nunca passava por _register_tower_footprint — era por isso que
precisava de um caso especial aqui. Agora MapLayout._move_starting_towers_
to_zone carimba o footprint dela (a coluna da Forja nas duas fileiras da
zona), e o clique na arte alta cai no caminho normal de qualquer torre
grande. A fileira da lane em frente à Forja deixou de resolver pra ela: lá
não tem arte nenhuma, é chão de marcha.
```
