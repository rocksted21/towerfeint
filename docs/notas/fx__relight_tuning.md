# Notas de `scripts/fx/relight_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
relight_tuning.gd — os números do RELIGAMENTO EM CASCATA (2026-09-06).

Pedido do usuário: "no turno de combate os botões da dock estão desligados;
na volta do turno, onde eu posso agir de novo, quero um efeito nos botões
como se fossem religando EM CASCATA, de cima pra baixo... e um efeito nos
TILES religando em cascata também, combinando com o da dock, pra mostrar
que agora eu posso construir ali de novo".

Os efeitos compartilham este recurso e o relógio (`relight_wave.gd`), mas
podem ser ligados separadamente. Em 2026-09-28, a pedido do usuário, a virada
passou a animar só os tiles: `buttons_enabled` fica falso por padrão e
`tiles_enabled` mantém a cascata no chão. Ver `dock_relight_layer.gd` (botões)
e `build_zone_relight_layer.gd` (chão).

Instância padrão em res://tuning/relight_tuning.tres.
```

<a id="step-seconds"></a>
## `step_seconds`

```
Tempo entre um DEGRAU e o seguinte. Degrau = uma ALTURA de botão, os dois
docks juntos: primeiro ULTIMATE+EMOTE, 0.2s depois ESPECIAL+PROFANAR, e
assim por diante até o rodapé (pedido do usuário 2026-09-06, 2ª passada:
"de cima pra baixo... coisa rápida tipo 0.2 entre um e outro").

O degrau é MENOR que o flash de cada botão (flash_seconds) de propósito: o
de cima ainda está estourando quando o de baixo acende. É isso que faz
parecer uma corrente de energia descendo, e não cinco piscadas em fila —
também pedido dele ("esse efeito não precisa terminar pro outro começar,
eles podem continuar").
```

<a id="locked-tint"></a>
## `locked_tint`

```
O CINZA DE "NÃO É A SUA VEZ" — o tint que apaga o dock inteiro na fase de
combate, e o ponto de partida de cada botão que a onda de religamento ainda
não acendeu. Duas coisas, uma cor só, de propósito: é o mesmo estado
("desligado") visto em dois momentos, e duas cópias divergiriam no primeiro
ajuste.

2026-09-06, pedido do usuário depois de jogar: "vamos escurecer ainda mais a
dock na fase de combate". Era Color(0.45, 0.45, 0.52) — cinza médio, que
ainda lia como botão vivo meio apagado. O ponto da fase de combate é o
jogador PARAR de vigiar o dock e assistir o próprio show (ver
TurnPhaseTuning); pra isso o dock tem que sair de cena, não ficar
disponível-porém-cinza. O azulado continua na mistura: cinza puro deixaria a
dock morta em vez de adormecida.
```

<a id="tile-lead"></a>
## `tile_lead`

```
Atraso do chão em relação à dock. Pequeno e POSITIVO: a dock é a fonte da
energia, o chão é pra onde ela vai. A ALTURA de cada célula já entra
sozinha: a célula acende quando a frente de onda que está descendo a tela
passa por cima dela, e essa frente é a MESMA que acende os botões (ver
RelightWave.delay_for_y) — isto aqui é só o empurrãozinho que separa "o
botão acendeu" de "o chão respondeu".
```

<a id="tile-halo-layers"></a>
## `tile_halo_layers`

```
Quantas cascas de brilho por tile (o "halo": retângulos concêntricos com
alfa caindo, que é como se faz um brilho quadrado sem textura). Cada casca é
uma camada de overdraw em cima do terreno da zona inteira — 3 já dá o
degradê, e o custo sobe rápido em tela grande.
```

<a id="bloco-6"></a>
## `bloco-6`

```
─────────────── O GRID QUE FICA (2026-09-06, 3ª passada) ───────────────
Pedido do usuário depois de jogar: "no late game eu me perdi um pouco no
posicionamento dos grids de construção de torre... na hora que estiver no
turno de construção você deve MANTER aquele grid azul (HALO) no chão da
zona de construção, do mesmo efeitinho da cascata".

Antes daqui a onda passava e a célula ficava com quatro cantinhos a 0.07 de
alfa — invisível no meio de um campo cheio. O que FICA agora é o mesmo
desenho da onda (halo + moldura + cantos), só que num volume baixo e
RESPIRANDO devagar: o tabuleiro na fase de decisão é uma foto parada, e a
respiração é o que separa "grid vivo, pode construir" de sujeira pintada no
chão.

Opacidade base do que fica durante a fase de decisão. Zero desliga o grid
inteiro (a célula volta a ficar limpa assim que a onda passa).

2026-09-08, 4ª passada — o amigo do usuário não achou onde construir, e no
terreno do vampiro o chão da lane e o da zona de construção são quase da
mesma cor. O halo subiu (0.20 -> 0.32), a moldura engrossou (1 -> 2px) e os
cantinhos cresceram. O outro lado do mesmo pedido é o BuildFocus, que apaga
a lane e as tropas na fase de decisão — ver
scripts/rendering/build_focus.gd. Os dois foram medidos JUNTOS: subir o
halo sozinho até este ponto, com o campo todo aceso, chapa a zona.
```

<a id="bloco-7"></a>
## `bloco-7`

```
Quanto do HALO (o brilho quadrado) entra no que fica, em fração do que a
onda mostra no auge. Os cantos e a moldura são linha fina — sozinhos eles
marcam a célula mas não dão a MANCHA azul que se lê de relance no meio de
um campo cheio de tropa.
```

<a id="tile-hold-pulse-hz"></a>
## `tile_hold_pulse_hz`

```
A RESPIRAÇÃO: ciclos por segundo do vai-e-vem do grid parado. Lento de
propósito (meio ciclo por segundo ≈ 2s de ida e volta) — rápido viraria
pisca-pisca e competiria com o combate. Zero congela o grid e o desenho
para de ser refeito por quadro.
```

<a id="bloco-9"></a>
## `bloco-9`

```
─────────────── O MOUSE EM CIMA DE UMA CASA VAZIA (2026-09-08) ───────────────
Pedido do usuário: "em vez do grid branco, quando eu passar o mouse em cima
de uma célula vazia, reforce ainda mais o grid azul que temos ali — mais
claro, parecendo mais ACESO; e mantenha o efeitinho que deixa os vizinhos um
pouco mais claros".

O realce branco de chão vazio tinha sido morto em 2026-09-07 (ver
MatchRenderer._draw_grid_hover, o `return` do CHÃO VAZIO) por não informar
nada. Ele volta agora como VOLUME do mesmo grid azul, e não como uma segunda
luz por cima: uma cor só, dois volumes — a casa sob o cursor acende, as
vizinhas dão um passo à frente, e o resto da zona continua respirando no
volume normal.

Multiplicam o tile_hold_alpha na casa sob o cursor. O resultado é limitado a
1.0: com o alfa base alto, um multiplicador grande só chaparia a célula.
```

<a id="bloco-10"></a>
## `bloco-10`

```
─────────────── UM VOLUME POR TIME (2026-09-08, 5ª passada) ───────────────
Pedido do usuário depois de ver rodando: "o vermelho ficou melhor ainda,
acho que é por causa do contraste. Reforce o efeito ainda mais para os dois
lados... e um pouquinho mais para o lado azul (P1)".

Ele está certo sobre a causa: o azul do grid cai em cima do chão de pedra
azul-acinzentado do vampiro (e do infernal), e cor sobre cor parecida se
perde; o vermelho cai em cima de verde/marrom, que é quase o complementar
dele. Mesmo alfa, leitura diferente — então quem tem que mudar é o alfa, e
não a cor (a cor é a IDENTIDADE do time, ver VisualTheme.BLUE/RED).

Multiplicam o tile_hold_alpha do grid parado, cada um do lado do seu dono. O
resultado continua limitado a 1.0.
```

## grid-fixo

2026-09-24, com o anel no tabuleiro (print dele): "esse grid azul, quando tira
o mouse de cima ele desaparece na fase do player... vamos deixar ele constante
e reforçar ainda mais o traço, tá muito transparente".

- `tile_hold_always_in_decision` (true): na janela de decisão (`planning_open`)
  o grid da zona local fica aceso sem depender de hover nem de ação armada. No
  combate continua apagado.
- **Errei na 1ª tentativa:** troquei o efeito por um TRAÇO FIRME (moldura com
  alfa próprio, sem respiração). Ele reprovou no mesmo dia: "ficou opaco e sem
  graça... tinha um efeito legal, era só realçar aquele efeito". Reforçar é
  MAIS do mesmo efeito, não outro desenho. O traço firme saiu inteiro.
- O que ficou: o MESMO halo + moldura + cantinhos respirando, mais forte.
  `tile_hold_alpha` 0.32 → **0.45** no .tres (a base do efeito inteiro; só a
  zona de construção lê esse número) e `tile_hold_glow_boost` **2.2**, que
  multiplica só o halo da zona. `tile_halo_alpha`/`tile_hold_halo`/
  `tile_hold_grid` ficaram intocados porque a dica de faixa de marcha e o halo
  de foco da torre usam o mesmo `CellHalo`.
- Com o grid na tela a janela inteira, a respiração passou a redesenhar a 20 Hz
  (`UiRefresh`) em vez de todo quadro.
