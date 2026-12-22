# Notas de `scripts/heroes/hero_skill_call.gd`

<a id="cabecalho"></a>
## `cabecalho`

CHAMADO do Zarak (2026-09-27). Substituiu o PORTAL no mesmo dia — ele: "vai somente jogar as
tropas pras torres matar e deixar o núcleo dele sem defesa" (o portal tirava as tropas do meio,
onde elas seguram as inimigas). Das 4 opções (CHAMADO/PACTO/SELO/MURO) escolheu CHAMADO.
O código do portal está em `../backups/skills-encanto-portal-2026-09-27/portal_removido/`.

- Proposta foi "a próxima onda sai em dobro"; virou **leva extra NA HORA**: a próxima onda só
  vem quando o campo limpa, e o efeito ficaria invisível. Mesmo valor (uma leva a mais).
- Torre: a de nível mais alto; empate = a que alimenta a faixa com mais inimigos. A ESPECIAL
  só se for a única (teto de 1 viva por lane).
- Ele desce na faixa da torre, para na coluna dela (igual ao MAESTRO), vira pra ela
  (`hero_skill_face` up/down) e conjura `call_cast_seconds`; então
  `tower_system._spawn_tower_reinforcements([cell])` + o baque do JUNTAR no chão da torre.
  A leva nasce atrás da base e entra marchando, como na virada.
- Torre caiu/mudou de dono no caminho: ele volta sem chamar. JUNTAR segurando a leva
  (`wave_hold.multiplier` 0): o toque falha com aviso.
- Rede: `call_cell` e `hero_skill_face` viajam na tropa-herói; as tropas novas vêm pelo retrato.
  O baque no chão é só do host (sem `record_*`). Não testado em 2 máquinas.

<a id="visual"></a>
## Visual (`hero_call_marks.gd`, provisório Kenney)

Descendo: CÍRCULO DE FOGO fraco pulsando no chão da torre. Conjurando: o círculo cresce e
acende, RAIO do Zarak até a torre, CHAMAS (`flame_03`) subindo em volta. Tudo no
`hero_skill_tuning.tres` (grupo Chamado). Falta arte: pose de conjurar do Zarak (hoje é o golpe).

<a id="bola-de-fogo"></a>
## Bola de fogo torre → núcleo (2026-09-28, `hero_call_bolt.gd`)

Ele jogou e não entendeu o que a skill fazia: via o raio na torre, mas a leva aparecia lá atrás
do núcleo sem nada ligando uma coisa à outra. Pediu: "o raio sair da torre, ir pro núcleo e aí
spawnar as tropas". Agora, no fim da conjuração, a torre cospe uma BOLA DE FOGO
(`scenes/effects/ZarakCallBolt.tscn`) que voa até `CoreGate.core_world` em `call_bolt_seconds`;
só quando ela chega o host chama `_spawn_tower_reinforcements([cell])` e o baque do JUNTAR sai
NO NÚCLEO (antes era no chão da torre). Torre caiu com a bola no ar = bola chega, leva não.
Cliente vê a bola pelo `record_ultimate_travel` ("utrv", mesmo canal da gosma da FUSÃO); o baque
já viaja como "hwv". `NetMatch.client_process` também chama `hero_skills.tick` para renovar o
círculo da torre a partir dos dados replicados do herói; cada módulo deixa a simulação de jogo
sob autoridade do host. Validação em duas máquinas ainda pendente.

<a id="bola-pra-borda"></a>
## Destino trocado: núcleo -> borda da lane (2026-09-28, v2)

Jogou de novo e achou outra inconsistência: com a bola indo pro núcleo, não dava pra saber
QUAL torre estava mandando a leva (o destino é sempre o mesmo ponto, não diz nada sobre a
origem). Pediu pra amarrar visualmente torre -> leva: a bola agora vai da torre até a BORDA da
própria faixa (`_lane_entry_world`, usa `MarchBand.row_for_band` + `MarchBand.for_tower`, não a
posição exata de cada corpo — só o ponto que representa a faixa). O baque
(`spawn_wave_release_shockwave`) foi junto, sai onde a bola pousa. `CoreGate` saiu do arquivo
(sem outro uso). Protótipo pedido de propósito SEM arte nova do PixelLab — primeiro ele testa
com o Kenney provisório, arte nova só entra se aprovar o conceito. Não testado ainda (nem local
nem online).

<a id="fala-na-conjuracao"></a>
## Fala só na conjuração, não ao sair (2026-09-28, v3)

Jogou de novo: a fala (balão "SOLTEM TUDO!") saía no instante em que apertou o botão, antes do
Zarak sequer chegar na torre — sem ler como conjuração. Pedido: só falar quando ele VIRAR pra
torre e começar a conjurar. `HeroSkills.use()` não chama mais `callout`/`record_skill_callout`
pra `skill_of(team) == "call"`; quem chama agora é `_step()` aqui, no exato instante em que
`_phase` vira `"cast"` (mesmo instante de `hero_skill_cast = true`). Só muda o CHAMADO — os
outros três (TAMBOR/ENCANTO/FUSÃO) continuam falando na hora de sair, como antes.

Junto, corrigido um regressão da pose: a conjuração dele estava caindo na pose genérica
`skill_side` (`hero_skill_frames.gd`, só existe de lado) em vez de olhar pra torre pelo
`hero_skill_face` (up/down). Ajustado em `HeroLaneUnit._drive_pose`: CHAMADO (é o único hero
skill com `hero_skill_face` na tropa) sempre usa o modo `"attack"` em vez de `"skill"`, porque
`attack_up`/`attack_down` já existem em `infernal_frames.tres` e `skill_side` não tem variante de
direção. Sem arte nova.

`SOLTEM TUDO!` (`hero_skill_tuning.tres` -> `callout_lines.call`) trocou pra `SURJAM DO FOGO!`
(EN "RISE FROM FIRE!", pedido do usuário: tom mais infernal/demoníaco).

<a id="combate-de-verdade"></a>
## Zarak brigava de verdade enquanto conjurava (2026-09-28, v4)

Os dois sintomas acima ("ele fica se mexendo" e "o raio sumiu") tinham a MESMA raiz, fora deste
arquivo: nada excluía a tropa-herói do CHAMADO (`hero_skill` na tropa) do combate normal — um
inimigo que passasse na lane larga engatava par de briga nele, `TroopPairing.hold` e
`TroopBandDodge` empurravam a posição dele, e se ele tomasse dano/o inimigo saísse de perto o
suficiente, `hero_skill_cast`/`active` caíam e a fala e o raio (hero_call_marks.gd) sumiam no
meio da conjuração. Corrigido no funil certo, `TroopReach._direct_troop_combat_allowed`
(`troop_reach.gd#direct-troop-combat`) + `TroopPairing._eligible` + `TroopBandDodge.active`:
qualquer tropa com `hero_skill` fica fora de par, desvio e mira de ataque (melee e à distância).
Só afeta SKILL — o herói do ULTIMATE continua brigando normalmente.

<a id="leva-no-mesmo-grid"></a>
## A leva nasce onde a bola de fogo cai, não na fila da borda (2026-09-28, v5)

Gostou da skill, pediu pra apertar o laço: "quero que o spawn da tropa nasça no mesmo grid onde
a bola de fogo caiu; arrume a posição das tropas caso tenha 3 (nível 3); a de alcance tem que
ter DUAS bolas de fogo, pq ela spawna nas duas lanes". `_release` agora chama
`game.tower_system._reinforcement_landing_spots(cell)` — a MESMA conta que decide onde a leva
vai nascer, exposta como função pura (ver `docs/notas/towers__tower_reinforcements.md#leva-no-mesmo-grid`)
— e manda UMA bola pra cada ponto que ela devolve (1 pro slot normal, 2 pro ALCANCE, que
alimenta as duas lanes desde o início). Quando a(s) bola(s) chega(m), `_land_bolts` passa esses
MESMOS pontos de volta pra `_spawn_tower_reinforcements` via `cluster_at`, que faz a leva nascer
num grupo pequeno e centrado neles (não mais na fila comprida presa na borda) — inclusive
quando o nível 3 solta vários corpos: eles se distribuem -0.4/0/+0.4 células ao redor do
impacto em vez de enfileirar. Visual e posição real nunca desalinham porque são a MESMA chamada
usada duas vezes, não duas contas parecidas.

## uma-tropa
2026-09-29 — "a skill do Zarak está muito forte". Antes: a leva INTEIRA da torre escolhida (base nv3 = 3 tropas
nv1/nv2/nv3; ALCANCE nv3 = 2 tropas nv3, uma bola por lane), por 1 mana. Opções dele: 1 tropa de maior nível
OU 2 mana. Escolheu 1 tropa (2 mana subiria a skill dos 4 heróis — `skill_cost` é um só) e pediu o ALCANCE
com 1 também. Agora: `call_single_troop = true` → uma bola só (`spots[0]`, a lane da própria torre) e
`_spawn_tower_reinforcements(..., top_only=true)` → níveis viram `[max]`, sem JUNTAR e sem consumir a leva
do golpe (FeintHardening). GÊMEOS continua saindo em par (meia vida cada = 1 tropa de valor).
Reverter: `call_single_troop = false` no hero_skill_tuning.tres. Sem teste no jogo.

## `progressao` — 2026-10-01

`HeroSkillProgression.call_single` substitui `call_single_troop` como regra
ativa. Nv1/2/3 chamam uma tropa até esse nível, filtrada da leva real; nv4
chama o spawn inteiro e permite torre especial. A lane escolhe as torres
fontes. Carimba o nível no lançamento da bola, para ele não mudar em voo.
A estratégia de repetir a torre nv3 continua disponível a partir do herói
nv3 e recebe a leva completa no nv4. Ver tabela compartilhada.

## Mina excluída — 2026-10-02

A mina não gera tropas. `_pick_tower` a ignora explicitamente; a consulta
`_tower_reinforcement_levels(cell, "mina")` também devolve `[]` para impedir
que uma consulta pura atribua a leva melee padrão à construção econômica.
Não altera o nível, custo nem quantidade de reforços de uma torre militar.
