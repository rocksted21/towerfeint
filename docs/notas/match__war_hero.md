# Notas de `scripts/match/war_hero.gd`, `war_hero_tuning.gd` e `scripts/rendering/war_hero_crown.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
O HERÓI DE GUERRA — criado em 2026-09-16, ideia do usuário logo depois de o
turno virar "até a última tropa" (ver combat_phase.gd).

DE ONDE VEIO
Com uma onda só em campo, cada tropa passou a valer: "eu consigo sentir o peso
de perder uma tropa, de ficar torcendo por ela, por uma única unidade". A coroa
dá um NOME pra essa torcida.

A REGRA
  1. Vencer 2 brigas (matar o inimigo com o próprio golpe) = coroa.
  2. A coroada tira +1 do núcleo quando pontua.
  3. Se ela pontua, a torre que a soltou manda a próxima leva com uma tropa JÁ
     coroada, no lugar do recruta novo. O número de tropas não muda — é só a
     coroa que volta (palavras dele: "vai nascer o mesmo número, não vai
     acumular").
  4. UM herói por time. Enquanto houver coroada viva, ou uma coroa esperando
     voltar pela torre, ninguém mais do time ganha coroa.

A coroa não muda o jeito de jogar ("só coroa" — ele escolheu entre isso, ir na
frente da leva e aura de líder). Não mexe na marcha, então não arrisca travar
a lane (ver docs/PLANO_tropas.md).
```

<a id="briga"></a>
## `o que conta como briga vencida`

```
Só o golpe que DECIDE: a vítima estava viva antes do golpe e ficou com 0
corpos depois. Três pontos chamam WarHero.note_blow:
  - golpe corpo a corpo (TroopCombat._resolve_pending_melee_impacts)
  - tiro direto (TroopRangedFire._resolve_ranged_impact e _apply_ranged_hit)
  - onda do splash (TroopProjectileHits._resolve_splash_impact)

Fora de propósito: fogo/ácido que mata depois, torre, ultimate, quique e zona
de impacto. Morte "de tabela" não é briga vencida.

A contagem ("war_wins") fica na tropa e não passa a coroa pra frente: quem
chega em 2 com o time já tendo herói fica sem coroa.

ABATES (2026-09-17): a coroada CONTINUA contando brigas vencidas depois da
coroa, e o número volta junto com ela pela torre (_pending guarda "kills"). É
o contador que a placa mostra ("4 ABATES") — é do herói, não da leva.
```

<a id="volta"></a>
## `a volta pela torre`

```
Toda tropa que nasce da fila com "source_tower" ganha "war_src" (a célula da
torre). Quando a coroada pontua, WarHero guarda {cell, beat} por time.

Na próxima leva, a PRIMEIRA tropa que sai daquela célula nasce coroada. Só vale
numa virada DEPOIS da que pontuou — um reforço atrasado da mesma virada não
herda a coroa.

A coroa esperando:
  - torre vendida, capturada ou destruída: acaba (a vaga de herói libera);
  - torre desligada ou JUNTAR segurando a leva: continua esperando;
  - torre evoluída: volta no nível novo (a torre é a mesma célula).

Tropa sem torre de origem (wave de relíquia, revive, evento) pode ganhar coroa
brigando, mas se pontuar a coroa acaba — não há torre pra voltar.

Fusão de pelotões (TroopSpawn._merge_troop_groups): a coroa de quem some passa
pra quem fica.
```

<a id="rede"></a>
## `online`

```
Tudo roda no host. O cliente só precisa de "war_hero" e "war_hero_at", que
viajam sozinhos no retrato da tropa (NetSnapshotDelta manda campo por tropa).
"war_wins" e "war_src" estão no _SKIP_KEYS de net_match.gd.
"war_hero_at" é do animation_clock, que o cliente já sincroniza — o pulo da
coroa aparece nas duas pontas.
```

<a id="coroa"></a>
## `coroa`

```
Desenhada na camada das barras de vida (troop_hp_bar_layer.gd, z 8, filtro
NEAREST desde a coroa), acima do pé da tropa: lift × escala do corpo (a mesma
de TroopVisuals._update_troop_visual_node: nível, especial e gigante).

O SPRITE é a coroa de ouro com pedra azul do pack de tesouro do CraftPix
(tilesets/treasure-32x32-objects-and-icons-pixel-pack/PNG_n_tiled/Icons.png,
coluna 2 da fileira das coroas), recortada rente em
ui/icones/coroa_heroi_guerra.png. Duas versões, as duas do pack: a PEQUENA
(11×10) no campo, em escala 1.0 (crown_width/height = tamanho do PNG,
scale_with_body 0), e a GRANDE (17×15, coroa_heroi_guerra_grande.png) só na
placa. O recorte antigo de 29×20 pegava pedaço da coroa vizinha e saía torto. Escolhida no lugar de gerar no
PixelLab porque já é do pack que dá o acabamento do jogo e não custa geração.

Sem PNG no .tres, cai no desenho em código: polígono de 3 pontas, ouro
chapado, contorno de largura única, pedra na cor do time (nunca unicode — vira
tofu no celular).
```

<a id="placa"></a>
## `placa +1`

```
Pedido do usuário no mesmo dia: quando a coroada pontua, o núcleo mostra o
número normal E aparece uma placa "+1 HERÓI DE GUERRA", "não rápido, tem que
dar uns 3 segundos de leitura", "coisa bonita, não quadrado e tosco", na fonte
do jogo. Ver ui__war_hero_banner.md.

O gatilho é o placar WarHero.scores(team), que sobe em on_scored e viaja no
retrato (war_scores_blue/red) — a placa acende nas duas pontas. Os abates do
herói que pontuou vão do mesmo jeito (war_kills_blue/red, WarHero.last_kills).
```

<a id="tuning"></a>
## `tuning`

```
res://tuning/war_hero_tuning.tres
  enabled             desliga a mecânica inteira
  wins_to_crown       2
  bonus_core_damage   1
  return_on_score     volta coroada pela torre
  Coroa: crown_texture, crown_width/height, lift, scale_with_body,
         bob_*, pop_*, gold, outline, outline_width, gem_uses_team_color
  Placa +1: banner_enabled, banner_seconds (3.0), open/close, nudge_y,
         textos, corpos (48 / 22), banner_crown_zoom (4), raios, cores
```
