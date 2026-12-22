# Notas de `scripts/heroes/hero_homecoming.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_homecoming.gd — a VOLTA PRO CANTINHO ACONTECE NA FASE DE DECISÃO
(2026-09-06, pedido do usuário: "início de segundo turno os dois heróis
ficam presos ali paralisados... faz eles voltarem pra base e ficarem em
idle down").

─── O PROBLEMA ───
O ritual fecha na VIRADA (ver RitualSystem._advance_projects) e, no mesmo
instante, a fase de decisão abre e congela o mundo por decision_seconds
(ver turn_phase.gd — vinte segundos). Quem manda o herói ocioso pra casa é
RitualSystem._send_idle_hero_home, chamado de _move_heroes, que só roda na
FASE DE COMBATE. Resultado: o herói terminava a torre e ficava plantado em
cima dela a janela inteira, parado, sem nada acontecendo — só voltava pro
cantinho quando o combate começava, vinte segundos depois. Lido na tela
como bug ("presos ali paralisados"), e com razão: a construção acabou, ele
não tem mais nada ali.

─── O QUE ESTE ARQUIVO FAZ ───
Duas coisas, e só durante o congelamento da REVELAÇÃO (freeze_kind ==
"reveal"): a caminhada de VOLTA PRA CASA e o RELÓGIO DE ANIMAÇÃO DOS
HERÓIS (game.animation_clock), pra eles continuarem respirando em idle em
vez de virar estátua junto com a lane. Nada mais do mundo anda: nem tropa, nem torre,
nem barra de ritual, nem a virada. Um herói SEM ordem, SEM caminho e SEM
ritual não influencia nada disso — ele é a única peça do tabuleiro que pode
se mexer com o tempo parado sem mudar uma regra sequer.

Herói ocupado NÃO anda aqui: quem tem ordem ativa, ritual vivo/pausado ou
um caminho de ordem em curso continua exatamente onde a virada o deixou —
é justamente essa a informação que a fase de decisão existe pra mostrar.

─── ONLINE ───
Sem campo novo no retrato: `blue_cell`/`red_cell`, `blue_path`/`red_path`,
`hero_animation` e `animation_clock` já viajam (ver net_match.gd), e o host
continua chamando host_stream dentro do bloco congelado. O CLIENTE não
simula nada aqui — sai na primeira linha de tick().

Nasce em arcane_feint_match.gd (hero_homecoming := HeroHomecoming.new(self))
e é chamado de MatchLoop.process, dentro do bloco de tempo parado.
```

<a id="last-ms"></a>
## `_last_ms`

```
Instante da última passada, em MILISSEGUNDOS DE PAREDE. É o coração deste
arquivo, e a razão de o `delta` do _process não servir aqui: com
Engine.time_scale em 0 o motor entrega delta ZERO pra todo mundo — foi
assim que a 1ª versão disto falhou (o caminho pra casa era traçado e nunca
andava, o herói continuava plantado na torre). Todo o resto que se mexe no
bloco congelado do MatchLoop conta tempo real pelo mesmo motivo (ver os
cacos do cancelamento e as deixas da revelação). -1 = sem passada anterior.
```

<a id="bloco-3"></a>
## `bloco-3`

```
─────────── OS HERÓIS NÃO CONGELAM COM O MUNDO (2026-09-06) ───────────
Pedido do usuário, depois de ver a 1ª versão: "o jogo inteiro fica
pausado, inclusive os heróis... os heróis não eram pra ficar pausados,
apenas a lane de combate — deixe eles soltos em animação idle down".

O sprite do herói é desenhado NA MÃO (ver MatchRenderer._draw_character_
frame): o quadro sai de `game.animation_clock - mode_started`. Com o
relógio parado ele trava num quadro só e a tela inteira lê como jogo
travado. Somar aqui, TODO frame da janela (não só enquanto ele anda pra
casa), é o que mantém o idle/cast respirando.

Isto NÃO solta o resto do tabuleiro: tropa e torre são NÓS de cena com
AnimatedSprite2D, e quem manda neles é o Engine.time_scale — que
continua zerado. A lane fica parada, como o usuário quer; só quem é
desenhado por este relógio (os dois heróis) continua vivo.
```

<a id="bloco-4"></a>
## `bloco-4`

```
ATORDOADO FICA ONDE CAIU (2026-09-07, pedido do usuário: "quando
ocorrer a animação de stun, o herói fica parado no mesmo lugar —
eles só voltam pra base no final do turno").

É a leitura certa da cena: a volta pra casa é o herói OCIOSO se
recolhendo por vontade própria, e quem levou o golpe do blefe não
está ocioso, está apagado. Vê-lo caminhar de joelhos até o cantinho
desmentiria a animação inteira. Ele fica plantado no lugar do golpe
até o atordoamento vencer, e só aí a volta normal (na janela
seguinte) recolhe ele. Ver scripts/match/hero_stun.gd.
```

<a id="bloco-5"></a>
## `bloco-5`

```
QUEM PEGOU O EVENTO DANÇA ATÉ O FIM DA VIRADA (2026-09-07, mesmo pedido
do stun acima): ele fica na célula do evento com o prêmio na cabeça e
só é recolhido na janela seguinte, igual a quem acabou de construir.
Ver scripts/events/event_grab.gd.
```

<a id="settle-at-home"></a>
## `_settle_at_home`

```
Chegou. Encerra a pose de caminhada na mão porque _update_hero_animation_modes
(arcane_feint_match.gd) não roda com o mundo parado — sem isto o herói ficaria
a janela inteira parado no cantinho com a animação de andar rodando.

─── O `walk_from` FICA (bug 2026-09-08, relatado pelo usuário) ───
"Várias vezes, quando ele tá construindo torre, upgrade, evento, ele retorna
pro local antigo e só então volta pro local novo."

A causa era esta função apagando `walk_from` no MESMO instante da chegada. Os
desenho depende dele (ver hero_motion.gd): HeroMotion._walk_base interpola a
posição do último passo a partir dele. Sem `walk_from` a interpolação desiste
no frame da chegada e o herói SALTA a última célula em vez de andar até ela.

Guardando o campo, o passo de chegada roda inteiro. Deixar o campo aí depois
não custa nada — passado o
HERO_STEP_TIME, _walk_base devolve o alvo sozinho (e MAX_INTERPOLATED_CELLS
protege contra um teleporte herdar um walk_from velho).

A POSE só vira idle quando esse passo termina (ver _settle_pose): trocar
agora deixaria o sprite parado deslizando 32px de lado.
```

<a id="settle-pose"></a>
## `_settle_pose`

```
Vira a pose pra idle quando o passo de chegada acaba. Roda todo frame da
janela porque _update_hero_animation_modes (arcane_feint_match.gd) não roda
com o mundo parado — é a mesma dívida que _settle_at_home já pagava, só que
agora ela é paga na hora certa em vez de na hora da chegada.
```
