# Notas de `scripts/match/hero_mana.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-09-26, fim da noite. Depois de tirar o MENTIR, a régua de cargas no pé do
herói continuava sem ser entendida. Ideia do usuário (e a do amigo do
playtest, que pediu "barra de mana"): *"barra de mana!! 1 interromper custa 3
pip, 1 skill custa 1, outra skill custa 2... pronto"*.

- Um recurso só: `tuning/hero_mana_tuning.tres` (5 pips de teto, 1 pip a cada
  15 s de COMBATE, largada 0, INTERROMPER 5, skills 1 e 2).
- Enche por TEMPO, não por virada: as ondas têm tamanhos diferentes e o
  jogador não conseguiria prever quando a mana volta.
- `InterruptCharges` virou fachada: com a mana ligada, `charges()` = "tem 3
  pips?" (0/1), `can_spend` / `spend` / `gold_cost` / `lesson_set` /
  `advance_recharge` falam com a mana, e a recarga por virada para. Assim IA,
  online, botão e aula continuam perguntando pro mesmo lugar.
- Online: `mana_b`/`mana_r` no retrato.
- Skills 1 e 2: custo já no .tres, SEM botão ainda (próxima fase).

<a id="painel"></a>
## Painel

A linha MANA mora embaixo do OURO no painel fixo do Codex
(`scripts/ui/side_resources_hud.gd`, ligado em 2026-09-26 no fim do
`MatchUI._make_ui`): 5 pips, o que está enchendo cresce da esquerda em cor
apagada, e quando dá pra pagar o INTERROMPER os cheios clareiam.

Com `side_resources_hud_tuning.tres → enabled` (padrão ligado) somem: a faixa
de ouro/cargas do pé do herói (`HeroStatusStrip`), a plaquinha da cabeça
(`HeroPlateMetrics.shows_status_pip`) e a barra vertical do núcleo
(`CoreHealthBar`) — a vida vira "NÚCLEO x/30" em cima dele.

Backup: `../backups/mana-e-painel-2026-09-26/`.

<a id="ritmo-10s"></a>
## Ritmo: 1 pip a cada 10 s (2026-09-26, playtest)

`seconds_per_pip` 5 -> 10. Motivo: com ATACAR a 1 mana e 1 pip/5 s dava pra
spammar o ataque. Agora ATACAR custa 2 (`tower_assault_tuning.tres`) e a barra
enche na metade da velocidade: ATACAR ou ESCUDO = 20 s de mana, INTERROMPER = 30 s.
Ver `towers__tower_assault.md#pre-aviso`. Backup: `../backups/ataque-2-manas-aviso-2026-09-26/`.

## INTERROMPER 3 -> 4 (2026-09-28, playtest)

Motivo: plano "torre barata + upgrade logo" morria na abertura — quando o
ouro do upgrade chegava, o rival já tinha 3 pips (30 s). Com 4: primeiro
INTERROMPER só aos 40 s, e quem interrompe fica com 1 pip (sem ESCUDO nem
ATACAR por ~10 s). Só `interrupt_cost` no `hero_mana_tuning.tres`; HUD e
ícone de custo leem dali.

## INTERROMPER 4 -> 5 (2026-09-28, pedido do usuário)

"aumentar o custo de interromper para 5 ticks de mana". Com `max_pips = 5`
o INTERROMPER passa a exigir a barra CHEIA (50 s de mana a 10 s/pip), e
quem interrompe fica zerado. Só `interrupt_cost` no `hero_mana_tuning.tres`;
HUD e ícone de custo leem dali (o ícone do INTERROMPER vai pro 5º pip).
Backup: `../backups/fix-especial-rainha-abertura-2026-09-28/`.

## Regeneração 10 -> 15 s por pip (2026-09-29)

Reduzida a regeneração em 1/3: agora leva 15 s de combate para encher cada
pip (antes, 10 s). Um INTERROMPER de 5 pips exige 75 s de mana acumulada.

<a id="so-em-casa"></a>
## Mana só em casa (2026-09-29)

`home_only` (true no script): a mana só enche com o herói descansando na casa dele
(`resting`: na célula da casa, sem ordem ativa nem caminho). Ver
`heroes__base__hero_house.md`.

<a id="precos"></a>
## Preços da SKILL e do ULTIMATE (2026-09-29)

Ele, jogando contra a IA: ATAQUE 2 e ESCUDO 2 se anulavam — com mana sobrando, quem
defende sempre tem os 2 e atacar vira inútil. A mana só pesava num lugar. Proposta
dele (aceita): a SKILL sai da recarga de tempo e custa mana; o ULTIMATE custa a barra.

- `skill_cost` 3: sem recarga de tempo (antes 30 s grátis). Usou a skill → ficou sem
  escudo por um tempo → janela pro rival atacar. É essa leitura que o jogo queria.
- `ultimate_cost` 5 (barra cheia) e CONTINUA 1 uso por partida (+ baú) — decidido
  com ele: "uso único ainda!!". Esvaziar a barra no ULT é o grande risco da partida.
- 0 em qualquer um volta ao jeito antigo daquele verbo (skill com recarga; ULT só pelo uso).
- Donos: `HeroSkills.mana_cost/mana_ok` (can_use recusa, use paga depois de a skill sair),
  `HeroUltimateSystem.mana_cost/mana_ok` (is_ready recusa, `_begin` paga). Host e IA
  passam pelos dois; o cliente pede e o host valida (`is_ready("red")`, `use("red")`).
- Tela: carta com os pips do preço (sem mana = painel treme), ícones da skill e do ULT
  embaixo dos pips 3 e 5 (`mana_cost_row.gd`), fumaça da casa = mana no preço da skill.
Backup: `../backups/skill-ult-mana-2026-09-29/`. Não conferido rodando.

<a id="skill-1"></a>
## SKILL 3 -> 1 (2026-09-29, jogando)

"se eu tomar 2 ataques eu perco uma torre... nunca vou usar a skill que custa 3 pra
deixar a torre desprotegida". A 1 dá pra usar e ainda segurar os 2 da DEFESA.
Recusado no mesmo dia: DEFESA 3 ("ninguém vai ficar com torre em pé") — ATAQUE 2 x
DEFESA 2 fica.

<a id="ult-sem-limite"></a>
## ULT sem limite (2026-09-29)

`ultimate_unlimited` true: o uso único saiu, a trava é só a barra cheia (5). Esvaziar a
barra no ULT = torre sem DEFESA — é essa a escolha que ele quer contra quem fica
guardando mana. Só vale com `ultimate_cost` > 0 (`HeroUltimateSystem.unlimited`).
Herói já na lane (ULT anterior ou skill) apaga a carta (`is_ready`), senão o deploy
recusava e a mana sumia. Cena inteira só no 1º (ver `heroes__hero_ultimate_repeat.md`).
O baú do ULT (desligado) perde o sentido com isto ligado.
Backup: `../backups/ult-sem-limite-2026-09-29/`. Não conferido rodando.

## DEFENDER secreto (2026-10-01)

O gasto é real e imediato, mas `shown_value` mantém para o rival a mana anterior à defesa,
com a mesma regeneração e limite. O dono vê o saldo real. O bloqueio (`on_block`) revela o
gasto; cancelamento/fim da guarda também limpa a máscara. Barras da casa e HUD, brilho,
regeneração, janela e disponibilidade visual da skill usam o saldo apresentado. Regras
de pagamento continuam usando `value`/`has`. `mana_hidden_b/r` sincronizam o saldo aparente
no retrato online, inclusive quando a barra já estava cheia antes do gasto.

## Saldo público para o PC — 2026-10-02

`public_value(team)` retorna a máscara de DEFENDER quando presente e o
saldo comum no resto do tempo, independentemente do dono local da tela.
`shown_value("blue")` no solo é o saldo do próprio jogador; não serve para
a IA estimar a exposição porque poderia mostrar o gasto secreto. Economia
e previsão de fim do +MANA usam `public_value`, sem consultar guarda secreta.
Pagamento, HUD e retratos continuam nas APIs anteriores.
