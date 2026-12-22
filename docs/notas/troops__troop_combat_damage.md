# Notas de `scripts/troops/troop_combat_damage.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_combat_damage.gd — NÚCLEO DE DANO tirado de troop_combat.gd no split de
2026-08-31 (o arquivo tinha passado de 2400 linhas). Aqui mora só a conta
crua de "quanto HP sai (ou entra) do grupo": a rolagem final contra a vida
escalada, a defesa percentual (escudo consumível + armadura permanente +
célula do herói), o desvio de dano pro Chefe Slime, a suga-vida do Vampiro
e a cura de grupo. QUEM luta com QUEM, quando o golpe sai, os status
(fogo/medo/corrosão), a fúria e os VFX continuam em troop_combat.gd.

`combat` é a referência de volta pro TroopCombat (a fachada de combate) —
usada pros helpers compartilhados que ficaram lá: _has_status, _troop_stats,
_troop_buff_field, _hero_buff_value, _gain_fury, _troop_max_hp,
_combat_distance, _same_lane, _group_count, _ally_ahead, _decap_partner,
_spawn_lifesteal_heal_effect. `game`/`ts` são as mesmas referências que os
outros módulos de tropa recebem. Tudo aqui é `var` sem tipo de propósito:
TroopCombat referencia este arquivo por const (DAMAGE_SCALE etc), então
anotar `TroopCombat`/`TroopSystem` aqui fecharia um ciclo de parse.
```

<a id="damage-scale"></a>
## `DAMAGE_SCALE`

```
RESOLUCAO DE DANO (2026-08-29). O jogo foi escrito com dano 1-3 e vida 7-9.
Nessa escala nao cabe percentual nenhum: 25%% de 1 = 0.25, que arredonda pra
0 (imunidade) ou pra 1 (buff nao faz nada). Era a raiz do bug que o usuario
apontou — a defesa era `dano - reducao`, e com reducao 1 uma unica torre Orc
nivel 2 deixava a tropa IMUNE a todo ataque basico do jogo (a Celula de
Defesa, +4, deixava imune a quase tudo).

A correcao NAO mexe nas 105 linhas das tabelas — errar uma so deixaria ela
10x fora e seria quase invisivel. Em vez disso a conta corre em FLOAT dentro
de _damage_group e so vira inteiro no fim, multiplicada por DAMAGE_SCALE
contra uma vida que tambem foi multiplicada por DAMAGE_SCALE (ver
_troop_max_hp). Efeito: 1 de dano vira 10, 7 de vida vira 70, o
balanceamento nao muda em NADA — mas agora existe casa decimal pra um -15%%
significar alguma coisa.
```

<a id="defense-reduction-hard-ceil"></a>
## `DEFENSE_REDUCTION_HARD_CEIL`

```
NAO e teto de balanceamento (2026-08-29, pedido do usuario: "eu nao quero
teto de reducao de dano, quero que seja escalonavel"). A propria conta de
empilhar DENTRO de 100%% (ver _apply_armor_defense / TowerSupport._stack_
reduction) ja e o freio: cada torre de DEF nova so corta o dano que
SOBROU, entao a 5a torre rende bem menos que a 1a e o total tende a 100%%
sem nunca encostar. Este valor so existe pra impedir imunidade LITERAL
(100%% redondo) num cenario patologico de dezenas de torres — na pratica
nunca e alcancado.
```

<a id="troop-heavy-hit-ratio"></a>
## `TROOP_HEAVY_HIT_RATIO`

```
Proporção da vida máxima de UM membro que o hit precisa remover para tocar
a animação completa "hurt_<direção>". Hits menores sempre piscam em vermelho,
mas não interrompem movimento/ataque; dano igual ou acima de 30% da vida do
membro aciona o hurt. O valor usa a mesma escala interna de HP e dano.
```

<a id="damage-flash-duration"></a>
## `DAMAGE_FLASH_DURATION`

```
Flash vermelho de 0,30 s (ver DAMAGE_FLASH_COLOR abaixo, em ts._update_troop_visual_node)
— SEMPRE que dano acerta de verdade, não é sorteio (diferente de
TROOP_HEAVY_HIT_RATIO, que decide quando a animação completa de hurt toca).
O timer é atualizado no funil _damage_group e o alpha/tint decai com
game.animation_clock, sem criar Timer ou Tween por impacto.
```

<a id="damage-flash-color"></a>
## `DAMAGE_FLASH_COLOR`

```
Tom vermelho claro usado pela piscada garantida de dano. O renderer mistura
42% da cor no primeiro frame e reduz a força linearmente até
DAMAGE_FLASH_DURATION; mantém os demais tintes e alfa da tropa.
```

<a id="apply-armor-defense"></a>
## `_apply_armor_defense`

```
Escudo (ícone "shield", ver game._apply_armor_buff) absorve o golpe INTEIRO — o
dano vira 0 e o escudo perde 1 carga, some de troop.buffs se zerar. Sem
escudo, a redução permanente (ícone "armor") desconta um valor fixo. Os
dois nunca se somam no mesmo golpe: escudo cheio ignora a redução por
completo, ela só entra quando o escudo já foi consumido.

Reducao de dano em PORCENTAGEM (2026-08-29, pedido do usuario: "o meu intuito
era q o DEF e o ATK buffs reduzissem ou aumentasse um percentual do dano e
nao previnisse tudo"). Os valores continuam guardados como INTEIRO base 100
(15 = -15%%) de proposito: nada no jogo precisou trocar de tipo por causa
disso — nem o buff da torre, nem a celula do heroi, nem a UI.
```

<a id="armor-pct"></a>
## `armor_pct`

2026-10-01: o Tambor do Gorlas também entra como um fator sobre o dano
restante enquanto `drum_until` estiver ativo. Valor inicial: 20%, configurável
em `hero_skill_tuning.tres`. Ver `heroes__hero_skill_march.md#defesa`.

```
Torre e célula do herói empilham DENTRO de 100% (2026-08-29): "armor"."value"
já vem com as torres Bastião combinadas entre si (ver
TowerSupport._armor_buff_total), e aqui a célula "defesa" do herói entra
como mais um fator multiplicativo — 15% de torre + 15% de célula = 27,75%,
não 30%. Sem teto de balanceamento: o próprio empilhar dentro de 100% já
faz cada fonte nova render menos (ver DEFENSE_REDUCTION_HARD_CEIL). O
clamp abaixo só barra imunidade literal.
```

<a id="damage-group"></a>
## `_damage_group`

```
`allow_share` existe só pra travar a recursão do Chefe Slime (ver
"damage_share" em troop_registry.gd): o dano desviado pro corpo dele entra
por esta mesma função com `false`, senão um Chefe ao lado do outro ficaria
empurrando o mesmo golpe entre os dois pra sempre. Todo o resto do jogo
continua chamando com dois argumentos, igual sempre.
```

<a id="bloco-9"></a>
## `bloco-9`

```
Maldição do Infernal (2026-08-22, ver TowerStats.INFERNAL_ALTAR_STATS/
INFERNAL_IMP_STATS): amplifica TODO dano que o alvo marcado receber, de
qualquer fonte (torre ou tropa) — por isso o multiplicador entra aqui,
no ponto único por onde passa todo dano do jogo, e não em cada torre/
ataque separado. round() em vez de int() pra 1 de dano cru não virar 1
sempre (1 * 1.5 = 1.5 -> 2, não 1) — a maldição precisa DOER de verdade.
Escudo consumivel devolve 0.0 e o golpe morre AQUI — antes do maxi(..,1)
la embaixo, que senao faria o escudo deixar passar 1 de dano e o "absorve
o golpe INTEIRO" dele deixaria de ser verdade.
```

<a id="final-damage"></a>
## `final_damage`

```
Converte pra inteiro contra a vida ja multiplicada por DAMAGE_SCALE.
maxi(.., 1): golpe que existiu NUNCA vira zero. Sem isto o teto de
reducao ainda deixaria uma tropa muito bufada virar imune de fato contra
os golpes mais fracos — que e exatamente o bug que esta funcao conserta.
```

<a id="bloco-11"></a>
## `bloco-11`

```
Decapitação do Vampiro (nível 3, ver "decapitate_level" em
troop_registry.gd): o golpe letal NÃO mata — a cabeça sai voando
e o corpo continua. Só uma vez por vida (a flag "decapitated"
fica no dicionário). Precisa vir ANTES de tirar o membro da
lista: _decapitate_vampire recompõe o membro e transforma o
grupo no "vampire_body" no lugar.
```

<a id="bloco-12"></a>
## `bloco-12`

```
Diabrete explode ao morrer (ver "death_blast_*" em
troop_registry.gd) — por MEMBRO, cada um estoura o seu. O dano
em si só sai no frame seguinte (ver ts._explode_dying_troop):
aplicar aqui dentro seria _damage_group chamando _damage_group
no meio do próprio laço de membros.
```

<a id="bloco-13"></a>
## `bloco-13`

```
Divisão do Slime (ver "split_on_death" em troop_registry.gd):
mesma janela do estouro do Diabrete acima, e pelo mesmo motivo
— os filhotes só entram em game.troops no frame seguinte, senão
seria _damage_group mexendo na lista de tropas no meio do
próprio laço de membros.
```

<a id="bloco-14"></a>
## `bloco-14`

```
Reanimação dos Ossos Amaldiçoados (ver skeleton_reanimate.gd):
mesma janela/motivo da Divisão acima — o corpo reerguido só entra
em game.troops no frame seguinte, via tween. Só o melee_base do
Infernal reage; qualquer outro tipo sai na primeira linha.
```

<a id="share-damage-with-slime-boss"></a>
## `_share_damage_with_slime_boss`

```
Chefe Slime (2026-08-26, ver "damage_share"/"damage_share_radius" em
troop_registry.gd): desvia pro corpo do Chefe uma fração do golpe que ia
cair num ALIADO perto dele, e devolve quanto foi desviado pra quem chamou
descontar. É o "absorve dano" do especial do exército — o Chefe é o único
do jogo que protege o pelotão vizinho com a própria vida em vez de com um
escudo emprestado.

Nunca desvia pra ele mesmo (is_same contra o próprio Dictionary): o golpe
que acerta o Chefe é do Chefe. E o desvio entra com allow_share = false —
um Chefe não bebe o dano que o outro acabou de beber.
```

<a id="apply-lifesteal"></a>
## `_apply_lifesteal`

```
Suga-vida do Vampiro: cura, em cima do dano que o atacante acabou de
aplicar (ver "lifesteal" em troop_registry.gd). Por padrão cura o próprio
grupo que bateu, membro mais ferido primeiro, sem passar do HP máximo de
ninguém — "lifesteal_target": "ally_ahead" (Vampiro à distância, pedido
do usuário 2026-08-27: ele fica atrás dos melee, então a mordida cura
quem tá na frente dele na mesma lane, ver _ally_ahead; sem ninguém na
frente, cai de volta pro próprio esquadrão).
`damage_dealt` chega na escala das TABELAS (o que _troop_damage_roll devolve),
mas a vida foi multiplicada por DAMAGE_SCALE — sem o fator aqui, a suga-vida
curaria 1 contra uma vida de 70 e teria virado enfeite. Bug introduzido e
corrigido no mesmo dia (2026-08-29), junto com a escala nova.
```

<a id="bloco-17"></a>
## `bloco-17`

```
Sem isto o roubo de vida não tinha NENHUM feedback visual — pedido do
usuário 2026-08-26. Só estoura se algo foi curado de verdade (grupo já
no HP cheio não gasta partícula à toa). Nasce em cima de quem CUROU
de fato (o aliado da frente, quando é o caso) — não de quem mordeu.
```

<a id="lifesteal-heal-amount"></a>
## `_lifesteal_heal_amount`

```
Quanto de vida a suga-vida de `attacker` recupera a partir de
`damage_dealt`, já na escala das TABELAS de vida (o *DAMAGE_SCALE aqui
paga a multiplicação que _damage_group faz no HP — sem ele a suga-vida
curava 1 contra vida de 70, bug de 2026-08-29). 0 se a tropa não suga.
```

<a id="ratio"></a>
## `ratio`

```
"variant_lifesteal" (2026-09-02, ver TOWER_VARIANTS.melee_especial.escolta):
rouba-vida da VARIANTE de torre, por INSTÂNCIA da tropa — soma com o
lifesteal do TIPO (registry, ex.: zombie/vampire), não substitui. Uma
tropa que já suga vida por natureza e nasceu ESCOLTA suga ainda mais;
a maioria (sem lifesteal de tipo) só ganha o da variante.
```
