# hero_level_plate — o QUADRO DO HERÓI na base (2026-10-01)

Pedido dele: o nível do herói à mostra na base, "pra saber o nível do ULTIMATE". Parte do XP do
herói — ver `match__hero_xp.md`.

## 2ª rodada (a que está no ar)

Ele jogou a 1ª (selo + pips soltos embaixo dos pés do azul / em cima da cabeça do vermelho):
"tá ruim o lugar... sim eu sei que a barra de mana tá atrapalhando... às vezes já pra gente
juntar? colocar a barra de mana embaixo da barra de XP? mas isso causaria estranheza porque
mana sempre fica embaixo de vida?". Testado em foto no clone (bancada XpShot) e virou um
QUADRO só, como o de unidade de um MOBA, no lugar onde a barra de mana da casa já morava
(azul em cima, vermelho embaixo):

    [selo]  ■■■□□   <- MANA (o mesmo desenho do painel, com a batida do pip)
            ━━━───  <- XP, fina, embaixo da mana (vida > mana > XP, a ordem de sempre)

- Selo dourado do herói em campo (`HeroLevelBadge.draw_centered`), corpo 12 no mundo = 24 na
  tela (3x a grade da Press Start 2P: nítido e acima do piso de selo da REGRA ZERO).
- A MANA do quadro fica SEMPRE à mostra (`mana_always`; antes a barra da casa só aparecia
  enchendo). Desligado = volta a aparecer só enchendo. A barra antiga da casa (`bar_offset`)
  não é desenhada com o quadro ligado; o círculo de mana e as faíscas pro painel seguem.
- XP: trilho cinza OPACO + enchimento dourado; nível máximo = cheia. Moldura escura opaca atrás
  das duas barras (nada de chão vazando — regra dele).
- Subiu de nível: o selo incha por `draw_set_transform` (corpo da fonte FIXO — corpo animado
  abre página de atlas de glifo e nunca devolve, ver `ui__kit__scaled_text.md`); parado,
  desenha sem transform pra cair no pixel inteiro. XP chegou: a barra clareia.
- Geometria em `hero_level_plate.gd::layout` (também usada pelo "+XP" pra saber onde pousar).
  Ajuste fino: `frame_offset` / `frame_offset_red` no `hero_xp_tuning.tres`.

Quem desenha é a casa (`hero_house_layer.gd`, z 3, estado a 20 Hz).
