# Notas de `scripts/progression/progression_catalog.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
progression_catalog.gd — a PONTE entre a metaprogressão e os dados do jogo.
Só funções estáticas: dado um arquétipo devolve as variantes em ordem, dado
um herói devolve os ultimates dele, e monta/lê o `unlock_id` que identifica
cada coisa desbloqueável.

Existe pra o autoload Progression (progression_manager.gd) não precisar
saber o formato de TowerStats.TOWER_VARIANTS, de HeroUltimates.LOADOUT nem
de EmoteCatalog.EMOTES — ele só conta números e pergunta aqui.

─── unlock_id ───
Uma string única por coisa desbloqueável, usada como chave em três lugares:
a lista de "já anunciei isto" no disco (ProgressionStore.seen_unlocks), o
aviso de fim de partida e o codex. Formato "eixo:alvo[:alvo]":
  "variante:melee_base:entulho"   "ultimate:orc:1"   "emote:chora"
scripts/data/*.gd não declaram `class_name` (são pedaços tirados do
arcane_feint_match.gd em 2026-08-21) — quem usa precisa preloadar, mesmo
padrão do próprio arcane_feint_match.gd.
```

<a id="variant-keys"></a>
## `variant_keys`

```
─────────────────────────── VARIANTES DE TORRE ───────────────────────────
A ordem é a do dicionário em TowerStats.TOWER_VARIANTS[slot] — e ela
importa: as N primeiras (ProgressionTuning.free_variants_per_archetype)
nascem liberadas e o resto destrava por uso, nessa mesma sequência. Hoje
as duas primeiras de cada arquétipo são a 1ª leva de variantes e as duas
seguintes são a leva de 2026-09-02, que é exatamente o corte que se quer.
```

<a id="archetype-hero-icon-path"></a>
## `archetype_hero_icon_path`

```
O mesmo arquétipo, mas com o ícone DA MÃO DO HERÓI — o PNG que o jogador vê
no dock durante a partida (ui/icones/botoes_ui/<herói>/, ver
TowerStats.hero_button_icon). Usado pelas abas de arquétipo do loadout
(2026-09-08): a aba mostra o mesmo desenho do botão que ele vai apertar em
campo, então escolher a build e construir a torre falam a mesma língua.
Herói sem a pasta (ou sem aquele arquivo) cai no ícone genérico acima.
```
