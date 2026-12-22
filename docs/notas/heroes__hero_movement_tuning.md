# Notas de `scripts/heroes/hero_movement_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_movement_tuning.gd — os números de COMO O HERÓI SE MOVE, num Resource
editável pelo Inspector (regra do projeto: valor de tuning vira .tres, não
const espalhado pelo script — mesmo padrão de HeroNameplateTuning/
TroopVisualTuning). Instância padrão em
res://tuning/hero_movement_tuning.tres.

─────────────── POR QUE ISTO EXISTE (2026-09-05) ───────────────
Primeiro teste do jogo com outra pessoa. Na cabeça de quem já conhece, 10
segundos de turno é tempo de sobra; na cabeça do novato o turno inteiro foi
gasto olhando o herói ANDAR ("quando ele chegar lá eu penso no que fazer") —
e o herói dele nunca chegava. Duas correções saíram daí, e as duas moram
aqui:

1. A CAMINHADA ficou ~3x mais rápida (step_seconds). O herói continua
   andando célula a célula (o usuário quis manter a leitura de "pra onde o
   adversário está indo", que um teleporte apagaria), só que rápido o
   bastante pra chegada não comer o turno.
2. O INTERROMPER virou TIME STOP no clique (ver scripts/rituals/
   interrupt_dash.gd): o mundo para NA HORA e o herói risca o mapa até o
   alvo. Antes o tempo só parava quando ele chegava a pé, o que na prática
   quase nunca acontecia dentro do turno.
```

<a id="step-seconds"></a>
## `step_seconds`

```
─────────────────────── CAMINHADA NORMAL ───────────────────────
Segundos que o herói leva pra cruzar UMA célula (ver
ritual_system._move_heroes e HeroMotion.draw_pos, que interpola o desenho
dentro desta janela). Era 0.34 fixo em código até 2026-09-05; 3x mais
rápido é ~0.113. Subir = herói mais lento.
```

<a id="walk-anim-speed"></a>
## `walk_anim_speed`

```
Multiplicador SÓ da animação de caminhada (pernas/ciclo do sprite), aplicado
sobre SPRITE_FPS em match_renderer._draw_character_frame. Anda junto com
step_seconds: com o passo 3x mais rápido e o ciclo no valor antigo (1.6) o
herói patina, escorregando pelo chão com as pernas atrasadas.
```

<a id="step-sound-every"></a>
## `step_sound_every`

```
De quantas em quantas células o PASSO toca (ver
ritual_system._start_hero_walk / AudioManager.play_hero_step). Com o passo
em 0.113s um som por célula vira metralhadora — nove passos por segundo, e
são dois heróis andando. 2 = toca em célula sim, célula não, o que devolve
mais ou menos a cadência de passo que existia antes de acelerar. 1 = toca
em todas.
```

<a id="dash-hold-seconds"></a>
## `dash_hold_seconds`

```
Pausa em cima do alvo, DEPOIS de chegar e antes da cena de cancelamento
começar. Sem ela o golpe começa no mesmo frame do pouso e o olho perde a
chegada.
Sobe junto com ghost_life (2026-09-05): é nesta janela que os últimos clones
terminam de apagar. Curta demais e o rastro é CORTADO quando a cena de
cancelamento entra, que é exatamente o "sumiu de repente" que a gente está
tirando.
```

<a id="dash-seconds-by-hero"></a>
## `dash_seconds_by_hero`

```
Velocidade PRÓPRIA por herói (2026-09-05, ideia do usuário: "cada um dos
heróis tem o seu próprio movimento de cancelar"). Chave = id do herói
("orc", "vampire", "beholder", "infernal", "slime"...), valor = duração base
em segundos no lugar de dash_seconds. Vazio = todos iguais. É por aqui que
um herói vira "piscada instantânea" (0.12) e outro vira "trombada pesada"
(0.55) sem tocar em código.
```

<a id="ghost-count"></a>
## `ghost_count`

```
─────────────────── RASTRO DA INVESTIDA (clones) ───────────────────
Cópias congeladas do herói apagando pra trás — a mesma linguagem do ECO DA
FÚRIA do orc (ver scenes/effects/fury_echo.gd) e do rastro do ultimate (ver
hero_ultimate_echo.gd), que foi de onde o usuário pediu ("clones pra trás,
igual o efeito passivo do orc").

POR QUE NÃO REUSA AQUELES DOIS: os dois são nós de cena com Tween, e Tween
anda por Engine.time_scale — que durante a investida é ZERO. Eles nasceriam
parados e sumiriam todos juntos quando o mundo voltasse. Aqui os clones são
desenhados no próprio frame, pelo relógio de parede da pausa (ver
InterruptDash.ghost_specs), então cada um fica exatamente onde o herói
estava naquele ponto do caminho.
Quantos clones a investida DEIXA no caminho, distribuídos em pontos FIXOS
dele. Cada um nasce quando o herói passa por ali e apaga sozinho em
ghost_life — não são seis cópias arrastadas junto com o herói, são carimbos
que ficam pra trás. É essa diferença que faz o rastro "sair em alpha" em vez
de o conjunto inteiro sumir de uma vez no fim (2026-09-05, 2ª rodada do
pedido: "faça o rastro do dash sair em alpha").
```

<a id="ghost-life"></a>
## `ghost_life`

```
Quanto tempo cada clone leva pra apagar, contado de quando o herói passou
por aquele ponto. É o que limita o rastro sozinho: com a viagem em ~0.4s e a
vida em 0.2s, só a metade de trás do caminho tem clone visível, e ele encolhe
naturalmente conforme o herói desacelera na chegada.
```

<a id="ghost-use-hero-color"></a>
## `ghost_use_hero_color`

```
Cor do rastro: por padrão a ASSINATURA do herói (HeroUltimates.COLORS — o
ouro do Orc, o laranja do Infernal, o carmim do Vampiro, o verde do Slime),
que é o que dá "cada herói tem o seu movimento de cancelar" de graça. Desligue
pra usar ghost_color fixa pros dois lados.
```

<a id="streak-enabled"></a>
## `streak_enabled`

```
(Cada clone também congela o QUADRO do ciclo de corrida que o herói tinha
naquele instante — é o que faz a fila ler como uma pessoa correndo, e não
como nove adesivos iguais. Isso sai da própria idade do clone, não tem
campo.)
Risco fino ligando os clones — é ele que dá o "riscou a tela" quando a
distância é grande e os clones ficam esparsos.
```

<a id="draw-lift"></a>
## `draw_lift`

```
─────────────── ESTACIONAR NO CANTO DO DOCK (2026-09-08) ───────────────
O herói OCIOSO parava na fileira-cantinho (HERO_HOME_*), que fica DENTRO da
zona de construção sul — ele ficava no meio dos fantasmas de torre e da mira
do jogador. Pedido do usuário: "tirar o herói da zona de construção... deixar
ele ao lado do botão de PORRADA / MENTIR".

NÃO move a célula LÓGICA (regra nenhuma muda, e a rede continua mandando
`blue_cell`/`red_cell` como sempre — ver HeroMotion). É só um deslocamento de
DESENHO, em pixels de mundo, somado à posição interpolada enquanto o herói
está de fato parado no cantinho. O sprite, o contorno, a luz e a placa saem
todos de HeroMotion.draw_pos, então os quatro andam juntos. No cliente online
roda igual: só depende de estado que já viaja no retrato (célula, path,
active, stun).
─────────────── O HERÓI SOBE (2026-09-08) ───────────────
Deslocamento em Y somado a TODA posição desenhada do herói (ver
HeroMotion.lift): parado, andando, construindo, evoluindo, estacionado e na
investida do INTERROMPER. Negativo sobe.

−8 é o "teste bruto" que o usuário pediu pra desempilhar as duas barrinhas: a
faixa de ouro/cargas mora embaixo dos pés (hero_status_strip.gd) e a barra de
progresso do ritual mora acima da torre — subindo o herói, as duas param de
brigar pela mesma faixa. Não mexe em regra nenhuma, só no desenho (e no corpo
que empurra tropa, que segue o desenho de propósito).
```

<a id="park-cell-blue"></a>
## `park_cell_blue`

```
ONDE O HERÓI MORA, em CÉLULAS a partir do canto da fileira-cantinho
(game.HERO_HOME_*) na fileira de campo colada na zona sul (ver
HeroMotion._park_row/home_cell).

CÉLULA, e não pixel: até 2026-09-08 isto era um deslocamento em px somado só
ao DESENHO, com o herói continuando a morar no canto — e era essa diferença
que fazia a volta pra casa sair na diagonal, porque o caminho de Manhattan
apontava pro canto e o desenho puxava pra outro lugar ("tá horrível esse
diagonal", usuário). Sendo célula, a casa é uma casa de verdade: ele anda
reto pra cima e pros lados, como em qualquer outro trecho do tabuleiro.

x = -1 (UMA célula pra esquerda, pra fora do campo) desde 2026-09-08:
"joga ele 1 grid pra esquerda (p1, o p2 pra direita)".
y = 0: a fileira já é a certa (ver HeroMotion._park_row) e mexer nela foi
erro meu — o ajuste que o usuário pediu foi de LADO.
```
