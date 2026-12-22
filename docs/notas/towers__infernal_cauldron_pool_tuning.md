# Notas de `scripts/towers/infernal_cauldron_pool_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
infernal_cauldron_pool_tuning.gd — tuning da POÇA DE LAVA da Fornalha de
Ossos (infernal, melee_especial), num Resource editável pelo Inspector
(regra do projeto: valor de ajuste vira .tres, não const em código).
Instância padrão em res://tuning/infernal_cauldron_pool_tuning.tres.

2026-09-05, pedido do usuário: "o tile é um cultista no grid de cima que
reza e quando ele reza sai o projétil do caldeirão no grid abaixo... tenho
um tile animado que fica saindo borbulhas de fogo do chão, que acha da
gente usar isso pra deixar essa torre mais característica de caldeirão?
talvez o projétil onde estacionar deixe essa lava".

SEM QUEIMADURA E SEM DANO DE IMPACTO (2026-09-05, 2ª rodada — "nerf!! tá
muito forte!! vamos tirar o burn! e vamos tirar o dano pontual dela, vamos
fazer com que cause dano DOT em quem estiver em cima ou passar em cima").

A torre inteira virou UMA coisa só: o chão. A borbulha não machuca mais
ninguém ao cair (o pouso é só teatro — estouro, som e lampejo) e a poça não
acende mais o status "queimando" de ninguém. Quem estiver em cima de uma
poça perde vida direto, por tique, enquanto estiver lá.

Isso volta a respeitar ao pé da letra a decisão de 2026-08-29 ("remova o
efeito de burn da torre elite infernal, ela não pode causar burn"): esta
torre não toca mais no sistema de fogo. Nada de stack, nada de pulo pro
vizinho, nada de estouro do 4º stack, e — o que motivou este nerf — nada de
adiantar um degrau da escada de explosão do resto do exército Infernal.

O QUE ESCALA POR NÍVEL é a QUANTIDADE de poças, nunca a força delas (mesma
regra do resto do time infernal). O nível não mexe em nenhum número deste
arquivo: ele mexe em "shots" (1/2/4 borbulhas por rajada, ver
INFERNAL_CAULDRON_STATS) e no cooldown genérico (1,5s no nível 1, 1,0s nos
outros dois). Com pool_duration fixo, isso sozinho dá a progressão:

  poças vivas ~= shots * (pool_duration / cooldown)
    nível 1 ->  1 * (3.5 / 1.5) ~=  2 poças    brasas soltas
    nível 2 ->  2 * (3.5 / 1.0) ~=  7 poças    o corredor esquenta
    nível 3 ->  4 * (3.5 / 1.0) ~= 14 poças    o chão pega fogo

Quanto tempo a poça fica no chão depois que a borbulha pousa.

Foi 4s, virou 8s ("pode ficar mais tempo no chão, duas vezes mais") e caiu
pra 3.5s no nerf — com 8s o chão virava um carpete permanente de lava e o
teto max_live_pools era quem definia a aparência do efeito, o que é o
sintoma de um número errado. Encurtar aqui é o que faz a diferença entre os
níveis APARECER (ver a conta de poças vivas no cabeçalho): com a poça
durando pouco, quem atira mais rápido tem mais chão aceso ao mesmo tempo.
```

<a id="pool-radius"></a>
## `pool_radius`

```
Raio (em GRIDS) do que a poça pega. 0.6 é pouco mais de meia célula: quem
está EM CIMA dela queima, quem passa na fileira do lado não. Subir isso
acima de ~1.0 faz uma poça só cobrir a lane inteira — é o principal botão
de "apelão" desta torre, mexa com cuidado.
```

<a id="pool-dot-interval"></a>
## `pool_dot_interval`

```
O DOT: de quanto em quanto tempo a poça cobra, e quanto ela cobra.

ESTE É O BOTÃO DE BALANCEAMENTO DA TORRE — desde o nerf, é o único dano que
ela causa no jogo inteiro. Com 1 a cada 0.5s, ficar parado na lava custa 2
de vida por segundo; atravessar uma poça andando custa 1 ou 2. Meio segundo
é a mesma cadência do DOT de fogo do jogo (BURN_TICK_INTERVAL), então o
ritmo dos números saindo da tropa é o mesmo que o jogador já conhece.

Não precisa ser por frame: quem entra na poça começa a pagar no máximo um
tique depois de pisar.
```

<a id="max-live-pools"></a>
## `max_live_pools`

```
Teto de poças vivas no campo ao mesmo tempo (as duas torres somadas). Não é
balanceamento, é cinto de segurança de performance: passando disso, a mais
VELHA some pra dar lugar à nova.

Subiu de 16 pra 28 no nerf, e isso NÃO é um buff: com pool_duration em 8s o
teto vivia estourado e era ELE que decidia quantas poças apareciam na tela,
em vez do nível da torre. Quem regula a densidade agora é pool_duration; o
teto voltou a ser só a rede de segurança que ele devia ser (dois caldeirões
nível 3 chegam a ~28 poças, e é aí que ele encosta).
```

<a id="bloco-5"></a>
## `bloco-5`

```
--- Aparência ----------------------------------------------------------
NÃO MORA AQUI. Cor, tamanho, quantidade e posição das bolhas, o brilho e as
fagulhas são nós de verdade em res://scenes/effects/PocaLavaInfernal.tscn —
edite lá, no olho (pedido do usuário 2026-09-05: "cadê o node de particles
lá? assim fica difícil editar"). As 13 variantes do tileset estão todas
carregadas no SpriteFrames da cena: pra dar outra cara a uma bolha, é só
trocar `animation` no Inspector dela.

Sobram aqui só os dois tempos que não dá pra desenhar no editor:
```
