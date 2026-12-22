# Notas de `scripts/ui/victory_hero_stage.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
victory_hero_stage.gd — o CAMPEÃO comemorando no alto da tela de fim de
partida: o herói vencedor tocando a pose de vitória, com o nome dele
embaixo, enquanto o hino dele toma a trilha (ver
scripts/ui/victory_anthem.gd — os dois são disparados do mesmo lugar,
MatchUI._show_game_over_screen).

Pedido do usuário 2026-09-04: "criei na pasta de cada herói o victory.gif,
faça a cena final de vitória com o hino e a pose de vitória". A pose veio do
PixelLab numa direção só (sul) — ela existe pra ser olhada de frente aqui,
e em lugar nenhum do tabuleiro; ver a nota sobre "victory" em
scripts/data/hero_avatar_art.gd e _SINGLE_DIR_ANIMS no conversor
(tools/hero_sheets/gif_sheet_builder.py).

Reaproveita o HeroSpritePreview inteiro (o mesmo nó da vitrine do título e
do card de escolha de herói) — nada de desenho novo aqui, só a montagem.
```

<a id="hero-box"></a>
## `HERO_BOX`

```
─── POR QUE O HERÓI TRANSBORDA O PAINEL ───
Primeira tentativa (2026-09-04): o retrato era só mais uma linha da pilha do
painel. A 132px o painel INTEIRO estourou a altura da tela e os botões
saíram pra fora; a 76px coube, mas o herói ficou pequeno e a pilha apertada.
O painel de fim é comprido por natureza (título + placar + bloco de
metaprogressão + 2 ou 3 botões) e não tem 100px sobrando pra ninguém.

Pedido do usuário: "talvez dançando EM CIMA do menu de gameover". É a saída
certa — o campeão sai do fluxo vertical e passa a transbordar a borda de
cima. Na pilha ele ocupa só FOOTPRINT (a faixa dos pés, que empurra o
título pra baixo o suficiente pra não colidir); o resto do corpo é desenhado
PRA FORA do painel, por cima da borda. Controls não recortam filho fora dos
limites (`clip_contents` nasce false), então isso não precisa de nada
especial — só de um offset negativo.
```

<a id="panel-separation-with-hero"></a>
## `PANEL_SEPARATION_WITH_HERO`

```
Separação que o VBox do painel passa a usar quando o campeão está na tela.
Menos apertada que na versão anterior (era 9) porque o retrato devolveu ~68px
ao sair do fluxo — mas ainda abaixo do padrão 14, que o nome do campeão
agora consome.
```

<a id="entrance-distance"></a>
## `ENTRANCE_DISTANCE`

```
─── A ENTRADA (2026-09-04) ───
Pedido do usuário: "fazer literalmente o herói vencedor ANDAR até a posição
e dançar ali". Ele nasce fora do painel, do LADO DELE no tabuleiro (azul
entra pela esquerda, vermelho pela direita — a mesma leitura de lado que o
jogador teve a partida inteira), marcha com a animação de walk e só então
troca pra pose de vitória, de frente.

Distância em X, a partir do centro do painel, de onde ele começa a andar.
Negativa = esquerda. O painel tem ~280 de largura numa tela de 960, então
380 põe o herói perto da borda da tela sem sair dela.
```

<a id="pose"></a>
## `pose`

```
A caminhada só pode começar DEPOIS que o nó estiver na árvore
(create_tween exige isso), e build() devolve o bloco antes de alguém
adicionar ele no painel. Daí o sinal `ready` em vez de chamar aqui.
Herói sem pose de vitória fica no idle em vez de congelar: _frame_count
devolveria 1 pra uma chave inexistente e o sprite pararia no 1º quadro
(o _draw do preview já cai no idle sozinho, mas o RELÓGIO dele não).
```

<a id="bloco-6"></a>
## `bloco-6`

```
A arte base dos heróis olha pra ESQUERDA sem espelhar (ver
match_renderer._draw_hero / _should_flip_side_sprite). Quem entra pela
esquerda está andando pra DIREITA, então precisa do flip; quem entra pela
direita já está virado certo.
```
