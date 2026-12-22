# Notas de `scripts/towers/tower_forge.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_forge.gd — pedaço de tower_system.gd (quebra de 2026-09-09): a TORRE
NEUTRA FORJA e só ela. Recarga, animação de martelada, alcance em grids,
alvo mais perto, o golpe, a queimadura e a fagulha que voa.

A Forja é a exceção de quase toda padronização de torre (alcance em
círculo, dono neutro, nível 4) — juntar tudo num arquivo só deixa isso
explícito em vez de espalhado.
```

<a id="forge-cooldown-left"></a>
## `_forge_cooldown_left`

```
TORRE NEUTRA FORJA (ver _update_forge_tower). Só age quando CAPTURADA:
`_forge_cooldown_left` = segundos até a próxima martelada; `_forge_swing` =
{started, fired} enquanto a animação `martelando` está tocando. Sem dono a
forja fica em `idle` e nada disso roda.
```

<a id="forge-cooldown"></a>
## `FORGE_COOLDOWN`

```
Recarga entre marteladas e quanto dura a animação `martelando` (6 frames a
speed 15 ≈ 0.4s). O golpe sai no 5º frame (índice 4).

BUFF LEVE 2026-08-30 (pedido do usuário: "eu havia nerfado muito ela, acho
que podemos voltar alguma coisinha"). Duas devoluções pequenas, nenhuma
desfazendo o nerf de 2026-08-29 por inteiro:
  1. a martelada volta a existir a partir do NÍVEL 2 (estava só no 3 — como
     a Forja só chega ao nv3 na virada 35, ela passava mais de meia partida
     sendo enfeite pra quem a segurava);
  2. a recarga passou a cair por nível em vez de ser fixa em 2.2s, então
     evoluir a Forja aparece no ritmo dela, não só no dano.
O que continua nerfado: o reforço +1 nível ainda sai de UMA torre só, e a
tropa da Forja ainda tira 1 de núcleo.
```

<a id="forge-cooldown-by-level"></a>
## `FORGE_COOLDOWN_BY_LEVEL`

```
O nível 4 martela quase 3x mais rápido que o nível 1 — ver o comentário de
CENTRAL_TOWER_SPEED_BY_LEVEL no match: este degrau existe pra DECIDIR uma
partida travada, não pra ser mais um passinho. 2026-09-06, pedido do usuário
("bufa mais a torre neutra no nível 4, não tô vendo muita diferença"): o
nv4 saiu de 1.4 -> 1.0 (recarga), 6 -> 10 (dano) e ganhou queimadura mais
longa/forte (ver FORGE_BURN_*_BY_LEVEL) + um 3º corpo na leva (FORGE_PULSE_BATCH).
```

<a id="forge-attack-min-level"></a>
## `FORGE_ATTACK_MIN_LEVEL`

```
Nível a partir do qual a Forja capturada martela. Abaixo dele ela é só
objetivo passivo (buff de lane + reforço), parada em `idle`.
2026-09-01 (pedido do usuário: "já podemos buffar de novo a forja" — volta
ao design original de 2026-08-29): martela desde o nível 1.
```

<a id="forge-damage-by-level"></a>
## `FORGE_DAMAGE_BY_LEVEL`

```
Alcance da martelada, em GRIDS. NÃO é um número solto (era 5.0, ~1 grid a
MAIS do que o tapete laranja mostrava — queixa do usuário 2026-08-29): é o
MESMO alcance que o overlay desenha pra forja, convertido de pixels pra
grids. A forja é a torre NEUTRA, a única exceção da padronização de alcance
de 2026-08-30 — ela continua com o círculo de game.NEUTRAL_TOWER_RANGE em
vez do quadrado das outras. Ver _forge_range_grids().
Dano da fagulha por nível da forja. Níveis 2 e 3 usam (ver
FORGE_ATTACK_MIN_LEVEL); a entrada 1 fica de reserva.
```

<a id="update-forge-tower"></a>
## `_update_forge_tower`

```
TORRE NEUTRA FORJA — ferreiro autômato. SEM DONO ou CAPTURADA nv1-2: só
`idle` (não ataca — ver o gate abaixo, pedido do usuário 2026-08-29).
CAPTURADA nv2+: alterna `idle` <-> `martelando` no cooldown; toca `martelando`
mirando o inimigo mais perto na faixa central e no 5º frame (FORGE_HIT_FRAME)
cospe a fagulha em brasa (dano + "queimando"). Laço próprio, fora do
despacho genérico de tiro de torre.
```

<a id="forge-level"></a>
## `forge_level`

```
Sem dono / selada / abaixo de FORGE_ATTACK_MIN_LEVEL: forja parada em
idle, não ataca. 2026-08-29 a martelada tinha subido pro nível 3 (segurar
a Forja no nv1-2 já dava reforço grátis + marcha); 2026-08-30 voltou pro
nível 2, ver o comentário de FORGE_COOLDOWN. Nv1 = só objetivo passivo.
```

<a id="bloco-9"></a>
## `bloco-9`

```
APAGÃO do lado que a capturou (ver game.blackout_hits / blackout_shield.
gd): a Forja cala junto, e volta pro idle como qualquer torre apagada.
Antes quem barrava era o `if not blackout` que envolvia a chamada inteira
em TowerCombat._update_tower_attacks — global, sem dono.
```

<a id="muzzle"></a>
## `muzzle`

```
Recarga pronta: só martela se há inimigo no alcance (em GRIDS).
Origem do projétil = o pé da forja na tela (node da torre), que a gente
SABE que está posicionado certo (é o que renderiza). A posição do node
Smith dentro da cena pode estar deslocada.
```

<a id="forge-range-grids"></a>
## `_forge_range_grids`

```
Alcance da forja em GRIDS, travado no MESMO valor que o overlay laranja
desenha pra ela (ver _tower_range_cells: a torre neutra é a exceção da
padronização de 2026-08-30 e continua com o círculo de
game.NEUTRAL_TOWER_RANGE). Assim tiro e desenho batem sempre.
```

<a id="forge-reinforcement-bonus-team"></a>
## `_forge_reinforcement_bonus_team`

```
"blue"/"red" se esse time segura a Forja e ela JÁ acordou (nível >= 2) e não
está selada — senão "". Nível 1 dá só a martelada (o buff de marcha de quem
segurava a Forja foi REMOVIDO 2026-09-26: torre complexa demais). Nível 2+: UMA torre do
dono (a mais perto da Forja) solta reforço +1 nível — era em todas, virava
exército inteiro um tier acima (nerf 2026-08-29). Ver _spawn_tower_reinforcements.
```
