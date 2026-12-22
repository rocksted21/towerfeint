# Notas de `scripts/troops/troop_core_approach.gd`

<a id="cabecalho"></a>
## `cabecalho`

Pedido do usuário (2026-09-16): "quando uma tropa chega pra pontuar eu quero
que ela caminhe literalmente para o núcleo — temos até um Area2D nas cenas do
núcleo que é exatamente pra isso".

O que estava errado: a linha de chegada (`TroopPathing._score_goal_x`) já
lia a COLUNA da borda do HitBox (ver `core_hitbox.gd`), mas só no eixo x. A
altura continuava sendo a do trilho da faixa (`TroopBandLock`), e o
afunilamento vertical `_core_funnel_offset` nunca foi chamado por ninguém
depois da quebra modular. Resultado: a tropa pontuava alinhada ao núcleo em
x, mas uma faixa acima/abaixo dele.

Como funciona agora (`TroopCoreApproach`):
- `approaching` — tropa no campo largo, sem briga, com o HitBox nascido e a
  menos de `approach_cells` da borda dele: entra na reta final.
- `steer` — chamado em `_drift_inside_wide_lane` no lugar do trilho: a altura
  anda em direção ao centro do HitBox a `rows_per_sec`. A coleira NÃO vale
  aqui (o núcleo é um só pras duas faixas); `TroopBandLock.apply` é pulado.
- `hold_x` — o x não passa da borda do HitBox enquanto o corpo não tocou,
  senão a tropa atravessava o núcleo procurando a altura.
- `touching` — pontua (`_score_on_core`) só quando `_troop_world_position`
  cai dentro do retângulo do Area2D crescido por `touch_margin_pixels`.

Na zona final, a chegada vence as rotas de assombração do Fantasma, flanco da
elite e desvio de combate. Elas são encerradas ao entrar na aproximação para
que a tropa não atravesse nem fique rodando na entrada do núcleo.

Sem HitBox em cena (primeiros quadros, ou nó renomeado) tudo cai no caminho
antigo: coluna de chegada + coleira.

Knobs em `res://tuning/troop_core_approach_tuning.tres`.
