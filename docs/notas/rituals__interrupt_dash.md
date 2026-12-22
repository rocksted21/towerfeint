# Notas de `scripts/rituals/interrupt_dash.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
interrupt_dash.gd — A INVESTIDA DO INTERROMPER (2026-09-05).

─────────────────────────── O PEDIDO ───────────────────────────
Primeiro teste do jogo com outra pessoa. O novato passava o turno INTEIRO
olhando o herói andar ("quando ele chegar lá eu penso no que fazer"), tentava
interromper várias vezes e o herói dele nunca chegava — o turno acabava antes.
Pedido do usuário: o INTERROMPER para de ser "manda o herói andar até lá e
torce" e vira TIME STOP NO CLIQUE. O mundo congela no instante do clique, o
herói risca o mapa até o alvo, e aí roda a cena de cancelamento que já
existe (o golpe dele + a barra de cast estilhaçando).

─────────────────────── COMO ISSO SE ENCAIXA ───────────────────────
O congelamento dramático (ritual_system._begin_dramatic_freeze) já sabia
parar o mundo inteiro com Engine.time_scale = 0 e deixar só os efeitos
contando tempo real. A investida é UM CONGELAMENTO A MAIS, de tipo próprio
(`freeze_kind == "dash"`), emendado na frente do de sempre:

  clique  ──▶  freeze "dash"  ──▶  freeze "cancel" (a cena de sempre)
               herói risca            golpe + cacos + preço

Quando o freeze "dash" vence, ritual_system._update_freeze descongela e
chama finish() aqui: a célula do herói é escrita de uma vez (ele já foi
desenhado chegando) e o INTERROMPER resolve pelo caminho normal
(_resolve_interrupt_order), que abre o freeze "cancel" logo em seguida.

POR QUE A POSIÇÃO NÃO TEM RELÓGIO PRÓPRIO: durante a investida o mundo está
em time_scale 0, então game.animation_clock (que a caminhada normal usa, ver
HeroMotion) não anda. O progresso sai do relógio do PRÓPRIO congelamento
(freeze_started_ms/freeze_until_ms, relógio de parede) — e isso dá a rede de
graça: NetMatch._apply_freeze_window já ancora essa janela no relógio local
do cliente com a mesma duração do host, então o cliente desenha a mesma
investida sem campo de tempo novo no protocolo (só o de/para viaja, ver
net_match host_snapshot "interrupt_dash").

O ESTADO VIVO mora em game.interrupt_dash (dicionário, vazio = ninguém
investindo) porque ele precisa ser lido pelo desenho (HeroMotion,
MatchRenderer) e pelo retrato de rede, não só por aqui.

Números todos em res://tuning/hero_movement_tuning.tres.
```

<a id="landed-ms"></a>
## `_landed_ms`

```
Quando a última investida POUSOU. Só serve pra não tocar o mesmo "puxão" de
áudio duas vezes seguidas (ver ritual_system._begin_dramatic_freeze): a
investida já tocou ele no clique, e a cena de cancelamento começa 0,4s
depois — dois puxões nesse intervalo viram um borrão sonoro só.
```

<a id="bloco-3"></a>
## `bloco-3`

```
FASE DE REVELAÇÃO: ela roda em TODA virada e a HUD continua clicável
durante ela de propósito (o jogador está justamente ali pensando a
próxima jogada), então este é o caso COMUM de clicar em INTERROMPER
com uma pausa de pé. A revelação é informativa e já foi lida; a
investida tem prioridade e derruba ela.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Sem cancelamento na sequência (sem ouro, ou o inimigo ainda não começou a
canalizar — _try_resolve_interrupt devolveu false e a intenção ficou
pendente): não vem freeze "cancel" nenhum, e o duck da música precisa ser
desfeito aqui, porque o _thaw da investida pulou ele de propósito pra não
bombear a trilha entre os dois congelamentos emendados.
```

<a id="is-dashing"></a>
## `is_dashing`

```
─────────────────────────── DESENHO ───────────────────────────
Estático de propósito: HeroMotion e MatchRenderer leem game.interrupt_dash
direto, sem precisar de referência a esta instância (que mora no
RitualSystem). Tudo aqui conta relógio de parede — o do jogo está parado.
```

<a id="ghost-specs"></a>
## `ghost_specs`

```
OS CLONES — carimbos, não cópias arrastadas.

Cada clone mora num ponto FIXO do caminho (fração k/(count+1)), NASCE no
instante em que o herói passa por ali e apaga sozinho em TUNING.ghost_life.
É a mesma semântica do eco de fúria do orc (ver scenes/effects/fury_echo.gd),
que é de onde o usuário pediu o efeito — lá cada eco é um nó que fica onde
nasceu e some no próprio tween.

A 1ª versão (2026-09-05, mais cedo) prendia os clones à posição do herói com
um atraso fixo: eles DESLIZAVAM junto e o rastro inteiro aparecia e sumia de
uma vez. Daí a queixa "os clones estão saindo de forma abrupta" ter voltado
mesmo depois de eu pôr uma rampa de opacidade — o problema nunca foi a rampa,
era o rastro não ter passado nenhum.

Nasce OPACO de propósito: o clone nasce exatamente embaixo do herói, que o
cobre nesse frame. O que se vê é sempre um clone já apagando.
```

<a id="birth"></a>
## `birth`

```
QUANDO o herói passou por esta fração — a inversa da curva de
desaceleração (ver eased_t): f = 1-(1-t)^e  =>  t = 1-(1-f)^(1/e).
Sem inverter a curva, os clones do fim nasceriam cedo demais (é lá
que ele desacelera e passa devagar).
```

<a id="frame-at"></a>
## `frame_at`

```
Quadro do ciclo de corrida num dado INSTANTE da investida (segundos desde o
começo do congelamento). Sai do relógio de parede porque game.animation_clock
está parado durante a pausa — e recebe o instante em vez de ler o "agora"
pra os clones poderem congelar o quadro de quando NASCERAM.
```

<a id="life"></a>
## `life`

```
O risco cobre só o pedaço do caminho em que ainda existe clone vivo (ver
ghost_specs/TUNING.ghost_life) — sem isso ele ligaria o herói à célula de
origem a viagem inteira, uma linha reta atravessando o mapa muito depois
de os clones daquele trecho já terem apagado.
```

<a id="draw-hero"></a>
## `draw_hero`

```
O HERÓI EM INVESTIDA, inteiro: risco + clones + o corpo por cima.
Chamada de match_renderer._draw_hero (3 linhas lá), que sai fora do caminho
normal quando isto roda — durante a investida ele não está andando nem
castando, e a lógica de pose de lá não descreve nada disto.

Desenha na ORDEM em que o olho tem que ler: o risco (o mais antigo, mais
fraco), os clones do mais velho pro mais novo, e o herói de verdade por
cima de todos.
```

<a id="drop-from"></a>
## `drop_from`

```
A fileira 7 é o cantinho decorativo dos heróis, onde o sprite é desenhado
mais baixo pra não encostar na torre da zona sul (ver _draw_hero). Numa
investida que SAI de lá ou CHEGA lá, esse desnível tem que ser percorrido
junto com o resto do caminho, senão o herói "pula" 20px no pouso.
```

<a id="sem-time-stop"></a>
## O mesmo desenho sem parar o tempo (2026-09-29)

A DEFESA EM PESSOA (`towers/tower_guard.gd`) usa esta investida com o jogo rodando. As contas de
desenho viraram versões que recebem o `dash` ({from, to, travel, hold}) e os segundos desde o
começo (`travel_t_of`, `hold_fade_of`, `eased_of`, `ghosts_of`, `frame_at_of`, `streak_of`,
`draw_run`); as antigas (`travel_t`, `ghost_specs`, `draw_hero`...) chamam essas com o relógio do
congelamento — o INTERROMPER (dormente) desenha igual a antes.
