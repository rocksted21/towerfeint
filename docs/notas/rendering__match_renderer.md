# Notas de `scripts/rendering/match_renderer.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Bloco de DESENHO tirado do arcane_feint_match.gd (ver REFACTOR_NOTES.md). Só
as ~35 funções que EMITEM comando de desenho moram aqui; tudo que MUTA estado
visual de verdade (nós de cena, troops[], torres, ouro) continua no match.

`game` é o Node2D da partida. Godot só deixa chamar draw_* dentro do _draw()
do próprio CanvasItem, então toda chamada de desenho aqui sai como
`game.draw_x(...)` — cai no MESMO canvas, na MESMA ordem, a camada visual não
muda. Funções auxiliares de outra função de desenho continuam sem prefixo.

Criado em arcane_feint_match.gd (`renderer := MatchRenderer.new(self)`);
`func _draw()` do match virou `renderer.draw_everything()`.
```

<a id="towerbasebadges"></a>
## `TowerBaseBadges`

```
Fileira de selos no pé da torre (variante + pips de nível + buffs) e os selos
de canto (capturável/evoluível/agendada). Arquivos próprios porque cada grupo
precisa de um dono ÚNICO que meça o espaço antes de desenhar. preload e não
class_name: arquivo novo só entra no cache de classes globais depois de uma
varredura do editor.
```

<a id="hero-draw-size-default"></a>
## `HERO_DRAW_SIZE_DEFAULT`

```
Tamanho de desenho do herói (ver _draw_hero). Os 4 heróis têm arte própria
(pipeline PixelLab, [[project_herois_pixellab]]) e desenham todos na mesma
escala 0.75 do Orc. Só o tamanho na tela muda; a arte (frame_size de cada
PNG) é a mesma.
```

<a id="bloco-4"></a>
## `bloco-4`

```
RELÍQUIA no CHÃO: ela é um LUGAR do tabuleiro, não um popup — desenhada por
cima, esconderia o herói parado ao lado (que é o que diz se vai haver
leilão). Guard: o renderer é criado ANTES do map_event_system em
game._ready, e um queue_redraw nessa janela chegaria aqui com ele nulo.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Anel de choque da comemoração de conquista (scripts/events/event_grab.gd) —
no chão, junto do marcador. A arte que sobe na cabeça é um nó à parte.
Os dois NÚCLEOS não são desenhados aqui: são o PORTÃO, em camada própria
(scripts/core_gate_layer.gd + scripts/rendering/core_gate.gd), porque este
_draw() é o do tabuleiro (z -1), onde a muralha nasceria atrás de qualquer
efeito de chão. A leitura de núcleo em número mora fora daqui: a
plaquinha em cima da cabeça de cada herói (hero_status_pip.gd) e a
vinheta vermelha da tela (CoreHitVignette) — o dock não mostra mais vida
desde 2026-09-06.
game.CORE_POS_BLUE/RED seguem sendo a fonte única da posição.
```

<a id="bloco-6"></a>
## `bloco-6`

```
_draw_beat_announcement (o número da virada nascendo grande no meio do
tabuleiro) saiu daqui: virou o VOO do número até a placa de tempo — ver
scripts/ui/match_clock_dock.gd, que agora desenha cronômetro, contador de
virada e o trajeto entre eles no mesmo lugar.
```
