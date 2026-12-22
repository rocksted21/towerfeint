# Notas de `scripts/match/turn_zero/turn_zero_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
turn_zero_tuning.gd — o RITMO da abertura de partida (ver
turn_zero_system.gd), 2026-09-03. Instância padrão em
res://tuning/turn_zero_tuning.tres.

2026-09-03, 2ª passada (depois de o usuário ver a 1ª rodando): a TELA DE
SORTEIO separada foi DESCARTADA. O caça-níquel de dois rolos virou um BAÚ
que abre dentro da PRÓPRIA tela de herói vs herói — o "VS" some em alpha e
o baú entra no lugar dele. Uma tela só, mais aproveitada, e o sorteio ficou
mais lento em todas as etapas ("o sorteio tb está muito rápido").

Nada aqui foi jogado ainda (regra do projeto: o jogo nunca é rodado pra
economizar token — quem testa é o usuário). O Inspector existe justamente
pra ajustar sem código novo.
```

<a id="bloco-2"></a>
## `bloco-2`

```
SPLASH herói vs herói, com o "VS" no meio. Subiu de 1.4 pra 5.0 a pedido do
usuário ("está muito corrido") — e agora ela é a tela principal da abertura,
não uma vinheta de passagem: o sorteio acontece dentro dela.
2026-09-03, 3ª passada: 5,0 -> 8,5 porque a apresentação passou a ter DUAS
falas de nome, uma depois da outra (ver hero_cue_* abaixo) — o splash tem
que caber as duas, e cortar no meio da segunda é pior do que não ter voz.
4ª passada, mesmo dia: 8,5 -> 7,0 depois de o usuário ouvir rodando ("em 4
ficou muito tempo"). O que encurtou foi o VÃO entre os dois nomes, não a
fala: os clipes têm ~4s mas só ~3 são voz, então o segundo nome pode entrar
em cima da cauda de reverb do primeiro sem atropelar nada.
```

<a id="bloco-3"></a>
## `bloco-3`

```
APRESENTAÇÃO DOS HERÓIS (2026-09-03, pedido do usuário): cada herói ENTRA na
tela com um estalo de luz e a voz falando o nome dele (ver AudioManager
.play_hero_name — o clipe é o nó "Nome" dentro de Falas/<Herói> em
AudioManager.tscn; slot vazio simplesmente não toca). O AZUL entra primeiro,
o VERMELHO depois — nunca juntos: são duas apresentações, não uma tela que
aparece pronta.

Segundos, contados do começo do splash. O segundo tem que caber dentro de
`splash_seconds` junto com a fala inteira; sobrando pouco tempo, aumente o
splash em vez de encostar os dois.

Os clipes gravados têm ~4s, dos quais só ~3 são fala e o resto é cauda de
reverb (informação do usuário 2026-09-03). O intervalo começou em 4s, um
clipe inteiro, e o usuário achou parado demais ouvindo rodando — agora são
2,6s: o segundo nome entra por cima da CAUDA do primeiro, que é o que
amarra as duas apresentações em vez de deixar um buraco de silêncio no
meio. Encurtar mais que isto começa a pisar na fala de verdade.
```

<a id="bloco-4"></a>
## `bloco-4`

```
O TAMBOR entre um nome e o outro (2026-09-03, pedido do usuário: "tem um som
de início que é tocado junto com o nome, parece um tambor de lata — acho que
ficaria legal esse mesmo som entre o nome do P1 e do P2, como um som de
combate"). É o MESMO nó UI/LeilaoInicio que já abre o splash: reusar em vez
de arrumar um segundo som é o que transforma os dois toques numa cadência
("tambor, ZARAK, tambor, GORLAS") em vez de dois efeitos diferentes.

Segundos desde o começo do splash, igual às deixas acima. Cai no vão entre
as duas falas — é o buraco que ele existe pra preencher — e um pouco mais
perto do SEGUNDO nome que do primeiro, porque ele também é a chamada dele.

É esta MESMA batida que faz o "VS" entrar na tela (ver
TurnZeroSystem._vs_intro): som e imagem no mesmo instante, senão o soco do
VS vira animação solta. ZERO desliga os dois — sem batida pra marcar a
entrada, o VS volta a nascer pronto junto com a tela.
```

<a id="slow-hero-id"></a>
## `slow_hero_id`

```
─────────────── CADÊNCIA LENTA (um herói fala mais que os outros) ───────────
2026-09-03, pedido do usuário: "condição especial pro slime". A gravação de
nome da Lumali é mais longa que as outras três, e no ritmo normal o tambor
caía por cima dela. Em vez de afrouxar a cadência de TODO mundo por causa de
um clipe (o que deixaria Zarak e Gorlas arrastados), a partida com esse
herói na mesa usa esta cadência mais larga.

Vale quando QUALQUER um dos dois lados for esse herói — o clipe longo atrasa
a apresentação esteja ele à esquerda ou à direita.

`hero_cue_blue_seconds` NÃO tem versão lenta de propósito: a primeira voz
entra no mesmo instante nos dois ritmos (é o que vem DEPOIS dela que precisa
de mais espaço), e um número a menos aqui é um número a menos pra manter
sincronizado com o outro.

Deixar `slow_hero_id` vazio desliga a exceção inteira.
```

<a id="music-track"></a>
## `music_track`

```
MÚSICA da abertura. É o NOME DE UM NÓ MusicTrack em MusicManager.tscn (mesmo
padrão de Partida_Calma/Menu: crie o nó, arraste o mp3 no Inspector) — nada
de caminho de arquivo em código. Nó inexistente = a música da partida
continua tocando por baixo, sem quebrar nada; vazio = nem tenta trocar.
Quando a abertura acaba, a trilha volta pra Partida_Calma (ver
MusicManager.play_match_start).

VAZIO HOJE, de propósito: a `Partida_Calma` já começa a tocar em
game._ready, ANTES da abertura, então a tela nunca fica muda — trocar por
uma faixa própria só faz sentido quando existir um mp3 escolhido pra ela.
Quando existir: crie o nó (duplicando Partida_Calma em MusicManager.tscn),
arraste o arquivo e escreva o nome do nó aqui. Nada mais muda.
```

<a id="bloco-7"></a>
## `bloco-7`

```
RESULTADO: o baú cheio, o nome do evento e — embaixo — A REGRA EM ~5
PALAVRAS. Precisa ser o tempo de LER: é a única explicação que o evento
sorteado recebe na partida inteira.
2026-09-03: 2,6 -> 4,6 a pedido do usuário ("deixe mais 2 segundos ali
naquela tela"). A regra também cresceu de corpo e passou a PISCAR (ver
TurnZeroScreen.RULE_*) — os três ajustes são a mesma queixa: ninguém estava
conseguindo ler o que o evento sorteado faz.
```

<a id="bloco-8"></a>
## `bloco-8`

```
PREPARAÇÃO: o timer curto antes da batida 1 (pedido do usuário 2026-09-03,
"timer curto!" — a alternativa era esperar os dois marcarem pronto, que
trava a partida online se alguém sair). Quem marca PRONTO dos dois lados
sai antes; quem não marca sai quando isto zera.
```

<a id="bloco-9"></a>
## `bloco-9`

```
O SUMIÇO da tela de herói vs herói, em segundos (2026-09-03, pedido do
usuário: "faça a tela sair em alpha, tá muito abrupta a saída"). Ela sai
esmaecendo por cima do tabuleiro, no COMEÇO da preparação — e o tabuleiro já
aceita clique desde o primeiro frame do sumiço, então isto é encenação pura:
aumentar não tira tempo de jogo de ninguém.
```

<a id="bloco-10"></a>
## `bloco-10`

```
Quanto o jogo espera pela PRIMEIRA batida depois que a preparação acaba.
Zero = a batida 1 vira no frame seguinte, que é o pedido do usuário
2026-09-03: "após posicionar a torre o jogo começa, e agora eu aguardo 7
segundos pro próximo turno — esses 7 segundos estão inúteis!". Eram inúteis
mesmo: a preparação JÁ é o tempo de decidir a primeira jogada, então a
espera seguinte era a mesma pausa cobrada duas vezes. Subir isto pra 7
(BEAT_LENGTH) devolve o comportamento antigo.
```

<a id="bloco-11"></a>
## `bloco-11`

```
Qual dos 10 baús da folha (res://tilesets/treasure-32x32-objects-and-icons-
pixel-pack/PNG_n_tiled/chests.png) aparece no sorteio. A folha é 10 colunas
× 4 linhas de 32×32: as COLUNAS são os baús, do mais simples (0, madeira)
ao mais ornamentado (9); as LINHAS são o quanto de tesouro tem dentro
(0 = vazio, 3 = transbordando), e é isso que o sorteio anima — o baú vai
enchendo conforme a roleta desacelera.

Estes são os "uns 6 baús, cada um com visual mais forte que o outro" que o
usuário citou quando falamos do RELICÁRIO. Quando essa face existir, é aqui
que o nível do baú sorteado escolhe a coluna.
```

<a id="prep-lane-dim-color"></a>
## `prep_lane_dim_color`

```
───────── A SOMBRA NA LANE DE COMBATE (ver turn_zero_lane_dim.gd) ─────────
2026-09-05. Durante a abertura o chão por onde as tropas marcham fica na
sombra, e o que continua aceso é a zona de construção: é assim que a
preparação diz ONDE a primeira torre vai, sem mais uma linha de texto.

Multiplica o `modulate` que a camada já tem na cena de terreno. Escurecer e
dessaturar um pouco (em vez de só baixar o valor) separa melhor os dois
chãos em telas de celular com brilho baixo.
```
