# Notas de `scripts/match/comeback_lane_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

> **Atualização 2026-09-15:** os controles de fração, cadência e bônus do Altar
> foram removidos. A faixa não tem produção independente: cada reforço de
> torre da zona adjacente continua saindo no campo e também é copiado para a
> faixa nova.

<a id="cabecalho"></a>
## `cabecalho`

```
comeback_lane_tuning.gd — números ajustáveis da "lane de virada" (ver
comeback_lane_system.gd) num Resource próprio, editável pelo Inspector sem
mexer em código (regra do projeto: valor de tuning vira .tres, não const
espalhado pelo script). Instância padrão em
res://tuning/comeback_lane_tuning.tres, carregada via preload em
comeback_lane_system.gd — igual ao BiomePalette (scripts/lighting/
biome_palette.gd) em res://scenes/lights/biome_palette.tres.

2026-09-01, pedido do usuário: partida empatada depois de uns 8min precisa
de mais uma via de pressão. Nenhum destes números foi jogado/testado ainda
(a regra do projeto é nunca rodar o jogo pra "economizar tokens") — são
chutes de partida, o Inspector é justamente pra ajustar sem precisar de
código novo depois de testar de verdade.
```

<a id="trigger-seconds"></a>
## `trigger_seconds`

```
Segundos de partida (relógio de PAREDE, ver
arcane_feint_match._match_elapsed_seconds) até a lane de virada abrir.
2026-09-04 (pedido do usuário, depois de subir o ouro/turno de 5 pra 10 e
ver o late game encolher de 9-12min pra 6-8min): 4 min = 240s. Era 8min
(480s) quando o teto de partida era 15min; com o teto agora em 7min
(ver match_time_limit_seconds abaixo) 8min nunca chegava a abrir.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Quanto do que as TORRES de um time acabaram de produzir no campo o portal
dele repete na faixa, na mesma batida (0.5 = metade). É aplicado TIPO A TIPO
(2026-09-03, pedido do usuário: "se eu tenho 4 porrada no campo, saem 2
porrada na faixa") — ver _tick_portal_spawn / game.last_beat_tower_spawns_
by_type. O spawn do campo NÃO muda: a faixa é produção A MAIS, não um pedaço
tirado dali.

Pedido do usuário 2026-09-01, depois de duas tentativas erradas: primeiro a
faixa foi PAGA (ordem de ritual gastando ouro — vetada: "não está bom ter que
ficar colocando dinheiro ali", e cobrava mais caro justamente de quem está
perdendo); depois virou um número fixo por batida — vetado também, porque na
prática só dividia a mesma tropa em dois lugares. "Mantenha o spawn original
e mande pelo menos metade do que tem lá nessa nova lane."

Ser uma FRAÇÃO, e não um número, é o que faz a faixa escalar junto com a
partida: quem tem 6 torres vê a faixa encher, quem tem 1 vê um fio. E a
conta arredonda PRA CIMA (ver _tick_portal_spawn), pra uma torre só nunca
resultar em zero corpo na faixa.
```

<a id="portal-includes-special"></a>
## `portal_includes_special`

```
A ESPECIAL entra na faixa? Fica de fora por padrão: uma especial na faixa
toda batida empilha rápido (mesmo motivo do teto "1 especial vivo por lane"
do campo, ver tower_system._spawn_tower_reinforcements). Ligar aqui pra
testar se cabe — decisão que o usuário deixou pendente de teste
(2026-09-03). Ver ComebackLaneSystem._tick_portal_spawn.
```

<a id="neutral-tower-reinforcement-per-beat"></a>
## `neutral_tower_reinforcement_per_beat`

```
Corpos EXTRA por batida que o dono do Altar (torre neutra) ganha no portal
dele, somados à fração de cima, enquanto segurar o Altar
capturado (pedido do usuário: "dar mais valor à torre neutra"). Separado do
fluxo base pra dar pra tunar os dois sem depender um do outro.
```

<a id="bloco-6"></a>
## `bloco-6`

```
Zoom da câmera enquanto a faixa de virada está aberta (ver
ComebackLaneSystem._begin_reframe). O tabuleiro do campo único já ocupa as 8
fileiras inteiras no zoom de repouso (game.CAMERA_ZOOM_CLASSIC = 2.0, que
enquadra 8 fileiras exatas num viewport de 540px) — as 2 fileiras novas só
cabem AFASTANDO. 1.6 é a conta pra 10 fileiras com a mesma margem que as 8
tinham; subir isso volta a cortar a faixa, descer deixa o sprite menor à toa.

É o único lugar do jogo que muda o zoom de repouso. O usuário já recusou
afastar a câmera no mapa CLÁSSICO (ver CAMERA_ZOOM_CLASSIC em
arcane_feint_match.gd, "ficou pequeno demais"); aqui é diferente por decisão
dele mesmo — abrir 1 faixa só, e afastando, foi o que sobrou de aceitável
depois do teste visual de 2 faixas de uma vez.
```

<a id="match-time-limit-seconds"></a>
## `match_time_limit_seconds`

```
── FIM POR TEMPO ──
Minutos de relógio de PAREDE até a partida acabar sozinha. Era 15min (900s,
pedido do usuário 2026-09-01); caiu pra 7 min = 420s em 2026-09-04, mesmo
pedido que trouxe o ouro/turno de 5 pra 10 — o late game passou a fechar em
6-8min de verdade, então o teto de 15min tinha virado papel. Vence quem
tiver MAIS vida no núcleo; vidas iguais = EMPATE. Ver
scripts/match/match_time_limit.gd e o cronômetro REGRESSIVO em
scripts/ui/match_clock_dock.gd (conta pra baixo a partir deste
número, não mais pra cima).

Mora aqui, junto do gatilho da faixa de virada, e não numa Resource própria,
porque os dois números são o MESMO remédio pro mesmo problema ("jogo sem
fim") e precisam ser lidos um ao lado do outro: a faixa abre perto dos 4min
pra destravar o empate, e este é o teto que garante que a partida acaba
mesmo se ela não destravar. Mexer num sem olhar o outro é como se erra o
ajuste.
```

## enabled

2026-09-24: a faixa de virada (a 3ª lane que abria na virada 15) saiu do jogo
a pedido dele — "vamos tirar essa lane adicional... deixar apenas as duas lanes
mesmo, simplificar". Com a dock virando anel no tabuleiro, as 2 colunas de cada
lado viraram a BASE do herói (ver docs/notas/heroes__base__hero_base.md), e a
partida já acaba na virada 20 pela vida do núcleo, então a faixa não fazia
falta pro desempate. `enabled = false` no .tres; todo o código (aviso, zoom da
câmera, pulo do núcleo, IA) ficou intocado e volta ligando a chave.
