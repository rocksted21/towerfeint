# Notas de `scripts/towers/tower_capture_lure.gd`

No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_capture_lure.gd — O CHAMARIZ DA RELÍQUIA (2026-09-21).

Pedido do usuário: "fazer a torre neutra piscar levemente pra induzir os
jogadores a clicar nela... pra ver que é capturável". O selo dourado no
canto dela já piscava desde 2026-09-05 (tower_hint_chips.draw_capture_hint),
mas selo é legenda: quem nunca capturou não sabe que aquilo é um BOTÃO. O
convite tinha que estar no corpo da torre, que é onde o dedo vai bater.

O chamariz é uma respirada: o corpo é puxado na direção de um ouro morno
(glow_color) e incha um tico, ida e volta, ~0,64 Hz. Metade da pressa do
pisca-pisca da torre SELADA (~1,4 Hz, _update_disabled_tower_fx) de
propósito: aquilo é aviso de coisa ruim, isto é convite.

Só respira quando a captura é REAL agora: fase em que o jogador pode agir,
relíquia capturável por este time (_is_capturable_tower cuida da imunidade
recém-criada e do rival já capturando), ouro no cofre e nenhuma ordem de
captura já dada nela. Chamariz que leva a um botão bloqueado vira
reclamação, não aula.

Números em tuning/tower_capture_lure_tuning.tres.
```

<a id="lit"></a>
## `_lit`

```
Célula -> escala ORIGINAL do nó, guardada na ENTRADA do chamariz (o mesmo
molde do targeting_spotlight, que guarda z_index).

A escala precisa de cópia porque ninguém mais a calcula; o modulate NÃO —
ele sai de TowerNodes.base_modulate na hora de apagar. Guardar o modulate
daria o bug clássico: a relíquia é capturada no meio da respirada, o dono
muda, e a saída escreveria de volta o cinza de torre-sem-dono por cima de
uma torre que agora é de alguém.
```

<a id="tick"></a>
## `tick`

```
Chamado no COMEÇO de TowerNodes._update_disabled_tower_fx (que já roda em
todos os ramos do laço: partida, turno zero, aula da primeira partida e
cliente online), nunca solto no _process.

A ordem importa. O apagão e a torre selada escrevem no MESMO modulate e na
MESMA escala; rodando antes deles, o chamariz nunca aparece por cima e —
mais importante — a base que aqueles dois guardam ao ligar já é a base
limpa, não uma pose da respirada congelada pra sempre.

O relógio é de PAREDE (Time.get_ticks_msec), não game.animation_clock: a
janela de decisão pode estar sustentada por um congelamento (revelação, aula
da primeira partida), e lá o relógio de animação para — a torre ficaria
travada no meio da piscada justo na hora em que o jogador está olhando pra
ela. Mesmo motivo do _blink de tower_hint_chips.
```

<a id="rescan"></a>
## `rescan`

```
A lista de quem merece chamariz é refeita a cada rescan_seconds (0,5 s), não
por quadro — REGRA DE OURO do CLAUDE.md, e aqui ela custa uma varredura de
game.towers mais uma leitura do projeto do rival por relíquia.

Não há o que perder na demora: fase, ouro e dono de relíquia não mudam
dentro de um quadro. Entre uma varredura e outra o tick só escreve
modulate/escala nos nós já escolhidos (quase sempre um só).

O filtro barato vem antes do caro: só quem é neutra ou neutra-capturada
chega a pagar o _is_capturable_tower.
```
