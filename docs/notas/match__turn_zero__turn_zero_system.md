# Notas de `scripts/match/turn_zero/turn_zero_system.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
turn_zero_system.gd — a ABERTURA da partida (2026-09-03, pedido do usuário).

O QUE ELE RESOLVE. O jogo tinha TRÊS eventos de mapa rodando juntos a
partida inteira (células de atributo, relíquia e apagão). Não era conflito
técnico — rodava tudo certo; era INFORMAÇÃO DEMAIS pra uma partida de
celular de até 10 minutos ("tem MUITA INFORMAÇÃO... por isso eu quero
simplificar pra um evento só"). Agora sai UM por run, sorteado num
caça-níquel antes da primeira batida, e ele sozinho é o clima daquela
partida.

O SORTEIO É UM BAÚ, DENTRO DA TELA DE HERÓI VS HERÓI (2ª versão, depois de
o usuário ver a 1ª rodando: "a tela com o sorteio do evento pode ser
descartada, vamos continuar na tela de herói vs herói — o VS vai sumir em
alpha e no lugar dele entra o baú fazendo o sorteio"). O "VS" desaparece, o
baú entra sacudindo no mesmo ponto e os nomes dos eventos passam por cima
dele cada vez mais devagar até parar no sorteado — ver TurnZeroChest.

O ROLO DA TORRE NEUTRA saiu da TELA por enquanto ("remova a torre neutra
desse sorteio por enquanto já que só tem uma"), mas o SORTEIO dela continua
acontecendo aqui e viajando no retrato: quando a segunda torre neutra
existir, é só a tela voltar a mostrar `tower_entry`. As faces combinadas pro
futuro (RELICÁRIO e PROFANAÇÃO/EMP) entram acrescentando entrada em
res://tuning/turn_zero_pool.tres — ver TurnZeroEntry.

COMO O EVENTO SORTEADO LIGA/DESLIGA O RESTO. Este sistema não implementa
evento nenhum: ele só escreve `game.turn_zero_event_id`, e quem já tinha o
evento pronto passa a olhar esse id antes de agendar qualquer coisa —
MapEventSystem.setup() (relíquia e células) e TowerSystem._tick_blackout()
(apagão). O id "all" é o modo legado (tudo ligado ao mesmo tempo, como era
antes): é o que roda no TUTORIAL e com o .tres desligado.

POR QUE ELE NÃO USA Engine.time_scale = 0. Parar o tempo assim MATA a
Fusion (ver net_pause_guard.gd e o aviso no CLAUDE.md do projeto): a
extensão roda dentro de um `_process` que recebe delta escalado. A abertura
segura o jogo do mesmo jeito que a pausa de menu online já segurava — um
gate lá em cima de arcane_feint_match._process que devolve antes da
simulação, mas DEPOIS de continuar mandando retrato pro cliente (ver
holding_time). Todos os relógios daqui são de PAREDE (Time.get_ticks_msec)
pelo mesmo motivo.

ONLINE. O sorteio é do HOST e viaja como RESULTADO, não como semente (ver
NetMatch.build_snapshot, chave "tz") — duas máquinas sorteando "o mesmo"
número é exatamente o tipo de coisa que diverge, e a fila de bugs online do
projeto já tem histórico demais disso. O cliente nunca avança fase sozinho:
ele espelha a fase que chega no retrato (ver apply_net).
```

<a id="no-event"></a>
## `NO_EVENT`

```
Id gravado quando a abertura roda sem evento selecionado (ver
_events_allowed). É um id que nenhum sistema reconhece, e é
exatamente esse o ponto: MapEventSystem._run_allows, TowerSystem
._tick_blackout e EventIcon.build já tratam "id desconhecido" como
"nenhum evento nesta run" — nada precisou mudar do lado deles.

Diferente de LEGACY_ALL, que liga TODOS os eventos: um é o jogo antigo, o
outro é a run limpa sem modificador de evento.
```

<a id="events-off"></a>
## `_events_off`

```
Esta run é SEM EVENTO (nenhum modificador foi marcado)? A abertura continua
acontecendo — a apresentação herói vs herói é a cara do jogo —, só que sem o
baú: o splash cai direto na preparação. Ver _events_allowed e _advance.
```

<a id="bloco-4"></a>
## `bloco-4`

```
O CLIENTE não sorteia: ele adota o resultado do host no primeiro
retrato (apply_net). O sorteio local aqui é só a rede de segurança
pro caso de o baú parar antes de o primeiro retrato chegar — situação
de conexão ruim, não o caminho normal.
```

<a id="bloco-5"></a>
## `bloco-5`

```
A trilha da PARTIDA já começou em game._ready (MusicManager
.play_match_start, algumas linhas antes desta). Trocar por uma faixa só da
abertura é opcional: nó inexistente ou nome vazio deixa a música da
partida rolando por baixo, que é um fundo aceitável.
```

<a id="events-allowed"></a>
## `_events_allowed`

```
O EVENTO entra nesta run? (a abertura em si continua rodando de qualquer
jeito — ver _should_run, que é outra pergunta.)

Decisão do usuário 2026-09-03, depois do tutorial ao vivo pra um amigo: o
evento é informação demais pra quem está aprendendo virada, cancelamento e
variante de torre ao mesmo tempo, e é o único dos quatro que não é o laço
central. Ele volta na PRIMEIRA VITÓRIA (ver ProgressionTuning
.event_unlock_wins), como recompensa em vez de parede.

MatchConfig.simplified_run() continua sendo o bloqueio para partidas
simplificadas. Em sala online completa, o host escolhe os eventos permitidos
no painel MODIFICADORES e o Turno Zero sorteia um deles. Sala sem seleção e
modos solo continuam sem o baú.

Ela também decidia se o flyout de variante de torre abria; esse corte deixou
de existir em 2026-09-04, quando a variante virou escolha de loadout e o
flyout saiu da partida pra todo mundo (ver MatchUI._on_tower_slot_pressed).
```

<a id="net-watchdog-ms"></a>
## `NET_WATCHDOG_MS`

```
Cliente online: não avança fase nenhuma sozinho (a fase chega em
apply_net), só desenha.

A ÚNICA exceção é o cão-de-guarda: se nenhum retrato trouxer "tz" por
NET_WATCHDOG_MS, a abertura termina sozinha. Sem isto, um host que não
mande o campo (build antiga do outro lado, retrato perdido cedo demais)
deixaria o cliente preso atrás do splash pra sempre, sem nem conseguir
clicar — o pior jeito possível de essa tela falhar.
```

<a id="refresh-screen"></a>
## `refresh_screen`

```
O estado inteiro da tela num Dicionário — a tela não lê nada daqui por conta
própria (ver TurnZeroScreen.update). "peer_ready" é sempre o PRONTO DO OUTRO:
quem joga de azul quer saber do vermelho e vice-versa (padrão 3 do CLAUDE.md
— nunca "blue" fixo).
```

<a id="bloco-9"></a>
## `bloco-9`

```
QUAL baú da folha (a coluna, 0 = madeira … 9 = o mais ornamentado).
Vem daqui e não da tela porque é ajuste de Inspector, e o .tres do
ritmo é deste lado. Quando o RELICÁRIO existir, é esta linha que passa
a olhar o nível do baú sorteado em vez do valor fixo do tuning.
```

<a id="play-phase-sound"></a>
## `_play_phase_sound`

```
O som de cada fase mora AQUI e não dentro de _enter porque o CLIENTE online
nunca chama _enter — ele muda de fase por apply_net. Era o padrão 2 do
CLAUDE.md em formação (efeito disparado só na simulação host-only): sem esta
função, o caça-níquel rodava mudo do lado do cliente enquanto o host ouvia
a abertura inteira. Som de UI é local dos dois lados — não vira `record_sfx`,
porque quem sabe a fase já são os dois.
```

<a id="bloco-11"></a>
## `bloco-11`

```
"splash" NÃO toca nada. O tambor batia aqui também, na abertura da
tela, e o usuário mandou tirar (2026-09-03): ele existe pra separar um
nome do outro, e batendo em cima da entrada do primeiro herói ele só
atropelava a fala. Agora o único tambor é o do vão — ver
_drive_hero_intros/TurnZeroTuning.hero_drum_seconds.
"result" NÃO toca nada: quem fecha o sorteio é o TurnoZero/Parada do
_settle, ~0,4s antes. Um "Sucesso" logo atrás soava como eco do
mesmo evento, não como um segundo momento.
```

<a id="bloco-12"></a>
## `bloco-12`

```
O RELÓGIO DA PARTIDA só começa a contar agora. match_started_ms nasce em
game._ready (antes da abertura), e dele saem duas coisas que contam tempo
de PAREDE: o teto de duração da partida (MatchTimeLimit) e a faixa de
virada aos 8 minutos (ComebackLaneSystem). Sem isto, os ~5s de encenação
mais o timer de preparação entrariam nas duas contas — a partida
começaria com quase 20 segundos já gastos.
```

<a id="bloco-13"></a>
## `bloco-13`

```
A BATIDA 1 vira JÁ (ver TurnZeroTuning.first_beat_delay_seconds). game
.beat_left nasce valendo BEAT_LENGTH inteiro, o que fazia o jogador
esperar 7 segundos parado depois de já ter posicionado a torre na
preparação — a mesma pausa cobrada duas vezes. Zerar aqui faz a virada
acontecer no frame seguinte a este.
```

<a id="bloco-14"></a>
## `bloco-14`

```
...E A VIRADA 1 NÃO ABRE JANELA DE DECISÃO (2026-09-06). A preparação que
acabou de terminar já era exatamente isso: tabuleiro parado, jogador
escolhendo a primeira ação. Abrir a janela de novo logo em seguida cobra
a MESMA pausa duas vezes — o mesmo erro que a linha acima já corrigia pro
relógio, agora corrigido pra fase. Ver game.skip_next_decision_window.
```

<a id="slow-cadence"></a>
## `_slow_cadence`

```
─────────────────── APRESENTAÇÃO DOS HERÓIS ───────────────────
A CADÊNCIA LENTA (ver TurnZeroTuning.slow_hero_id): true quando um dos dois
lados é o herói de gravação longa. Decidido UMA vez por chamada e nunca
guardado em variável porque os heróis não mudam no meio da abertura — e
porque assim o cliente online chega na mesma resposta que o host sem o
campo precisar viajar no retrato (MatchConfig.player_hero/ai_hero já são
iguais dos dois lados).
```

<a id="drive-hero-intros"></a>
## `_drive_hero_intros`

```
Um de cada vez: o AZUL entra, a voz fala o nome dele, e só então o VERMELHO
(ver TurnZeroTuning.hero_cue_*). Os dois entrarem juntos economizaria 2
segundos e jogaria fora a apresentação inteira — o ponto é justamente
anunciar UM, depois o OUTRO.

O lado AZUL é sempre o da esquerda dos dois lados da rede (a tela não
espelha por quem está olhando — ver TurnZeroScreen._build_splash), então a
ordem da apresentação é a mesma nas duas máquinas, e cada uma toca a própria
voz localmente. Som de UI não vira `record_sfx`: quem sabe a fase são os
dois (mesma razão de _play_phase_sound).
```

<a id="phase-elapsed"></a>
## `_phase_elapsed`

```
Segundos desde o começo da FASE atual — o avesso de _ratio(), que conta o que
falta. Vale no cliente também: lá o span é o tempo que o host disse faltar
quando a fase chegou, então "desde o começo" é sempre desde o começo do que
ESTE lado viu.
```

<a id="screen-alpha"></a>
## `_screen_alpha`

```
0..1 — quanto da tela de abertura ainda está no ar. Ela esmaece no COMEÇO da
preparação (ver TurnZeroTuning.outro_seconds) em vez de sumir de um frame pro
outro. O tabuleiro já está clicável enquanto ela apaga — quem libera o clique
é a fase, não a opacidade (ver TurnZeroScreen.update, mouse_filter).
```

<a id="vs-intro"></a>
## `_vs_intro`

```
0..1 — a entrada do "VS" (2026-09-03, pedido do usuário: "tira ele do início
e faz ele aparecer só quando o som do tambor tocar"). Ele agora é a
PONTUAÇÃO da apresentação: Zarak entra, tambor + VS, Gorlas entra. Antes ele
já estava lá desde o primeiro frame, o que estragava as duas coisas — o VS
não tinha momento, e a chegada do segundo herói não tinha resposta.

Com o tambor desligado (hero_drum_seconds == 0) o VS volta a nascer pronto:
sem batida pra marcar a entrada, esconder o VS seria só sumir com ele.
```

<a id="lock-at"></a>
## `_LOCK_AT`

```
A partir desta fração o letreiro TRAVA no evento sorteado e o baú assenta —
o resto do tempo é o baú cheio parado, antes mesmo de a fase de resultado
começar. Sem esta folga, o nome mudaria no exato frame da troca de fase e o
sorteio pareceria cortado em vez de terminado.
```

<a id="bloco-21"></a>
## `bloco-21`

```
UM TIQUE POR NOME QUE VIRA. Sai da MESMA contagem que troca o texto, então
o som cai exatamente no frame da virada — e, como o letreiro desacelera,
os tiques rareiam junto sem nenhuma regra de áudio própria. É isso que faz
o ouvido sentir a freada; a roleta ficava muda até parar (achado do
usuário 2026-09-03: "senti falta de um som pro sorteio do baú").
```

<a id="reveal"></a>
## `_reveal`

```
0..1 — a troca do BAÚ pelo PRÊMIO, assim que o sorteio para. Zero antes de
parar; um depois de REVEAL_SECONDS. Serve host e cliente igual: os dois
chamam _settle() (o cliente por apply_net quando a fase adiantada chega),
então os dois têm o instante.
```

<a id="skip-intro"></a>
## `skip_intro`

```
───────────────────────────── ENTRADA ─────────────────────────────
Não existe PULAR a abertura por toque: era invenção minha na 1ª versão e o
usuário mandou tirar. O único clique da tela é o PRONTO da preparação — o
resto do tempo o Blocker só come o toque pra ninguém mexer no tabuleiro
antes da hora.
PULAR A ABERTURA com a tecla P (2026-09-07, pedido do usuário: "pra eu não
ter que ficar assistindo SEMPRE a intro"). Corta a apresentação e o
caça-níquel e cai direto na PREPARAÇÃO — a tela de posicionar a primeira
torre. Não é um "desligar": _enter("prep") passa pelo _settle() normal, então
o evento continua sorteado e escrito em game.turn_zero_event_id.

O CLIENTE online não pula: quem manda na fase é o host (a fase viaja no
retrato — ver apply_net). O host pulando leva o cliente junto, que é o
comportamento certo.

Devolve TRUE se realmente pulou (o chamador engole a tecla nesse caso).
```

<a id="bloco-24"></a>
## `bloco-24`

```
O SORTEIO DO HOST chegou e é outro. Até aqui este lado estava usando o
sorteio LOCAL de segurança feito em setup() — inclusive pra montar o
ícone do prêmio na tela. Ele precisa ser refeito, senão o cliente
revela um evento e recebe outro no tabuleiro.
```

<a id="bloco-25"></a>
## `bloco-25`

```
Cada fase nova recomeça o relógio LOCAL do cliente a partir do tempo
que o host disse faltar — nunca do timestamp do host (relógios
diferentes em máquinas diferentes; é a mesma regra de
reveal_seconds_left/freeze_seconds_left no retrato).
```

<a id="draw-from"></a>
## `_draw_from`

```
───────────────────────────── SORTEIO ─────────────────────────────
Sorteio por PESO (ver TurnZeroEntry.weight). Peso total zero cai na
primeira face — é o caso degenerado de alguém zerar todos os pesos no
Inspector, e prefiro uma partida com evento previsível a uma sem evento.
```

<a id="prep-early-out"></a>
## `_blue_sealed_prep_order` / saída antecipada da preparação

```
2026-09-09: a faixa "PREPARACAO" (título + barra + botão PRONTO) foi
REMOVIDA (ver turn_zero_screen._build_prep). O aviso virou a placa "ERGA SUA
TORRE" no halo (build_call_plaque.gd) e o tempo virou o contador regressivo
ao lado dela (prep_seconds_left; prep_seconds subiu 12 -> 20 no .tres).

Sem o PRONTO, o único jeito da preparação acabar era o timer de 20s. O
usuário posicionava a torre e ficava olhando 20s de tela parada — "parece
que travou, não passa o turno". Então tick() ganhou uma saída extra: no
SOLO, `_blue_sealed_prep_order()` (ordem selada em queued_order) termina a
fase na hora, como o PRONTO fazia. Desde 2026-09-19, quando a ordem selada é
uma construção real com ouro suficiente, ela também é CONCLUÍDA neste
instante: a torre aparece pronta, o custo é cobrado e a fila é limpa antes da
batida 1. Não há motivo para mostrar o herói construindo a primeira torre,
porque ainda não existe carga de INTERROMPER relevante. Ordens sem ouro
suficiente continuam no caminho antigo de ordem pré-marcada.

ONLINE, RESOLVIDO EM 2026-09-23 (relato do usuário: "pq tem que ficar
esperando cerca de 5 segundos apos os dois players colocarem a primeira
torre?"). Era o resto dos 20s correndo INVISÍVEL: assim que o jogador ergue a
torre, `_built` desliga `build_call_active()` e o contador regressivo some
junto da placa — a tela fica parada sem dizer o que se espera.

A causa: `peer_done` só era verdade fora do online ou na partida de ensino
(`TeachingPuppet.peer_is_ready`), então nenhuma das duas saídas antecipadas
servia pro online e sobrava o `now >= _phase_until_ms`. O PRONTO, que era o
sinal do cliente, tinha saído com a faixa em 2026-09-09.

Agora `_peer_sealed_prep_order()` entra no `peer_done`: **só o HOST responde**
(a fase é dele; o cliente recebe `done` pelo retrato em `apply_net`), e ele
aceita tanto `red_ready` (PRONTO/PASSAR, via `set_peer_ready`) quanto
`net_match.client_committed_this_beat()` — a ordem de tabuleiro que o cliente
mandou na abertura, carimbada em `NetMatch._on_order_received`. Os dois
construíram, a preparação fecha na hora; um só construiu, o timer continua
valendo como prazo.
```
