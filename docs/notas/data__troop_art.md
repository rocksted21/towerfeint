# Notas de `scripts/data/troop_art.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_art.gd — segundo pedaço tirado do arcane_feint_match.gd
(2026-08-21, continuação do refactor pra desinchar o arquivo gigante).
Só DADO puro aqui — texturas do avatar de herói e cenas de corpo de
tropa — nenhuma lógica de desenho/combate. arcane_feint_match.gd
referencia isto com o MESMO nome de sempre (ex.:
`const ORC_IDLE := TroopArt.ORC_IDLE`), então nenhum outro lugar do
arquivo grande precisou mudar.
```

<a id="orc-idle"></a>
## `ORC_IDLE`

```
Avatar do herói (o boneco que anda no tabuleiro e conjura ritual) — Orc e
Vampiro são os 2 heróis prontos pra jogar hoje (ver MatchConfig.HERO_IDS);
os outros 4 (Natureza/Infernal/Slime/Reino Humano) já têm avatar nível 1
pronto pra quando ganharem seleção de herói de verdade (GAME_DESIGN.md
seção 11, 2026-08-20).
```

<a id="beholder-config-scene"></a>
## `BEHOLDER_CONFIG_SCENE`

```
Tipo (render_as, ver _troop_render_alias em arcane_feint_match.gd) -> cena
de verdade da tropa. Só os tipos aqui entram pelo caminho de nó real
(_sync_troop_visuals); quem não está no mapa continua desenhado por
código em _draw_troop até ganhar cena própria.
```

<a id="troop-type-body-scenes"></a>
## `TROOP_TYPE_BODY_SCENES`

```
Uma cena por tropa, cada uma com 3 níveis de arte dentro (animações
"<ação>_<direção>_lvl<1-3>" — ver _update_troop_visual_node). O nível vem
do NÍVEL DA TORRE que gerou aquela tropa (ver
_spawn_tower_reinforcements/_make_troop), não muda depois de nascida.

Todo o elenco do Rascunho A (GAME_DESIGN.md seção 11, 2026-08-20) já usa
arte própria por tropa, sem render_as/tint de placeholder. Só Orc/Vampiro
(times azul e vermelho) estão ligados a HERO_TROOP_ROSTER hoje — os outros
5 heróis (Natureza, Infernal, Slime, Religiosos ainda não, Reino Humano)
têm cena e stats prontos em TROOP_TYPES pra quando existir seleção de
herói; não spawnam em partida sozinhos ainda.
```

<a id="hero-sheet-paths"></a>
## `HERO_SHEET_PATHS`

```
Era um bloco de 36 `const XXX_IDLE := preload(...)` (2026-08-21). Virou
tabela de CAMINHO em 2026-09-10 — ver docs/notas/data__lazy_art.md. Os
nomes antigos (ORC_IDLE, VAMPIRE_WALK...) não existem mais, nem aqui nem
re-exportados em arcane_feint_match.gd; quem quer a textura chama
`game.hero_sheet(alias, animacao)`.
```

<a id="sheet"></a>
## `sheet`

```
Alias desconhecido cai no esqueleto, e animação que o alias não tem cai no
idle dele — os dois fallbacks são cópia fiel do `match alias:` que ficava
em render_primitives._character_texture antes de 2026-09-10.
```

<a id="body-scene"></a>
## `body_scene`

```
Junta o que eram dois dicionários consultados em sequência: cena própria do
tipo exato (TROOP_TYPE_BODY_PATHS) e, se não houver, o corpo genérico do
alias de render (TROOP_BODY_PATHS). Devolve null quando nenhum dos dois
tem — os dois chamadores (troop_spawn, render_troops) já tratavam null.
```
