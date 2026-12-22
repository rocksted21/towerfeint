# Notas de `scripts/match/match_setup.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
match_setup.gd — AJUSTES E SERVIÇOS da partida (quebra de
arcane_feint_match.gd, 2026-09-09). O que não é nem régua nem efeito: ouro
inicial do tutorial, handicap de veterano, roster de tropa do herói, ícone/
id do herói no dock, sorteio de provocação, renda do turno, reforço de base,
o HUD de depuração, a pausa do menu online e a grade de referência.
```

<a id="build-hero-troop-roster"></a>
## `_build_hero_troop_roster`

```
Resolve a escolha de herói da tela HeroSelect.tscn (MatchConfig.player_hero
pro time "blue", MatchConfig.ai_hero pro "red") num roster de 4 tropas por
time. Cai no Orc/Vampiro padrão se o autoload não tiver a chave (ex.: um
id inválido) — nunca deixa HERO_TROOP_ROSTER vazio.
```

<a id="bloco-3"></a>
## `bloco-3`

```
ABERTURA SEM RENDA (ver EconomyTuning.first_income_beat): a virada 1
depositava em cima da própria abertura e devolvia o troco da 1ª torre no
mesmo turno em que ela foi comprada. Fica DEPOIS do apply_to_beat de
propósito — o degrau de preços/renda continua sendo reescrito toda
virada, mesmo nas que não pagam.
```

<a id="lead"></a>
## `lead`

```
NASCE FORA DA BORDA e entra marchando (2026-09-06, pedido do usuário:
"está feio eles nascerem do nada assim"). O reforço de TORRE já fazia
isso desde sempre (ver TOWER_REINFORCEMENT_FORMATION_LEAD_CELLS em
tower_system.gd); o da base era o único que aparecia estalando na linha.
A guarda de `entered_board` em troop_movement já existia justamente pra
isso — um x fora de [0, COLS] não é acerto de núcleo enquanto a tropa
ainda não entrou pela primeira vez.
```
