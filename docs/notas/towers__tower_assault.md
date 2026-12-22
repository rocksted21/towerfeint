# Notas de `scripts/towers/tower_assault.gd`

<a id="cabecalho"></a>
## `cabecalho`

HERÓI ATACA TORRE — core novo decidido com o usuário em 2026-09-26, depois de
tirar a fase de planejar e o MENTIR ("to sem rumo... preciso de uma direção").
As regras que ele fechou, uma por uma:

- Tocar na torre do rival abre o ANEL (o mesmo do EVOLUIR), com **ATACAR**.
  Por enquanto só "atacar simples"; o anel vai ganhar outras opções depois.
- O herói anda até o lado da torre e fica **batendo X segundos**, tirando
  X de vida. **Sem barra de "carregando" e sem time stop**: "tem uma hora
  que fica muita informação na tela". A leitura é o próprio herói batendo e
  a barra de vida da torre descendo.
- **ATACAR custa 2 de mana** (era 1 até o playtest de 09-26, ver `#pre-aviso`), cobrada quando o PRÉ-AVISO começa (não no toque).
- **INTERROMPER continua só cortando obra** — ele não corta o ataque. Quem
  defende a torre é o **ESCUDO** (2 de mana, ver `tower_health.gd`).
- Torre a zero vira **ruína**: sai do tabuleiro, para de soltar tropa, e a
  casa volta livre pro DONO construir o que quiser (cada um só constrói do
  seu lado, "isso desde sempre foi assim").

Números (todos no Inspector, `tuning/tower_assault_tuning.tres`):
`attack_seconds` 6, `attack_damage` 0.5 (dois ataques derrubam),
`attack_cost` 2, `shield_cost` 2, `shield_seconds` 6. Propostos por Claude,
ainda não jogados.

### Por que NÃO é ritual

O caminho óbvio era virar um tipo de projeto (`blue_project`), como o
PROFANAR antigo. Não foi, de propósito: projeto herda o andaime da obra, a
barra de cast, o CastRing, o rótulo "CASTANDO", a pausa/decaimento e — o pior
— vira alvo do INTERROMPER (`interrupt_target_for_cell` aceita qualquer
projeto inimigo). O usuário pediu exatamente o contrário. Então o ataque mora
aqui, com estado próprio (`_attacks`), e só pega carona no que já anda:

- a ORDEM `"assault"` passa pelo caminho de sempre (`_plan_at` → fila →
  `live_orders` → `RitualOrders.begin_order` → `begin()` aqui);
- o herói anda pelo `_set_path` e, ao chegar, `finish_order` chama `arrive()`;
- `hero_is_idle` responde false enquanto ele bate (senão voltava pra casa);
- o golpe na tela é o MESMO ataque em laço do ritual (render_heroes /
  match_effects perguntam `hitting()`).

### Quando o ataque acaba

Tempo cheio, torre caiu, torre saiu (vendida/enviada), herói saiu da célula,
recebeu outra ordem (ordem ativa ou caminho), ou ficou atordoado. Nada disso
devolve a mana.

### Online

HOST decide tudo. O cliente manda `client_send_click("assault", cell)`, o
host traduz em `_translate_intent` e o `live_orders` põe pra rodar. No retrato
vão `asl_b`/`asl_r` ([alvo.x, alvo.y, pé.x, pé.y]) pro cliente desenhar o
golpe, e a faísca da pancada passa por `HeroUltimateFx.spawn` (já grava pro
cliente). Nada disso é segredo: a plateia pode ver.

### Ainda falta

- Tocar na torre do rival abria a ficha dele; agora abre o anel do ATACAR.
- Evoluir NÃO cura a torre: mantém a % e o nível ganha vida (2026-09-28,
  ver `towers__tower_health.md#vida-por-nivel`).
- A faísca da pancada é a do hit das tropas de cada herói
  (`hit_fx_by_hero`), trocável no Inspector.

<a id="ia"></a>
## IA (`scripts/rituals/ai_tower_assault.gd`, 2026-09-26)

Pedido: "faz a IA atacar minha torre também". A cada pensada da IA
(`ai_think_seconds`, 2,5 s, em `live_orders._try_red`), ANTES da escolha de
sempre: se ela tem mana pro ataque + `ai_keep_mana` (2, a reserva pro
INTERROMPER), rola `ai_attack_chance` (35%) e manda o herói na torre azul mais
ferida — desde 09-28 em vida de verdade, `life × level_life` (empate: a mais perto dele; torre com escudo fica por último). Batendo,
ela não pensa em outra jogada até o ataque acabar. `ai_attacks = false` desliga.

ESCUDO da IA (`scripts/rituals/ai_tower_shield.gd`): quando o herói azul começa
a bater numa torre dela, ela decide UMA vez por ataque (`ai_shield_chance`,
60%) se defende; se sim, ergue depois de `ai_shield_delay` (1,5 s) de pancada,
se tiver a mana. `ai_shields = false` desliga. Só na partida contra a IA (no
online o vermelho é gente).

<a id="pre-aviso"></a>
## Pré-aviso + custo 2 (playtest de 2026-09-26)

Ele jogou: "recuperação de mana muito rápida, dá pra spammar ATACAR sem parar"
e "falta um pequeno pré-aviso de que algo vai ser feito... ta mto rapido".
Decidido: `attack_cost` 1 -> **2**, `hero_mana_tuning.seconds_per_pip` 5 -> **10**
(a mana toda, INTERROMPER e ESCUDO incluídos, enche na metade da velocidade), e:

- **PRÉ-AVISO** (`warn_seconds`, 1,5 s): clicou ATACAR, a mana sai e o herói
  FICA PARADO; a linha tracejada de rota (a de sempre, `_draw_active_routes`) já
  corre do herói até o lado da torre e o `RouteMarker` pousa nela. Acabou o
  tempo, ele sai andando. Vale pros DOIS lados: quem defende vê e ainda tem
  tempo de erguer o ESCUDO (sai na hora). `0` = sem aviso (sai na hora, como antes).
- A ordem `assault` fica ativa o tempo todo (`blue_active`), então nada volta
  o herói pra casa nem aceita outra ordem no meio. Se outra ordem tomar o lugar
  ou a torre sumir no aviso, cancela SEM devolver a mana.
- Estado em `_warn` (host). Online: `asw_b`/`asw_r` = [dest.x, dest.y] no
  retrato; o cliente monta a linha com `warn_path()`.
- A IA: precisa de `attack_cost + ai_keep_mana` = 4 pips, e cada pip agora leva
  10 s — ela ataca bem menos. Se ficar passiva demais, baixar `ai_keep_mana`.
- Não mexi na velocidade do herói (`HERO_STEP_TIME`, 3x mais rápido).

Backup: `../backups/ataque-2-manas-aviso-2026-09-26/`. Não conferido rodando.

<a id="carregar"></a>
## CARREGAR (2026-09-29)

O padrão virou o ATAQUE CARREGADO: ergue, segura energizando e solta UMA pancada em
`attack_seconds`; escudo antes dela salva tudo. Os golpes picados (`attack_idle_seconds`,
`_hit_count`) só valem com `charge_enabled = false`. Ver `towers__assault_charge.md`.

<a id="defesa-em-pessoa"></a>
## DEFESA EM PESSOA (2026-09-29)

Com `guard_enabled`, a pancada do ataque carregado checa `TowerGuard.keeper_of(alvo)`: herói rival
de guarda do lado = sem dano, faísca no escudo dele. `struck()`/`stand_of()` servem ao guarda.
Ver `towers__tower_guard.md`.

<a id="so-norte-sul"></a>
## Só norte/sul (2026-09-29)

Ele: "herói atacando tá mirando no grid vazio... põe ele alinhado à torre" e "deixa os ataques
laterais dormentes, só sul e norte". `_vertical_stand`: casa colada em cima/embaixo do corpo da
torre, do lado da lane (perto do meio do mapa), na coluna da torre. Sem casa livre = sem ataque
("sem espaço"). Chave `assault_vertical_only` (false = volta o `_find_free_adjacent_cell` de antes).
Com isso o defensor (`tower_guard._face_cell`) pousa entre os dois — em cima da torre.
Backup: `../backups/hit-stop-2026-09-29/tower_assault_antes_vertical.gd`. Não conferido rodando.
Ajuste (mesma tarde, "tem que ver o norte"): a ARTE da torre fica na fileira de BAIXO da zona nos
dois lados (sul: arte na 7, norte: arte na 1). "Colado na zona" deixava o sul com 1 casa vazia e o
norte colado na arte. Agora `_vertical_stand` mira `pé da arte ± 2` pro lado da lane (sul 5, norte 3)
— a casa do meio é a do defensor. O laço antigo só entra se essa casa estiver tomada.
Bug do norte (09-29): `arrive` exigia o herói ENCOSTADO no corpo (`_hero_near` alcance 1); no norte
ele para a 2 casas e o ataque morria ("não chegou ao lado da torre"). Alcance 2 agora.

## Dano pelo nível do herói (2026-10-01)

`_damage(team)` = `attack_damage` × `HeroXp.attack_mult` (escada 1 / 1,5 / 2 / 2,5 no
`hero_xp_tuning.tres`): mesmo nível = 2 ataques. ATAQUE que tira vida dá +1 XP ao herói
(`_paid_hit`, uma vez por ataque; quicou no escudo = nada). Ver `match__hero_xp.md#dano`.
