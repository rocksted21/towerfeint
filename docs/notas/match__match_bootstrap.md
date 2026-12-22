# Notas de `scripts/match/match_bootstrap.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
O _ready DA PARTIDA — extraído de arcane_feint_match.gd em 2026-09-06 (ver
REFACTOR_NOTES.md). Só mudou de arquivo: cria os ~30 delegates na ORDEM que
importa (o layout do tabuleiro primeiro, porque renderer/tropas/torres leem
troop_lanes/inactive_row já no nascimento), monta a câmera por layout de
mapa, pendura as camadas de z_index e faz o primeiro desenho.

`arcane_feint_match._ready` virou `MatchBootstrap.new(self).run()`.
```

<a id="bloco-2"></a>
## `bloco-2`

```
CHEGADA DE EVENTO (ver scripts/events/event_stage.gd): o cartaz "EVENTO",
a janela de aviso e o holofote — os três eventos de mapa passam por aqui.
Depois dos dois sistemas acima porque é quem eles chamam quando nasce um
evento.
```

<a id="bloco-3"></a>
## `bloco-3`

```
X = 176, o CENTRO de verdade do que está pintado: o tabuleiro tem 11
colunas (centro em 16 + 5*32 = 176) e as duas cenas de terreno são
espelhadas em torno desse mesmo eixo (ver MapLayout._spawn_hero_terrain,
que planta uma em -2*CELL e a outra espelhada em (COLS+2)*CELL) — o chão
desenhado vai de -64 a 416, e 176 é o meio dele.

Era 192 até 2026-09-06, 16px pra direita disso. Com a dock sólida
tapando as duas laterais ninguém via a diferença; quando a dock abriu o
vão do meio, a sobra apareceu pelo buraco do lado direito como uma
faixa preta (print do usuário: "note o espaço vazio que abriu ali pra
direita... nativamente todos os chãos de terreno são iguais"). Estava
certo: os chãos são iguais, quem estava torto era o enquadramento.

Com 176 e zoom 2, a área visível é exatamente -64..416 — o chão inteiro,
sem sobra de nenhum lado. Por isso o conserto é a POSIÇÃO e não o zoom:
zoom pra fechar a fresta cortaria fileira do tabuleiro em cima e embaixo.
```

<a id="bloco-4"></a>
## `bloco-4`

```
FOCO NA ZONA DE CONSTRUÇÃO (2026-09-08, ver build_focus.gd): o par do
grid azul acima — enquanto ele acende a zona, este apaga a lane de
combate e as tropas. Não desenha nada (só mexe no modulate de quem já
existe), por isso é um Node solto e não uma camada.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Marcha tracejada da torre em ritual (ver ritual_dash_layer.gd). z_index 0,
a mesma régua de "efeito de chão" da BuildZoneRelightLayer logo acima: em
cima do tabuleiro (-1) e ABAIXO da torre (1), que é o pedido do usuário —
na tower_badge_layer, onde o desenho nascia, a linha cortava o sprite da
torre e quem passasse por cima do footprint.
```

<a id="bloco-6"></a>
## `bloco-6`

```
Camada só da animação de morte (ver fallen_troop_layer.gd) — mesmo
z_index da tropa viva (2, ver troop_visuals._update_troop_visual_node)
pra sair do z_index do tabuleiro (-1), onde ficava embaixo de qualquer
efeito no chão (ex.: impacto do Altar do Demônio, z_index 0).
```

<a id="ficha-e-reta-final"></a>
## BluffRecord + InterruptFinalStretch (2026-09-23)

```
Nascem junto do HeroStun: os dois entram no retrato online (net_state /
load_net_state), então existem antes do net_match.setup(). Um novo por
partida — o placar da FICHA DO RIVAL zera sozinho a cada partida.
```
