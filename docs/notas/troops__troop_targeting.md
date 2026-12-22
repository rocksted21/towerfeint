# Notas de `scripts/troops/troop_targeting.gd`

<a id="paired-target-during-dodge"></a>
## O par volta a responder durante o desvio (2026-09-23)

O passo de combate roda antes do passo de movimento. Por isso, quando o
pareamento já aproximou um corpo a corpo do seu par, ainda pode existir um
`dodge_band` herdado da decisão anterior de marcha durante a consulta de alvo
daquele quadro. Além disso, a janela curta de nova busca sem alvo podia segurar
o primeiro golpe depois que a dupla entrava no alcance. Esses bloqueios
devolviam `-1` antes de considerar que a dupla já estava dentro do alcance — o registro
`[SEM ALVO PAREADA]` mostrou o par a 0,5–0,78 célula, com combate direto
permitido e alcance de 0,949.

Enquanto o desvio ou essa janela sem alvo ainda estiverem ativos,
`_attack_target_index` agora deixa a tropa responder somente ao seu próprio par,
depois de validar vida, lane, grid, alcance real e vaga. Se o par não estiver
pronto para combate, o comportamento de desviar e passar continua igual. A busca do índice reaproveita
`_target_decision_enemy` / `_target_decision_index` depois da primeira leitura,
sem varrer a tropa inteira a cada quadro.

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_targeting.gd — a MIRA da tropa (quebra de troop_combat.gd,
2026-09-09). Quem escolhe EM QUEM bater: o alvo provocado, o inimigo mais
perto/mais longe dentro do alcance, o parceiro de decapitação, o alvo ainda
não queimado, o alvo travado do quadro anterior, quem está bloqueando a
passagem, e as listas de aliados à frente / mais ferido pra habilidade de
suporte.

Nada aqui aplica dano — só devolve índice de tropa. Quem bate é o
troop_combat.gd (`_troops_fight`) e os módulos de dano.

Cache de índices por quadro (begin_frame/invalidate): as buscas percorrem só
os índices do outro time. Como o índice guardado é POSIÇÃO no array, qualquer
troca da lista o envelhece — no online o cliente troca game.troops inteiro a
cada snapshot (net_match), e nascimento/morte mexem no tamanho no meio do
passo. Por isso _enemy_indices_for também remonta quando game.troops.size()
mudou, e quem troca a lista inteira (net_match e troop_spawn._set_troops)
chama invalidate().
```

<a id="taunt-target-in-reach"></a>
## `_taunt_target_in_reach`

```
Isca (ver "taunt"/"taunt_radius" em troop_registry.gd — Corpo do Vampiro
decapitado): inimigo com taunt no alcance rouba o golpe de qualquer outro
alvo, o mais perto primeiro se houver mais de um. Fatiado de
_nearest_enemy_in_attack_range pra a variante ATOLEIRO — removida em
2026-09-18, o caminho ficou sem dono (mira "mais longe",
ver _farthest_enemy_in_attack_range) respeitar a MESMA prioridade de isca.
```

<a id="farthest-enemy-in-attack-range"></a>
## `_farthest_enemy_in_attack_range`

```
Igual a _nearest_enemy_in_attack_range, mas escolhe o inimigo MAIS LONGE
dentro do alcance — era da variante ATOLEIRO da torre DISTANCIA (troop
["variant_target_mode"] == "farthest", ver
TowerVariants._apply_variant_
mods). Pedido do usuario 2026-09-04: a gosma vai no alvo mais fundo que o
grid pega, pra frear a marcha antes. Isca (taunt) continua com prioridade,
mesma regra da versao "mais perto". Sem ninguem no alcance devolve -1.
```

<a id="nearest-unburned-enemy-in-attack-range"></a>
## `_nearest_unburned_enemy_in_attack_range`

```
Igual a _nearest_enemy_in_attack_range, mas pra quem é "ignite_only" (ver
"burn_ignite_only" em troop_registry.gd, Ossos Amaldiçoados) — pedido do
usuário 2026-08-27: "dá pra fazer a torre buscar novos inimigos sem
burn?". Golpe em quem já está pegando fogo não faz NADA pra essa tropa
(ver _apply_burn), então perseguir sempre o mais próximo desperdiçava a
chama nela num alvo que o time inteiro já estava batendo. Prioriza o mais
perto AINDA APAGADO; sem ninguém apagado no alcance, cai no comportamento
de sempre (mais perto, ainda queimando — continua batendo nele com dano
normal, só não acende de novo).
```

<a id="attack-target-index"></a>
## `_attack_target_index`

```
Quem este grupo vai golpear AGORA. Normalmente o mais perto (o de sempre,
_nearest_enemy_in_attack_range acima); mas um grupo carregando a arma da
torre elite do Orc (ver game._attach_weapon_effect_node) mira sempre o
inimigo com MAIS VIDA no alcance — pedido do usuário 2026-08-22: a arma é
carga única e quebra no golpe, então gastá-la no primeiro trastinho que
apareceu na frente não valia a pena. Mesmo critério "highest_hp" que a
torre Sentinela já usa pra escolher alvo (ver tower_system._tower_fire_once).

Uma seleção encontrada é reavaliada a cada 0,1s (10 Hz), com fases distribuídas
entre as tropas. Entre essas leituras, vida, lane/grid e alcance do alvo atual
continuam sendo validados; a vaga 1x1 é conferida de novo exatamente antes de
iniciar cada golpe. Se a vaga mudou de dono, a tropa escolhe outro alvo antes de
atacar. Quando não há alvo, a próxima busca continua espaçada em até 0,3s.
```

<a id="locked-enemy-index"></a>
## `_locked_enemy_index`

```
Índice em game.troops do alvo TRAVADO no início do golpe desta tropa (ver
"attack_locked_enemy" em _troops_fight), ou -1 se não há trava válida.
Identidade por is_same (nunca == : dois Dictionaries de conteúdo igual
bateriam), mesma convenção de troop_movement.gd. Válido = ainda vivo, mesma
lane, e dentro de _troop_attack_reach + MELEE_IMPACT_REACH_GRACE — a folga
que impede o tremor da linha de comer um golpe que já foi legítimo.
```

<a id="nearest-enemy-within"></a>
## `_nearest_enemy_within`

```
O inimigo vivo mais PERTO dentro de `max_distance`, ou {} se não tem ninguém.
Diferente de _blocking_enemy, que usa o alcance de encosto da própria tropa:
aqui quem chama escolhe a distância, porque o uso é detecção a longo alcance
(ver FLANK_DETECT_RANGE em TroopMovement) e não "estou em briga".
```

<a id="ally-ahead"></a>
## `_ally_ahead`

```
Aliado mais próximo na mesma lane que já esteja "à frente" (mais perto
do lado inimigo) de `troop` — ver "lifesteal_target": "ally_ahead" acima.
Time azul avança em +x, vermelho em -x (mesma convenção de
troop_movement.gd), então "à frente" é o maior |delta| na direção do
avanço. Devolve {} (nenhum aliado à frente) quando não acha ninguém.
```

<a id="nearest-enemy-index-at"></a>
## `_nearest_enemy_index_at`

```
Índice do inimigo mais perto de `source` (só precisa de x/lane/team —
aceita tanto uma tropa de verdade quanto um "fantasma" de posição fixa)
dentro de `atk_range`, ou -1 se não tiver ninguém. Mesma lógica de
_nearest_enemy_in_attack_range, mas por posição em vez de por índice de
tropa viva.
```
