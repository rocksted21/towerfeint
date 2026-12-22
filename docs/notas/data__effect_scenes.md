# Notas de `scripts/data/effect_scenes.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
effect_scenes.gd — pedaço tirado do arcane_feint_match.gd (2026-08-31,
refactor pra desinchar o arquivo gigante — bloco 1/4 do plano em
REFACTOR_NOTES.md). Só DADO puro: as cenas (.tscn) de efeito visual,
estouro, aura de status e projétil de tropa/skill. Nenhuma lógica.
arcane_feint_match.gd re-exporta cada uma com o MESMO nome de sempre
(ex.: `const GAMMA_WAVE_EFFECT_SCENE := EffectScenes.GAMMA_WAVE_EFFECT_SCENE`),
e troop_combat.gd / troop_system.gd / tower_system.gd continuam lendo
via `game.<NOME>`. Cenas de TORRE ficam em tower_scenes.gd; texturas/
corpos de tropa em troop_art.gd.
```

<a id="gamma-wave-effect-scene"></a>
## `GAMMA_WAVE_EFFECT_SCENE`

```
"Onda Gama" do Gnoll de Pedra (ver "splash" em troop_registry.gd,
_resolve_splash_impact em troop_system.gd; referência do usuário
2026-08-21: a Gamma Wave do Hulk em Marvel vs. Capcom) — cena própria de
tropa, não de torre, por isso não foi pro tower_scenes.gd junto do
escudo.
```

<a id="lifesteal-heal-effect-scene"></a>
## `LIFESTEAL_HEAL_EFFECT_SCENE`

```
Pulso verde de cura, disparado por QUALQUER tropa com "lifesteal" > 0
(Fantasma/Lich/Cobra do Vampiro, ver _apply_lifesteal em troop_combat.gd)
— pedido do usuário 2026-08-26, o roubo de vida não tinha feedback
visual nenhum.
```

<a id="polvora-burst-scene"></a>
## `POLVORA_BURST_SCENE`

```
Estouro da tropa PÓLVORA (variante A/B da torre melee base, ver
TowerStats.TOWER_VARIANTS). O script `polvora_burst.gd` inicia as partículas
e desenha um anel expansivo usando o raio efetivo passado por
TroopDeathEffects; a cena não calcula dano. O dano em área continua no sistema
death_blast (ver TroopDeathEffects._resolve_death_blast).
```

<a id="imp-pierce-burst-scene"></a>
## `IMP_PIERCE_BURST_SCENE`

```
Estouro pequeno que toca ANTES da explosão grande, no pouso do rojão
(ver projectile_imp_rojao.gd _land()) — o mecanismo de "perfurar e
acertar outro inimigo no caminho" foi removido de vez (pedido do
usuário 2026-08-25: três tentativas no mesmo dia, nenhuma lia como
"explode no contato" de verdade); hoje isto só nasce no alvo principal,
mesmo lugar do blast grande. Mesmo script de burst, versão pequena — a
explosão de verdade no alvo final reaproveita IMP_DEATH_BLAST_SCENE
acima.
```

<a id="imp-special-projectile-scene"></a>
## `IMP_SPECIAL_PROJECTILE_SCENE`

```
Ataque voador do Diabrete nível 3, depois que ele pousa (ver "imp_flying"
em troop_combat.gd). 3ª tentativa de achar o arquivo certo no mesmo dia
(2026-08-25): Projectile_Infernal_Especial.tscn (olho fantasma da Torre
Especial, errado) -> Projectile_Infernal_alcance_lvl3.tscn (o usuário
tinha renomeado ESSE MESMO arquivo, script continuava sendo o olho por
dentro — "tá saindo o olho, não era pra ser isso") -> esta aqui,
Projectile_infernal_alcance.tscn (minúsculo, SEM "_lvl3"): a bola de
fogo em arco que a própria Torre_Infernal_Alcance usava antes de virar
sopro de dragão (ver infernal_tower.gd) — ninguém mais usa, e
tematicamente é a certa (é o projétil do "Diabrete"/Infernal Alcance de
verdade). Interface PRÓPRIA (launch(target,duration,arc_height) + sinal
"landed", não play_impact()/launch_serpentine) — ver o 3º caso em
troop_abilities._launch_beholder_projectile.
```

<a id="infernal-ember-aura-scene"></a>
## `INFERNAL_EMBER_AURA_SCENE`

```
Brasa fraca e constante pendurada em TODA tropa Infernal (ver
"infernal_ember_aura" em troop_registry.gd, instanciada em
troop_movement._instantiate_troop_body) — a marca visual de "eu sou do
Infernal", ligada o jogo inteiro, diferente de BURNING_EFFECT_SCENE acima
(que só aparece em quem está de fato levando dano de fogo). Pedido do
usuário 2026-08-27.
```

<a id="beholder-fireball-burst-scene"></a>
## `BEHOLDER_FIREBALL_BURST_SCENE`

```
Estouro da bola de fogo do Beholder Infernal (ver "fireball_*" em
troop_registry.gd, _resolve_beholder_vampire_fireball em
troop_combat.gd) — nasce em cima de onde o tiro caiu. Pedido do usuário
2026-08-27.
```

<a id="skeleton-hit-flame-scene"></a>
## `SKELETON_HIT_FLAME_SCENE`

```
Fogo do MOMENTO do golpe corpo a corpo (ver "hit_flame" em
troop_registry.gd) — nasce em cima do alvo no frame de impacto, um por
peso: leve pra Ossos Amaldiçoados (linha de frente numerosa), pesado pro
Demônio (elite). Pedido do usuário 2026-08-27, com prints do momento do
hit de referência.
```

<a id="marca-infernal-scene"></a>
## `MARCA_INFERNAL_SCENE`

```
Marca da maldição do Infernal (status "amaldicoado", ver
_infernal_altar_fire/_infernal_imp_fire/_vampire_beholder_fire em
tower_system.gd) — mesma ideia do fogo acima: fica pendurada no corpo do
inimigo marcado até o status acabar (ver _sync_status_effect em
troop_visuals.gd). A ARTE dela é escolhida no Inspector, dentro da
própria cena — não tem nada de visual no código.
```

<a id="shield-aura-scene"></a>
## `SHIELD_AURA_SCENE`

```
Campo de força ao redor de quem está com o escudo consumível (ícone
"shield", ver troop_combat.gd _apply_armor_defense) — mesmo padrão do
fogo/maldição acima: fica pendurado no corpo enquanto o buff existir
(ver _sync_status_effect em troop_visuals.gd), some quando o escudo é
consumido. Corrosão não remove o escudo.
```

<a id="orc-fury-aura-scene"></a>
## `ORC_FURY_AURA_SCENE`

```
Aura de FÚRIA do exército Orc (ver FURY_STATUS em troop_combat.gd) —
mesmo padrão do fogo/escudo acima: pendurada no corpo enquanto a fúria
durar (ver _sync_status_effect/_sync_fury_stack em troop_visuals.gd),
some sozinha quando ele se acalma. Pedido do usuário 2026-08-30 ("falta
algo mais até no visual deles"), junto com a mecânica.
```

<a id="slime-goo-effect-scene"></a>
## `SLIME_GOO_EFFECT_SCENE`

```
Os DOIS status do exército Slime na tela (ver GOO_STATUS/ACID_STATUS em
troop_combat.gd) — mesmo padrão do fogo/escudo/fúria acima: pendurados no
corpo enquanto o status durar (ver _sync_status_effect em
troop_visuals.gd). Pedido do usuário 2026-08-30: "os ataques de todas as
tropas soam como alguma coisinha verde cuspida... não to notando
individualidade". A identidade inteira do Slime é grudar e corroer, e até
aqui os dois eram número invisível — o único exército dos quatro sem
nenhuma marca no corpo do inimigo.
```

<a id="slime-spore-burst-scene"></a>
## `SLIME_SPORE_BURST_SCENE`

```
Estouros de UM golpe (não status pendurado) do Slime Padrão/Elite por
NÍVEL (2026-08-30, ver TroopCombat._spawn_slime_padrao_bite_vfx/
_spawn_slime_elite_burst) — os sprites das 4 tropas trocam de elemento a
cada visual_level, e cada golpe ganhou o estouro do elemento daquele
nível: esporo/gelo/fogo no Padrão, bomba/fogo/cristal no Elite.
```

<a id="slime-bomb-burst-scene"></a>
## `SLIME_BOMB_BURST_SCENE`

```
SEM USO desde 2026-09-05: era o estouro do nível 1 da Slime Elite, que
deixou de explodir em área (ela começa single-target e vira área no nv2 —
ver SLIME_ELITE_BURST_MIN_LEVEL em troop_combat.gd). Fica declarado, como o
esporo do Padrão que saiu antes dele: a cena existe e está pronta se o
estouro do nv1 voltar.
```

<a id="slime-ranged-lightning-scene"></a>
## `SLIME_RANGED_LIGHTNING_SCENE`

```
Projéteis por NÍVEL do Slime à Distância/Chefe (2026-08-30, ver
TroopCombat._slime_ranged_projectile_override). Nível 1 dos dois
continua saindo do campo normal de TroopProjectiles.tscn (gelo pro
Alcance, "simples" pro Chefe) — só 2 e 3 têm cena própria aqui.
```

<a id="slime-suction-breath-scene"></a>
## `SLIME_SUCTION_BREATH_SCENE`

```
Sopro AO CONTRÁRIO na boca do Slime Chefe durante a SUCÇÃO (2026-09-05, ver
slime_boss_suction.gd e TroopVisuals._sync_slime_suction) — fica pendurado
no corpo dele enquanto a boca está aberta, igual aos efeitos de status. A 1ª
versão era um vórtice de 360° e foi trocada no mesmo dia; o porquê está no
cabeçalho da cena.
```

<a id="orc-cave-pull-trail-scene"></a>
## `ORC_CAVE_PULL_TRAIL_SCENE`

```
Rastro de poeira em quem a Caverna do Orc está arrastando pra dentro
(troop.outro == "entering_cave", ver _orc_cave_pull_one em orc_tower.gd) —
mesmo padrão do fogo/maldição/escudo acima: fica pendurado no corpo
enquanto durar (ver _sync_pull_trail em troop_visuals.gd), some quando a
tropa chega na boca ou é solta no meio do caminho. Pedido do usuário
2026-08-28: "precisamos de algo pra mostrar visualmente que a caverna
puxou o inimigo" — a única pista que existia até aqui era a provocação em
texto (ORC_CAVE_TAUNTS), fácil de perder no meio da luta.
```

<a id="orc-cave-tether-scene"></a>
## `ORC_CAVE_TETHER_SCENE`

```
Corrente de pedra + rota tracejada ligando a boca da Caverna ao inimigo
agarrado (ver _sync_cave_tether em troop_visuals.gd, orc_cave_tether.gd).
Pendurado no corpo da tropa puxada, some junto com o rastro. Pedido do
usuário 2026-08-30: o rastro de poeira sozinho ainda não deixava claro
QUAL tropa e POR ONDE — isto DESENHA a linha e um colchete em cima dela.
```

<a id="rune-core-drag-effect-scene"></a>
## `RUNE_CORE_DRAG_EFFECT_SCENE`

```
Tentáculo do Núcleo de Runas (torre "especial" do infernal, ver
vampire_tower._rune_core_capture): o golpe letal PARALISA o inimigo em vez de
matar; a corrente reboca o corpo (ainda visível) até o ponto do ritual, ele
fica preso RUNE_HOLD_DUR "sendo corrompido" e então volta a marchar como
aliado. RUNE_DRAG_DUR = quanto dura o reboque. troop_movement e
rune_core_drag_effect.gd leem estes dois pra ficarem em sincronia.
```

<a id="fire-pillar-effect-scene"></a>
## `FIRE_PILLAR_EFFECT_SCENE`

```
Pilares de Fogo do Lich (ver "cast_duration" em troop_registry.gd e
_fire_lich_fire_pillar em troop_system.gd) — era a Nova de Gelo
(2026-08-22), retematizada pra fogo 2026-08-27 ("Lich de gelo vira Lich
de fogo"). Reaproveitado 2026-08-27 (mesmo dia) como o FLASH DE IMPACTO
do feixe único que atravessa a tela (ver _apply_lich_fire_beam_hit em
troop_abilities.gd) — deixou de ser o efeito principal da skill, mas o
visual (pilar nascendo do chão) continua servindo pra marcar cada
acerto no caminho do feixe.
```

<a id="fire-pillar-wave-effect-scene"></a>
## `FIRE_PILLAR_WAVE_EFFECT_SCENE`

```
Onda de Fogo em 3 passos do Lich (ver _fire_lich_fire_pillar em
troop_system.gd) — era a Onda de Gelo (2026-08-22). Sem uso desde
2026-08-27 (a skill virou 1 feixe só, não uma onda saindo do Lich) —
deixado pronto no código se algum dia servir de novo.
```

<a id="lich-cast-gather-scene"></a>
## `LICH_CAST_GATHER_SCENE`

```
Reunindo Chamas — o momento de cast do Lich (ver lich_cast_gather.gd),
pedido do usuário 2026-08-27: "ele tá muito apressado, faz um momento
de cast, reunindo chamas ao redor". Vale pras 2 skills (ver
_spawn_lich_cast_gather em troop_combat.gd).
```

<a id="lich-fire-beam-scene"></a>
## `LICH_FIRE_BEAM_SCENE`

```
Feixe único do Lich (2ª skill, ver _fire_lich_fire_pillar em
troop_abilities.gd) — atravessa a tela inteira numa linha reta,
acertando e queimando TUDO no caminho, em vez do pilar em área de
antes. Pedido do usuário 2026-08-27: "só um projétil que vai do começo
ao fim da tela batendo em tudo".
```

<a id="bone-impact-effect-scene"></a>
## `BONE_IMPACT_EFFECT_SCENE`

```
Mini explosão de ossos de quando o esqueleto do Caixão elite do vampiro
encosta no alvo (ver troop_movement._move_troops, bloco "outro ==
charging"), pedido do usuário 2026-08-27 — placeholder de partícula
(gradiente osso, sem sprite) pra ele trocar por um sprite de osso de
verdade depois, direto no CPUParticles2D "Particles" da cena.
```

<a id="cast-ring-scene"></a>
## `CAST_RING_SCENE`

```
Anel + barra do ritual VIVO (ver scripts/effects/cast_ring.gd) — editável
no editor. ANTES era game.draw_arc + draw_rect em MatchRenderer._draw_project;
virou cena a pedido do usuário 2026-08-27. RitualSystem._sync_cast_rings
instancia/posiciona/libera um por time (cast_ring_blue/red abaixo).
```

<a id="tower-upgrade-shockwave-scene"></a>
## `TOWER_UPGRADE_SHOCKWAVE_SCENE`

```
Onda de choque que EXPANDE da torre pra fora no instante em que um upgrade
termina (ver scripts/effects/tower_upgrade_shockwave.gd) — duplicata do
CastRing, pedido do usuário 2026-08-28: "igual a explosão da estrela da
morte". Disparada por RitualSystem._complete_project, caso "upgrade";
puramente visual, se autodestrói sozinha.
```

<a id="route-marker-scene"></a>
## `ROUTE_MARKER_SCENE`

```
FX_HadoukenCharge.tscn (carga de energia na torre durante o upgrade) tocava
em cima do CastRing durante o cast — removida a pedido do usuário
2026-08-28: duas cenas na mesma torre ao mesmo tempo, só o CastRing fica.
Script/cena continuam em scripts/HadoukenCharge.gd e scenes/
FX_HadoukenCharge.tscn, sem uso — não apagados, só desconectados daqui.
Marcador de destino no fim da rota do herói (ver scripts/effects/route_marker.gd).
ANTES era game.draw_arc raio 16 em MatchRenderer; virou cena editável
2026-08-27. RitualSystem._sync_route_markers instancia um por herói
(route_marker_blue/red abaixo).
```

<a id="vampire-grave-bolt-scene"></a>
## `VAMPIRE_GRAVE_BOLT_SCENE`

```
Bolinha de ectoplasma da lápide (ver _vampire_grave_strike/
_launch_vampire_grave_bolt em tower_system.gd), pedido do usuário
2026-08-22: "o fantasma some no meio da bagunça perto do alvo" — ele
agora fica PARADO em cima da própria torre fazendo o tapa, e é esta
bolinha (partícula pura, sem sprite — pedido "cria o projétil com
Particles2D") que viaja até o inimigo pra bater de verdade.
```

<a id="lich-cast-ring-scene"></a>
## `LICH_CAST_RING_SCENE`

```
Anel de energia (mesma cena da Onda de Fogo, ver ExplosaoFogo.tscn — era
ExplosaoNova.tscn/gelo até 2026-08-27) que estoura EM VOLTA DO PRÓPRIO
LICH no 6º frame do Tornado de Fogo — não no alvo (ver
_spawn_lich_missile_ring em troop_system.gd). Pedido do usuário
2026-08-22.
```

<a id="weapon-buff-effect-scenes"></a>
## `WEAPON_BUFF_EFFECT_SCENES`

```
As armas que a caixa do Torre_Orc_MeleeEspecial já mostra como decoração
(ver a cena) viram a mesma carga de verdade quando saem da caixa: uma
cópia de uma dessas cenas nasce grudada no grupo aliado que recebeu a
arma (ver _attach_weapon_effect_node). Sorteada entre as 3 a cada carga,
só pra dar variedade visual — todas valem o mesmo bônus (ver
game.ORC_WEAPON_CHARGE_STATS). WeaponBuffEffect3 entrou 2026-08-23.
```

<a id="effect-paths"></a>
## `EFFECT_PATHS`

```
Eram 53 `const NOME_SCENE := preload(...)` soltos. Viraram uma tabela de
CAMINHO em 2026-09-10, terceira e última rodada da caça ao reload do build web
no celular (ver docs/notas/data__lazy_art.md): prendiam 33 MB de arte de efeito
na memória desde o boot, e uma partida usa os efeitos de 2 heróis.

Os NOMES não mudaram e nenhum ponto de chamada foi tocado — `game.NOME_SCENE`
continua exatamente igual nos ~60 lugares que usam. Quem faz a ponte é o `_get`
de arcane_feint_match.gd, ver a âncora #get.

Efeito novo: acrescente a chave aqui e pronto. Não precisa re-exportar nada em
arcane_feint_match.gd — era isso que se fazia antes, e é o passo que sumiu.
```

<a id="scene"></a>
## `scene`

```
Devolver null pra nome desconhecido não é descuido, é contrato: o `_get` da
partida chama isto pra QUALQUER propriedade que o motor não ache no script, e
devolver qualquer coisa diferente de null pra um nome que não é efeito faria o
motor parar de procurar e quebrar a busca normal de propriedade.

A chave é convertida com String(nome) de propósito — `_get` entrega um
StringName, e não dá pra confiar que StringName e String se encontrem como
chave de Dictionary em toda versão do Godot.
```

<a id="get"></a>
## `_get` (em arcane_feint_match.gd)

```
`game.GAMMA_WAVE_EFFECT_SCENE.instantiate()` continua funcionando porque o
motor, ao não achar a propriedade no script, cai no `_get` — que devolve a cena
carregada na hora. Foi assim, e não trocando os pontos de chamada, porque eram
~60 lugares e 53 nomes: a chance de errar um era alta, e um `preload` esquecido
não faz barulho nenhum, só volta a segurar memória em silêncio.

O preço: nome de efeito escrito errado agora devolve null em vez de dar erro de
propriedade inexistente. O estouro continua acontecendo (null.instantiate()),
só que a mensagem é menos clara. Se um dia isso morder, o lugar de checar é
EFFECT_PATHS.
```
