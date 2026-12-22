# Notas de `scripts/troops/troop_death_effects.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_death_effects.gd — o que a tropa faz AO MORRER (quebra de
troop_abilities.gd, 2026-09-09). Reanimar (esqueleto), explodir (Diabrete e
a Pólvora), dividir (Slime) e decapitar (Vampiro — a cabeça que voa, o
corpo que desaba e o pulso do golpe).
```

<a id="explode-dying-troop"></a>
## `_explode_dying_troop`

```
--- Explosão de morte do Diabrete ---------------------------------------
Pedido do usuário 2026-08-25 ("explode ao morrer"): cada diabrete que cai
acende quem estiver do lado. Ligado em ts._damage_group, no ponto em que
um MEMBRO do pelotão chega a zero — não é uma vez por pelotão, é uma por
cabeça (três diabretes juntos = três estouros seguidos).

O dano NÃO sai na hora: _damage_group está no meio do laço de membros
quando chama isto, e a explosão chama _damage_group de novo (nos
vizinhos). O tween sem intervalo joga tudo pro próximo frame de
processamento, que é o mesmo truque que o resto do arquivo usa pra
atrasar golpe (ver _fire_lich_missile). Por isso a posição/lane/time são
copiados AGORA num "phantom": no frame seguinte o corpo já saiu de
game.troops.
```

<a id="blast-damage"></a>
## `blast_damage`

```
Fallback pra troop["death_blast_*"] (variante PÓLVORA da torre melee base,
ver TowerStats.TOWER_VARIANTS / TroopMovement._apply_variant_mods): o
estouro vira POR-INSTÂNCIA, não uma propriedade do tipo. Um Esqueleto
comum continua com 0 aqui e sai na linha de baixo.
```

<a id="resolve-death-blast"></a>
## `_resolve_death_blast`

```
Acerta TODO inimigo dentro do raio de uma vez (não escolhe alvo — é uma
explosão, ver _explode_dying_troop). Além do dano, ACENDE quem pegou:
assim o Diabrete não depende de um Demônio na frente pra que o próximo
diabrete do pelotão já encontre alvo queimando (ver "burn_bonus_mult" em
troop_registry.gd) — os estouros se alimentam entre si.
```

<a id="spawn-imp-death-blast"></a>
## `_spawn_imp_death_blast`

```
O estouro em si (ver IMP_DEATH_BLAST_SCENE) — nasce solto no nó da
partida, não pendurado no corpo do Diabrete: o corpo é liberado no mesmo
instante (ver ts._queue_troop_death) e levaria o efeito junto. Se
autodestrói sozinho (ver imp_burst.gd).
```

<a id="split-dying-troop"></a>
## `_split_dying_troop`

```
Divisão: o membro que acabou de morrer vira "split_on_death" slimes
menores (ver troop_registry.gd). Chamado de dentro de
TroopCombat._damage_group, no mesmo ponto do estouro do Diabrete — por
isso o corpo de verdade só nasce no frame seguinte (tween_callback), e
não no meio do laço de membros que está matando a tropa.

O "phantom" é uma foto do que interessa da tropa morta: quem chamou
continua mexendo no Dictionary original logo depois (removendo membros),
então guardar a referência daria um filhote nascendo com o estado errado.

**2026-09-21 — a cria da Rainha não divide.** Achado depurando "nível 1
também tá spawnando várias" depois do teto 1/2/3 de
SlimeTower._slime_core_fire: a Rainha sempre pare no visual_level 2
(SLIME_CORE_TROOP_LEVEL), e o teto de GERAÇÃO do split é o visual_level,
não o nível da torre (ver `generation` abaixo) — então UM slime_padrao da
Rainha (torre nível 1, teto de 1 viva) cascateava em 2 gerações ao morrer,
até 6 corpos extras que não contam pra `queen_cell` (nascem soltos, ver
`_resolve_slime_split`). O teto por-célula da Rainha continuava certo, o
campo só parecia furado. Corte: `troop.get("queen_cell", null) != null`
sai antes de olhar `split_on_death` — ela "PARE, e nada mais" (mitose é
regra do slime_padrao normal do exército, não da cria dela).
```

<a id="generation"></a>
## `generation`

```
Cascata por nível do reforço (2026-08-28, pedido do usuário): nível 1
só deixa a geração 0 (o slime original) dividir; nível 2 deixa a
geração 1 dividir de novo (2 -> 4 no total); nível 3 deixa a 2 também
(2 -> 4 -> 8). Sem este teto, um pelotão de slimes nunca saía de campo
— cada abate aumentaria o número de corpos pra sempre.
```

<a id="bloco-8"></a>
## `bloco-8`

```
Razão elevada à geração (ver comentário de "split_hp_ratio" em
troop_registry.gd): compõe a cada cascata em vez de aplicar sempre
sobre a vida cheia, senão o pelotão dobraria de vida total a cada
divisão em vez de só repartir a mesma vida em mais corpos.
```

<a id="slime-split-lane"></a>
## divisão na mesma lane

```
Põe os filhotes em campo. Cada um é um grupo próprio de 1 membro, nascido
na posição exata de quem morreu e na mesma lane: tanto o identificador da
lane quanto o `wide_offset` do corpo morto são preservados. Em particular,
não se espalham mais entre as extremidades da faixa larga, que fazia os
filhotes parecerem entrar em lanes vizinhas. `home_band` e
`wide_drift_target` recebem a mesma faixa para que o movimento posterior
também não os desloque.

O tamanho vem pela metade (ver "split_scale" em
TroopVisuals._update_troop_visual_node) — é o que diz ao jogador "isto
aqui é fruto de uma divisão", sem precisar de nenhum efeito novo.
```

<a id="bloco-10"></a>
## `bloco-10`

```
O Cuspe Corrosivo do Chefe (a poça que grudava E corroía em volta de onde o
tiro caía, "corrosive_spit_*" em troop_registry.gd) SAIU em 2026-09-05, na
faxina de identidade do Lumali. O motivo, do usuário: "não sei distinguir
direito o que cada coisa faz... só vejo um monte de gosma e ácido sendo
spammado pelas tropas e torres". Eram 7 fontes de `grudado` e 4 de
`corroido` no MESMO herói — o Chefe sozinho aplicava os dois, mais o
suga-vida, mais a boca. Hoje corroer é exclusividade da Slime Elite, grudar
é exclusividade das TORRES, e o Chefe ficou com um verbo só: engolir (e
arremessar a ninhada, ver slime_boss_spit.gd).
```

<a id="decap-seq"></a>
## `_decap_seq`

```
--- Decapitação do Vampiro (2026-08-31) ------------------------------
Skill de nível 3 do especial dos Mortos-Vivos (ver "decapitate_level" e as
entradas "vampire_head"/"vampire_body" em troop_registry.gd). Ao sofrer o
golpe LETAL uma vez, o Vampiro NÃO morre: a cabeça se solta e vira um drone
voador com HP próprio ("vampire_head") e o corpo sem cabeça continua
marchando com TAUNT ("vampire_body", "Isca"). Cada acerto da cabeça cura o
corpo ("Fome", ver "decapitated_body" em TroopCombat._apply_lifesteal). Se
os dois chegam vivos ao fim da virada, recompõem (ver _resolve_decapitations).
Um "decap_id" único liga as duas metades (ver TroopCombat._decap_partner).
```

<a id="decapitate-vampire"></a>
## `_decapitate_vampire`

```
Chamado de dentro de TroopCombat._damage_group, no lugar em que o membro
chegaria a 0. Devolve true = "não morra, eu tratei" (o grupo já virou o
corpo sem cabeça aqui dentro). A cabeça entra em campo no FRAME SEGUINTE
(mesma deferral por tween do _split_dying_troop do Slime, pra não mexer em
game.troops no meio do laço de combate).
```

<a id="resolve-decapitations"></a>
## `_resolve_decapitations`

```
Fim da virada (chamado de ArcaneFeintMatch._resolve_beat): toda cabeça-drone
viva cujo corpo também sobreviveu se REUNIFICA — o corpo volta a ser Vampiro
nível 3 com "recompose_hp" de vida e a cabeça some. Cabeça sem corpo (o
corpo caiu antes) simplesmente segue sozinha até morrer.
```
