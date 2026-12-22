# GOLPES DE ENTRADA DO ULT — `scripts/heroes/ult_strikes/` (2026-10-05)

<a id="cabecalho"></a>
## `cabecalho`

```
De onde veio: o BERRO do Gorlas (aliadas correm mais rápido) foi reprovado jogando —
"é só isso que o ulti dele faz? deixa mais rápido só?" e "eu não quero ler uma bíblia pra
entender o que o Gorlas faz.. eu quero entender isso no jogo". Regra que saiu daí: o golpe
é do HERÓI, dá pra entender só olhando, e nada prende o inimigo (sem crowd control).

Modelo dele (10-05): cada herói tem 1 ULT PADRÃO + 2 pra comprar na janela SKINS (aba
ULTIMATE) — os da loja ficam pra depois. Estes são os 7 PADRÕES:

  Gorlas   BERRO       (fica em hero_ult_entry.gd; loja depois: ATROPELO, MACHADO GIRATÓRIO)
  Zarak    METEORO     pousa em chamas e a explosão queima em volta
  Velara   REVOADA     vira morcegos, morde cada inimigo da lane, volta lá na frente
  Lumali   DIVISÃO     estufa, estoura e solta slimes pequenas que brigam junto
  Vossan   JULGAMENTO  cai uma coluna de luz em cada inimigo da lane
  Mykora   ESPINHAL    espinhos brotam em onda pela lane, furam e somem
  Aldran   ARQUEIROS   chuva de flechas nos inimigos da lane

Todos rodam por cima da ENTRADA TRIUNFAL (salto + pouso + pose, hero_ult_entry.gd): o golpe
sai no instante `<golpe>_hit_at` da pose (o METEORO sai no POUSO). Números em
tuning/hero_ult_entry_tuning.tres, um grupo por golpe. Dano sempre em % da vida MÁXIMA
de quem é atingido — escala sozinho com o nível, sem tabela nova.

Nada disso foi rodado no Godot (regra de não abrir o editor dele); só revisado lendo.
```

<a id="online"></a>
## `online`

```
Mesmo contrato da entrada: o que sai do CORPO do herói (estouro do meteoro, bando de
morcegos virando/voltando, estouro de geleia, onda de espinhos) é LOCAL nos dois lados,
pelo mesmo relógio (ult_entry_at viaja no retrato). O que depende de ALVO (coluna em cada
inimigo, morcego indo morder, flecha caindo) é decidido no HOST e gravado pro cliente:
  - Kit.spawn_net  -> record_ultimate_fx  ("ufx", o cliente repete com as mesmas props)
  - Kit.travel     -> record_ultimate_travel ("utrv", tween de/para no cliente)
  - HeroUltimateFx.spawn (mordida) -> já grava sozinho.
O z de quem nasce no cliente é o da PRÓPRIA cena (o replay não aplica z) — por isso cada
cena de scenes/effects/ult/ traz `z_index` no .tscn igual ao que o host passa.
Dano e tropas novas (DIVISÃO) só no host; o cliente vê pelo retrato.
Nada testado em 2 máquinas.
```

<a id="kit"></a>
## `kit`

```
ult_strike_kit.gd: lane_enemies (vivos, fora de entrada/saída, mesma faixa do herói no
campo largo ou mesma lane no mapa de lanes, do mais perto pro mais longe), enemies_near
(raio em pixel, qualquer lane), hit_pct (% da vida máxima, passa pela armadura como todo
dano — _damage_group sem share do Chefe Slime, igual ao meteoro antigo), purge, after
(SceneTreeTimer: pausa junto com o jogo), spawn_local / spawn_net / travel.
Laço em game.troops só NO EVENTO do golpe (uma vez), nunca por quadro.
```

<a id="meteoro"></a>
## `meteoro`

```
Zarak. Rastro: uma labareda (FlamePuffFX) a cada `meteoro_trail_every` s no corpo enquanto
ele voa. POUSO: ExplosaoFogo + FirePillarEffect (chão queimado) no pé, tremor
`meteoro_shake_px` no lugar do tremor normal, som Rojao_Impacto (local, networked=false
pros dois lados não tocarem 2x). Host: todo inimigo a até `meteoro_radius_cells` perde
`meteoro_damage_pct` da vida máxima. A pose depois do pouso (fogo nas duas mãos) é só festa.
```

<a id="revoada"></a>
## `revoada`

```
Velara. A pose dela é mais longa (`revoada_cast_seconds`). No golpe: estouro de morcegos
(BatSwarmFX) e ela SOME (hero_ult_entry.hidden -> corpo invisível e barra de vida
escondida em render_troops) por `revoada_away_seconds`. Host: um morcego (BatFlyFX) por
inimigo da lane (até `revoada_max_bites`) voa, morde (Vampire_hit1 + dano) e segue pro
ponto da frente; o x dela anda `revoada_advance_cells` NA HORA do sumiço — troca de
`intro_walk_target_x`: a marcha da entrada já passou do voo, então o TroopMovement põe
o x lá direto (ninguém vê, ela é morcego). No fim do sumiço o bando se junta (local) e
ela reaparece terminando a pose. Lane vazia: 3 morcegos de enfeite voam pra frente.
```

<a id="divisao"></a>
## `divisao`

```
Lumali. A arte do PixelLab quase não deforma o slime (salto e golpe saíram tímidos), então
o amassa-e-estica é CÓDIGO: Divisao.squash (agacha, estica no voo, achata no pouso, estufa
até o estouro e encolhe) -> HeroLaneBody.sync_entry(squash), com o pé no chão. O pouso dela
é o salto tocado ao contrário (não gastou geração). No estouro: ImpactoSlime grande no
corpo (local); host cria `divisao_count` tropas do melee_base do exército (slime_padrao)
no nível `divisao_level`, como FILHOTE da Divisão (`slime_generation` 1 = metade do
tamanho; no nível 1 não se dividem de novo; ataque cai pela razão do split, igual aos
filhotes de verdade), vida = `divisao_hp_ratio` da normal (via variant_hp_scale, barra
cheia). Elas saem saltando do corpo dela (walking_in de 0,3 s) em leque de
`divisao_spread_cells`. Filhote não paga recompensa de abate (kill_bounty já ignora).
```

<a id="julgamento"></a>
## `julgamento`

```
Vossan. Ele ergue as mãos e aponta (`julgamento_hit_at`). Host: do inimigo mais perto pro
mais longe, a cada `julgamento_stagger_seconds`, cai uma HolyPillarFX no alvo (gravada) e,
quando ela toca o chão (0,09 s), o alvo perde `julgamento_damage_pct`. Lane vazia: 2
colunas na frente dele, só de enfeite. A coluna é desenho na unha (provisória).
```

<a id="espinhal"></a>
## `espinhal`

```
Mykora. Ela crava o cajado (`espinhal_hit_at`). A onda é LOCAL nos dois lados: um tufo de
ThornBurstFX a cada `espinhal_step_cells` pra frente, até `espinhal_range_cells`, na
velocidade `espinhal_speed_cells`. Host: cada inimigo da lane nesse trecho é furado quando
a onda passa por ele (atraso = distância / velocidade). Espinho fura e some — não prende.
```

<a id="arqueiros"></a>
## `arqueiros`

```
Aldran (D2, espada no ombro). Ele ergue a espada pro céu (`arqueiros_hit_at`). Host: pra
cada inimigo da lane (até `arqueiros_max_targets`), `arqueiros_arrows_per_target` flechas
caem de trás dele (ArrowFallFX, gravada como viagem) e cravam (ArrowStuckFX + poeira);
cada flecha tira uma fatia de `arqueiros_damage_pct`. Lane vazia: 5 flechas na frente dele.
Padrão baixo (2 flechas, 8 alvos) por causa do celular fraco: cada flecha é um nó com
_process de vida curta, sem pool.
```
