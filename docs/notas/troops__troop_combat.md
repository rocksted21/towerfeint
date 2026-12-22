# Notas de `scripts/troops/troop_combat.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_combat.gd — bloco de COMBATE tirado de troop_system.gd no split de
2026-08-22 (o arquivo tinha passado de 1900 linhas). Aqui mora tudo que
decide QUEM luta com QUEM, quando o golpe sai, quanto dano rola, e aplica
esse dano/buff/status/morte no Dictionary da tropa. Ataques ESPECIAIS de
verdade (Lich, Beholder, Cobra do Vampiro, splash do Gnoll) moraram pra
troop_abilities.gd — este arquivo só decide O CICLO de ataque genérico e o
dano cru, quem dispara a skill especial é o outro módulo.

`ts` é a referência de volta pro TroopSystem (a fachada que junta os 4
módulos, ver troop_system.gd) — usado sempre que este arquivo precisa
chamar algo que mora em movimento/habilidades/visual (ex.:
_form_combat_groups, _fire_boomerang_attack, _animation_duration).
Chamadas a funções deste PRÓPRIO arquivo continuam diretas, sem `ts.`.

As 2 skills do Lich, na ordem em que se alternam a cada cast (ver
"lich_skill_turn" mais abaixo) — Tornado de Fogo / Pilares de Fogo.
Chegou a ter 3 (com o Grimório no meio, 2026-08-27) mas o usuário tirou
na hora ("ele tá soltando uma skill antiga, os livros, remove essa") —
o Grimório (_fire_lich_book_spell) continua existindo no código, só não
entra mais no rodízio.
```

<a id="lich-busy-idle-after"></a>
## `LICH_BUSY_IDLE_AFTER`

```
Respiro depois que a skill termina de sair de verdade (ver "lich_busy_until"
mais abaixo) antes do Lich poder andar/agir de novo — pedido do usuário
2026-08-27: "quando ele terminar, fica meio segundo em idle, e depois
anda".
```

<a id="dmg-core"></a>
## `dmg_core`

```
Núcleo de dano (rolagem final, defesa %, desvio pro Chefe Slime, suga-vida,
cura de grupo), extraído em 2026-08-31 — ver troop_combat_damage.gd. As
consts DAMAGE_SCALE/DEFENSE_REDUCTION_HARD_CEIL/hurt/flash abaixo viraram
apelido pras de lá (pra `TroopCombat.X` continuar resolvendo em
troop_visuals/movement/abilities/renderer), e _damage_group/
_apply_armor_defense/_share_damage_with_slime_boss/_apply_lifesteal/
_lifesteal_heal_amount/_heal_group viraram repasse de 1 linha.
```

<a id="fire"></a>
## `fire`

```
Fogo/DOT (status "queimando": acender/empilhar/estourar/espalhar/estender,
fogo-no-golpe, e o tick por frame do fogo e da poça), extraído em
2026-08-31 — ver troop_combat_fire.gd. As consts BURN_* abaixo viraram
apelido pras de lá (pra `TroopCombat.BURN_STATUS` continuar resolvendo em
troop_visuals/renderer), e _apply_burn/_apply_attack_burn/_extend_burn/
_tick_burning_troops/_tick_goo_troops viraram repasse de 1 linha.
```

<a id="stagger"></a>
## `stagger`

```
ESPAÇAMENTO DOS GOLPES no tempo (2026-09-07, queda de FPS na fase de
combate) — ver troop_attack_stagger.gd e attack_stagger_tuning.gd. Decide o
deslocamento de fase de cada tropa (_arm_attack_clock) e o teto de golpes
que podem COMEÇAR no mesmo quadro (o `allow_swing` em _troops_fight).
```

<a id="bloco-6"></a>
## `bloco-6`

```
A fusão de grupos deixou de ser TODO quadro em 2026-09-07: é um laço
O(n²) com reinício a cada fusão, e no late game era o mais caro do
quadro. Fundir um sexto de segundo mais tarde não muda nada visível —
ver AttackStaggerTuning.group_merge_interval, que é onde se ajusta (0
devolve o comportamento de antes).
```

<a id="bloco-7"></a>
## `bloco-7`

```
O PRÓPRIO Chefe, de boca aberta: a sucção ocupa o gesto de ataque
inteiro (a animação de golpe está travada nos quadros de boca
aberta, ver TroopVisuals._slime_suction_frame), então ele não
dispara a Ninhada no meio dela.
```

<a id="bloco-8"></a>
## `bloco-8`

```
Dando a volta (ver TroopMovement._advance_flank_maneuver): NÃO bate
no meio da manobra — 2026-08-29, observação do usuário, "se ele vai
flanquear ele vai apenas se posicionar e esquecer o ataque".

É o outro lado do "anda ou bate": em vez de o golpe congelar o passo
(o que travava a manobra e fazia ela estourar o tempo), o elite
simplesmente abre mão do dano enquanto se reposiciona. A manobra sai
limpa e rápida, e passa a ter um custo de verdade — ele troca dano
por posição. Mesmo tratamento do medo acima: relógio armado, então
ao fechar o cerco ele já volta batendo na hora.
```

<a id="bloco-9"></a>
## `bloco-9`

```
TETO DE GOLPES DO QUADRO estourou (ver
troop_attack_stagger.gd). Mesmo tratamento do golpe pendente
do orc em fúria logo abaixo: segura o relógio EXATAMENTE no
limiar (sem regredir, sem disparar) e tenta de novo no quadro
seguinte — o golpe não se perde, só espera a vez.
```

<a id="cast-duration"></a>
## `cast_duration`

```
Lich (ver "cast_duration" em troop_registry.gd): em vez de
atirar na hora, entra em "casting" — mostra a animação
casting_*_lvl* (Lich.tscn) por esse tempo, e só dispara de
verdade em ts._resolve_pending_casts. Alterna entre as 2
skills dele (Tornado de Fogo / Pilares de Fogo) a cada
cast. Pedido do usuário 2026-08-27: "ele tá muito
apressado" — o cast agora vem com um momento de verdade
(ver _spawn_lich_cast_gather logo abaixo, reunindo chamas
ao redor dele) em vez de só trocar de pose na hora.
```

<a id="bloco-11"></a>
## `bloco-11`

```
Guarda contra reiniciar o cast por cima de si mesmo se o
ciclo de ataque for mais curto que o próprio cast_duration
— sem isto "casting_until" seria empurrado pra sempre e o
golpe nunca sairia. A trava de "lich_busy_until" (ver
comentário dela mais abaixo) entra na MESMA guarda: sem
isso, um attack_cycle curto reiniciaria um cast NOVO em
cima dos tiros do cast anterior ainda saindo (casting já
virou false bem antes dos 3 tornados terminarem) —
pedido do usuário 2026-08-27, "eu quero calma".
```

<a id="bloco-12"></a>
## `bloco-12`

```
Trava o alvo de QUANDO O CANTO COMEÇOU (ver
"casting_locked_enemy" em
ts._resolve_pending_lich_fires) — pedido do usuário
2026-09-01: "começou a gastar, TERMINA". Antes, se o
alvo original morresse (ou saísse do alcance) durante
o cast, o Lich terminava o canto inteiro e desistia
do golpe no fim — a animação "ameaçava e não fazia
nada". O Míssil/Pilar de Fogo já são golpes em
ÁREA/PIERCING que nem precisam de alvo pra sair (ver
comentários deles); só o Grimório precisa de um alvo
de verdade, e agora usa este travado como reserva.
```

<a id="skill-turn"></a>
## `skill_turn`

```
A skill é decidida AGORA (início do cast), não no fim —
mesma convenção de sempre (era pro Grimório saber cedo
que ia precisar mostrar pentagrama/mesa; ele saiu do
rodízio 2026-08-27 mas o padrão ficou).
```

<a id="busy-duration"></a>
## `busy_duration`

```
Trava de "ainda ocupado" (ver "lich_busy_until" em
ts._move_troops, TroopMovement) — pedido do usuário
2026-08-27: "eu quero calma, ele não vai andar até
terminar de soltar os 3 tornados, e depois fica meio
segundo em idle". O Tornado solta LICH_MISSILE_SHOT_COUNT
tiros espaçados de LICH_MISSILE_SHOT_STAGGER (1 por
segundo) DEPOIS do cast — a trava cobre cast + todos os
tiros + o respiro final, então o Lich fica parado o
tempo INTEIRO, não só durante o cast.
```

<a id="bloco-15"></a>
## `bloco-15`

```
Diabrete nível 3 "voa" pro ataque (pedido do usuário
2026-08-25, mudança de plano do design original: entra
no ar tocando "voando" — ver ts._update_troop_visual_node
pro nome irregular da animação — por 1 ciclo inteiro;
quando esse ciclo termina (ver
_resolve_pending_imp_flights), vira o ataque NORMAL de
sempre (attack_*_lvl3, mesmo atraso de frame do nível
1/2) e só desce depois que o golpe sai.
```

<a id="use-kamehameha"></a>
## `use_kamehameha`

```
Beholder Infernal alterna entre 2 skills a cada golpe
(mesmo padrão de contador do Lich, ver
"lich_skill_turn" acima): kamehameha (feixe, refeito
do ZERO 2026-08-25, ver beholder_troop_kamehameha.gd —
sem nenhuma peça da Torre Vampire Especial) e
explosão ocular (bola de energia que viaja devagar,
piscando dano em área pelo caminho — ver
_fire_beholder_eye_burst em troop_abilities.gd).
```

<a id="beam-damage"></a>
## `beam_damage`

```
O feixe CRESCE até o alvo (ver GROW_DURATION em
beholder_troop_kamehameha.gd) — o golpe entra quando
a ponta chega lá, não quando o feixe nasce.
_resolve_ranged_impact (não _apply_ranged_hit) —
2026-08-27: era o outro, e o feixe nunca acendia
nada (a bola de fogo em área só está pendurada
nesse caminho, ver _resolve_beholder_vampire_
fireball acima). Precisa do enemy_index (já
calculado no início do laço) pra saber onde a
área acende.
```

<a id="ranged-damage"></a>
## `ranged_damage`

```
O dano é ROLADO aqui (é o golpe desta tropa, com os
buffs que ela tem AGORA) mas só ENTRA quando o
projétil encosta — ver `on_hit` em
ts._fire_beholder_projectiles, 2026-08-26.
```

<a id="bloco-19"></a>
## `bloco-19`

```
Diabrete nível 1/2 (ver "imp" em
TROOP_ATTACK_IMPACT_FRAMES): o rojão só sai no 4º
frame do arremesso. Guarda só o RELÓGIO — quem
resolve (_resolve_pending_ranged_fires) revalida o
alvo do zero, mesma convenção do
_resolve_pending_lich_fires (o inimigo mirado agora
pode ter morrido/saído do alcance até lá).
```

<a id="bloco-20"></a>
## `bloco-20`

```
GOLPE ANTERIOR AINDA PENDENTE (2026-09-01, bug do usuário: "orc
com o buff de fúria ativo, ataca rápido mas os hits não causam
dano"). attack_impact_at/attack_locked_enemy são UM slot só
por tropa. Com o ciclo de ataque encurtado pela fúria (ver
FURY_RECOVERY_PER_STACK/_troop_attack_anim_speed), era
possível o relógio completar um ciclo NOVO antes de
_resolve_pending_melee_impacts ter resolvido o golpe
anterior — e o código abaixo sobrescrevia os dois campos,
cancelando o dano que já estava a caminho sem nunca
aplicá-lo. O sprite continuava girando rápido (por isso "o
buff funciona"), só o dano sumia. Aqui a gente segura o
relógio no limiar do ciclo (sem regredir, sem disparar de
novo) até o golpe pendente resolver em
_resolve_pending_melee_impacts; no frame seguinte ele volta
a cair no ramo de baixo normalmente.
```

<a id="bloco-21"></a>
## `bloco-21`

```
TRAVA DE ALVO (2026-08-31, bug do usuário: "zumbi e esqueleto
ficam parados fazendo animação de ataque no vento, não acertam
nada"). O golpe só COMEÇA com um inimigo dentro de
_troop_attack_reach, mas o impacto do melee lento (zumbi/
esqueleto sem fúria: 6 quadros = 0.5s a 12fps) só resolve meio
segundo depois. Nesse meio segundo o empurra-empurra da horda
(_sidestep_around, _drift_inside_wide_lane, investida pós-vitória)
arrasta o alvo alguns décimos de célula pra fora do alcance — e
como _resolve_pending_melee_impacts refazia a busca com o alcance
CRU, o golpe caía no vazio. O orc não sofre disso: a fúria
acelera a animação e o impacto sai antes de a horda se mexer.
Guardando o alvo do início do golpe e honrando ele no impacto
com uma folga curta (MELEE_IMPACT_REACH_GRACE), o golpe que já
foi legítimo não é mais comido pelo tremor da linha.
```

<a id="golem-ranged"></a>
## `golem-ranged`

```
2026-10-01, pedido do usuário: "era pro golem se comportar como ranged... atacar
o pedregulho e a gama wave assim que detectar alguém a 3".
O Golem (stone_gnoll) ganhou "ranged": true de volta, mas NÃO cai no tiro
genérico (_fire_beholder_projectiles) — esse foi o bug de 2026-09-18 que matou
as duas skills. No ramo de atirador ele tem caso próprio ("boulder_throw") que
chama _begin_impact_swing, o MESMO armador do golpe melee: seta
attack_impact_at + attack_locked_enemy, e no quadro de impacto
_resolve_pending_melee_impacts alterna pedregulho / Onda Gama (bloco-29).
Ser "ranged" tira ele do pareamento 1x1 / vaga de briga do corpo a corpo
(TroopPairing) e faz parar no alcance de atirador.
Alcance: range 2.0 + ESPECIAL_REACH_BONUS 1.0 = mira a 3.0.
```

<a id="slot-by-troop-type"></a>
## `_slot_by_troop_type`

```
Cache tipo-de-tropa -> slot de torre, montado uma vez a partir de
MatchConfig.HERO_ROSTERS (ver _troop_attack_recovery). Fica aqui e não numa
const em troop_registry.gd de propósito: escrito à mão, a tabela sairia do
ar no dia em que um herói novo entrar no roster.
```

<a id="troop-attack-cycle"></a>
## `_troop_attack_cycle`

```
Ciclo completo de um golpe: a animação de ataque INTEIRA + o respiro em
idle. Somar a duração da animação é o que garante que o clipe sempre
termine antes do próximo golpe começar — era exatamente isso que faltava
(com o antigo intervalo fixo de 0,72s, um clipe de 9 ou 12 frames a 12 fps
já estourava o intervalo sozinho e a tropa reatacava por cima de si mesma,
sem nunca cair no idle).

`recovery_scale` (sorteado no nascimento, ver ts._make_troop) espalha só o
respiro, e "attack_interval" de game.TROOP_TYPES continua valendo como PISO
do ciclo (Gnoll de Pedra, 2026-08-21) — nenhum número antigo foi perdido.
```

<a id="cycle"></a>
## `cycle`

```
A animação também encurta (o sprite roda mais rápido, ver
_troop_attack_anim_speed) — o ciclo tem que contar a duração REAL do
clipe, senão o orc furioso ficaria esperando parado o tempo de uma
animação lenta que já terminou.
```

<a id="bloco-25"></a>
## `bloco-25`

```
variant_attack_interval_mult: variantes CERTEIRO/RAJADA (DISTÂNCIA) e
AVANÇO (ESPECIAL, 0.7 = 30% mais rápido). Multiplica DEPOIS do piso de
propósito — a variante pode furar o "attack_interval" da tropa, é o
ponto dela. 1.0 pra quem não tem variante (ver TowerVariants).
```

<a id="arm-attack-clock"></a>
## `_arm_attack_clock`

```
Sem inimigo ao alcance (ou impedida de brigar por medo/intro/outro): o
relógio fica ARMADO, parado no ponto exato em que o próximo golpe sai.
Assim a tropa que marchou até o inimigo bate NO INSTANTE do encosto — o
respiro só existe entre um golpe e o seguinte, nunca antes do primeiro
(pedido do usuário, 2026-08-22).
```

<a id="cycle-2"></a>
## `cycle`

```
...menos o deslocamento de fase DESTA tropa (2026-09-07, ver
troop_attack_stagger.gd): a leva que nasceu junta e encostou junta na
linha inimiga entra batendo em quadros DIFERENTES, e depois disso nunca
mais volta a coincidir sozinha. Com phase_jitter = 0 o valor é 0 e este
arquivo volta a se comportar exatamente como antes.
```

<a id="formation-broken-duration"></a>
## `FORMATION_BROKEN_DURATION`

```
Quanto tempo um grupo fica com a formação quebrada depois de ser flanqueado
(ver TroopMovement._break_formation). TEM que ser temporário: era permanente
até 2026-08-29 e isso apagava o efeito sozinho no late game — cada grupo que
levava um flanco parava de bloquear PRA SEMPRE, então depois de alguns
minutos ninguém mais travava ninguém, nenhum elite ficava preso, e a manobra
nunca mais disparava (o usuário reportou exatamente isso: "no late game não
vi o flanqueamento acontecendo"). Com prazo, a janela de passagem é um
prêmio pela manobra e o campo volta ao normal depois.
```

<a id="bloco-29"></a>
## `bloco-29`

```
Gnoll de Pedra (ver "boulder_throw" em troop_registry.gd):
alterna Onda Gama / arremesso de pedregulho a cada golpe —
mesmo padrão de contador do Lich (ver "lich_skill_turn" em
ts._troops_fight), pedido do usuário 2026-08-22.
```

<a id="enemy-index"></a>
## `enemy_index`

```
Primeiro tenta o alvo TRAVADO no início do golpe (ver
"attack_locked_enemy" em _troops_fight): se ele ainda está vivo,
na mesma lane e dentro do alcance + MELEE_IMPACT_REACH_GRACE, o
golpe cai nele mesmo que o tremor da linha o tenha empurrado um
pouco pra fora do alcance cru. Sem alvo travado válido, cai na
busca de sempre (mais perto ao alcance) — que continua sendo a
regra pra quem não passou pelo ramo de melee acima (splash já
saiu antes) ou perdeu o alvo de vez.
```

<a id="combo-length"></a>
## `combo_length`

```
Combo solo do Gnoll (ver "combo_length" em
troop_registry.gd, pedido do usuário 2026-08-22): a cada N
golpes normais, o N-ésimo vem reforçado (mais dano + marca
de X-Slash). Sem combo_length, nenhuma tropa entra aqui
(fica 0 sempre).
```

<a id="bloco-32"></a>
## `bloco-32`

```
(Aqui ficava a marca "wants_flank", que fazia o elite querer
rodear depois do primeiro golpe frontal. Saiu no teste de
2026-08-29: agora ele nem chega a golpear de frente, decide pela
DISTÂNCIA antes do contato — ver FLANK_DETECT_RANGE em
TroopMovement.)
Efeito visual do golpe (ver "melee_impact_vfx" em
troop_registry.gd) — só aparência, não muda o dano.
```

<a id="bloco-33"></a>
## `bloco-33`

```
Estouro do INSTANTE do impacto (ver "hit_flame" em
troop_registry.gd) — nasce no ALVO, independente do vfx
acima (o tridente do Demônio continua tendo os dois: a
chama saindo da arma E o estouro chegando na vítima).
```

<a id="bloco-34"></a>
## `bloco-34`

```
Bote do Slime Padrão (2026-08-30) — gelo/fogo por nível, só
a cara do sprite daquele nível (ver
_spawn_slime_padrao_bite_vfx: nenhum status sai daqui desde
2026-09-05). nv1 (esporo) não tem nada: a Divisão sozinha é
o ganho dele.
```

<a id="execute-bonus"></a>
## `execute_bonus`

```
GUME (variante da elite). Refeito 2026-09-26 — a versão antiga (CARRASCO,
09-02) olhava a vida ANTES do golpe e somava o fiapo ao dano; esse extra
passava pela armadura/escudo/Chefe Slime/Falange e quase nunca matava, e
quem já estava abaixo de 30% morria do golpe normal (1,4x) de qualquer jeito.
Resultado: a execução nunca era vista.

Agora: golpe normal primeiro; se o alvo SOBREVIVEU com vida <= 30% da
máxima, TroopCombatDamage._execute_group zera a vida direto (ignora defesa)
e sai o X de corte grande em cima dele. Vampiro decapitado NESTE golpe não
é executado de novo (o corpo sem cabeça acabou de nascer).
```

<a id="bloco-36"></a>
## `bloco-36`

```
Explosão em área da Slime Elite (ver _spawn_slime_elite_burst)
— mesma janela do resto dos status, depois do dano. O Slime
Padrão tinha um extra por nível aqui (gelo grudava, fogo
queimava) que saiu em 2026-09-05: ver o bloco de comentário
de _spawn_slime_padrao_bite_vfx.
```

<a id="frame-number"></a>
## `frame_number`

```
A maioria das entradas é um int só (mesmo quadro nos 3 níveis). O
Slime à Distância (2026-08-30) é o primeiro caso em que o quadro do
golpe muda por NÍVEL (gelo cospe no 5º, elétrico/sangue no 6º) — ver
"slime_ranged" em impact_frames.gd. Dictionary aqui é só pra essa
entrada; o resto do jogo continua com int puro.
```

<a id="bloco-38"></a>
## `bloco-38`

```
Dividido pela velocidade da animação (ver _troop_attack_anim_speed): o
frame de impacto é o mesmo NÚMERO de frame, mas com o sprite rodando
mais rápido ele chega antes no relógio. Sem isto, o golpe do orc
furioso sairia depois da animação já ter passado do ponto do impacto.
```

<a id="attack-facing-hysteresis"></a>
## `ATTACK_FACING_HYSTERESIS`

```
Pra que lado o corpo olha ao encarar `target` — vale pra ataque, pro idle de
quem está engajado e pra qualquer animação que precise apontar pra um inimigo.

Comparava LANE (2026-08-29): `int(target.lane) - int(attacker.lane)`. Isso era
certo no mapa antigo, de duas lanes estreitas, onde lane E altura eram a mesma
coisa. No campo único (ver game.FIELD_LANE) TODO MUNDO está na mesma lane — a
altura virou o wide_offset — então a diferença dava zero sempre e o jogo
inteiro travou em "side". O usuário reportou: "a animação tá sempre em
side_attack, side_idle, side_walk... uma tropa não pode fazer animação de side
se tiver engajada com uma tropa que está ao sul ou norte".

Agora usa a FILEIRA real (_troop_row, que já resolve lane + wide_offset) e o
eixo DOMINANTE decide, mesma regra que a torre já dizia seguir (ver
_infernal_shot_facing em tower_system.gd) e que a carga do esqueleto usa: se o
inimigo está mais pro norte/sul do que pros lados, o corpo vira pra ele.
Histerese 2026-09-01 (pedido do usuário, print de um slime "especial"
travado de brigo: "ele fica virando rapidamente de costas... às vezes faz
animação DOWN sem sentido"): TroopVisuals chama esta função TODO FRAME
enquanto a tropa está parada encarando o bloqueio (ver
ts._troop_is_blocked em troop_visuals.gd), e dx/dy oscilam por jitter de
verdade — empurra-empurra entre corpos vizinhos, hop de impacto, o próprio
avanço em subpixel — mesmo com os dois lados parados um na frente do
outro. Perto do empate (|dy| ≈ |dx|) esse jitter troca o eixo escolhido de
um quadro pro outro, e a tropa gira de perfil pra de frente e volta sem
nunca ter se mexido de verdade. Tropas GRANDES (a "especial", escala maior
em TroopVisuals.ESPECIAL_TROOP_SCALE) sentem mais porque o próprio corpo
empurra mais forte os vizinhos, gerando mais jitter em cima do mesmo
empate geométrico.

A margem só entra quando dá pra saber qual eixo a tropa já estava usando
("attack_facing_axis", gravado na própria tropa — Dictionary é referência,
mesmo truque de "march_last_x" em TroopVisuals._refresh_marching): o eixo
atual precisa estar CLARAMENTE maior, não só empatado, pro corpo trocar de
direção. Sem eixo anterior (primeiro golpe da tropa) usa a regra crua de
sempre.
```

<a id="bloco-40"></a>
## `bloco-40`

```
Rola o dano de um ataque normal, incluindo o multiplicador da espada
persistentemente equipada pela Elite do Orc e os bônus de execução. Não há
rolagem de críticos. O efeito visual da espada é disparado pelo resolvedor
no mesmo passo em que aplica este dano.
```

<a id="max-attack-bonus"></a>
## `MAX_ATTACK_BONUS`

```
Teto do bonus de ataque acumulado: +200% (bate 3x). O ataque SOMA os
percentuais das torres (nao empilha dentro de um limite como a defesa
faz), entao aqui o teto e de balanceamento de verdade — empilhar torre de
arma com a Celula de Forca nao pode virar um numero que nenhuma vida do
jogo aguenta.
```

<a id="apply-weapon-smash"></a>
## `_apply_weapon_smash`

```
O método atual `_land_weapon_attack` anima e mostra o impacto da espada
persistente da Elite do Orc no mesmo passo em que o golpe normal aplica dano.
Não remove o item, não causa dano extra e não empurra o alvo.
```

<a id="apply-shot-recoil"></a>
## `_apply_shot_recoil`

```
--- Disparo à distância de tropa + chegada do projétil: SÓ REPASSE. O
corpo foi pra troop_ranged_fire.gd (TroopRangedFire) no split de
2026-08-31 — recoil/throw-kick, os dois atrasos (rojão nível 1/2, voo do
nível 3), _fire_ranged_shot_now, cena de tiro por nível do Slime, e todo
o pacote de impacto (dano/suga-vida/fogo/gosma/zona do Diabrete nv3/bola
de fogo do Beholder). Só as 6 funções que _troops_fight chama direto
ganharam repasse; as outras 4 eram uso interno do bloco.
```

<a id="weapon-throw-range"></a>
## Alcance da espada persistente

A espada acompanha o alvo e o alcance normais da tropa. Ela não é um
projétil independente e não estende o alcance do ataque.

<a id="melee-support-reach"></a>
## `MELEE_SUPPORT_REACH`

```
Alcance de ATAQUE do corpo a corpo, separado do alcance que faz a tropa
PARAR de marchar (_troop_is_blocked, que continua no TROOP_MELEE_RANGE de
0.78 pras duas linhas ainda se encostarem na tela — sem isso elas parariam
a uma celula e meia uma da outra, golpeando o ar).

Motivo (2026-08-29, depois de desligar o pelotao): com cada corpo ocupando
espaco proprio e parando 0.7 celula atras do aliado da frente
(TroopMovement.ALLY_FOLLOW_GAP), quem estava na segunda fileira ficava a
~1.48 do inimigo — fora dos 0.78 de alcance. Ou seja: um swarm de 20 corpos
fazia o trabalho de 2, os outros 18 so ocupavam espaco. Era isso que fazia o
amontoado parecer engarrafamento em vez de horda, e era isso que tirava a
forca do exercito do VAMPIRO, que e swarm por identidade.

1.55 cobre exatamente DUAS fileiras (0.78 da linha de frente + 0.7 de
espacamento = 1.48, com folga). A terceira fileira cai em ~2.18 e continua
de fora — o volume vira forca, mas nao vira uma lane inteira batendo de uma
vez de qualquer distancia.

Isto e o que o sistema de pelotao acertava — numero virar forca — sem o
multiplicador que estragava todo buff (ver _can_join_groups). Aqui cada
corpo bate o dano DELE, com o buff DELE: soma, nao multiplica.
```

<a id="melee-impact-reach-grace"></a>
## `MELEE_IMPACT_REACH_GRACE`

```
Folga do alcance SÓ no frame de impacto de um golpe já iniciado, pro alvo
travado (ver "attack_locked_enemy" em _troops_fight / _locked_enemy_index).
O golpe começou com o inimigo dentro do alcance cru; nos ~0.5s até o
impacto do melee lento a horda empurra o alvo alguns décimos de célula.
0.5 cobre esse arrasto (marcha = 0.68 célula/s) sem deixar o golpe
alcançar a TERCEIRA fileira (~2.18): 1.55 + 0.5 = 2.05, ainda de fora.
```

<a id="especial-reach-bonus"></a>
## `ESPECIAL_REACH_BONUS`

```
A tropa "especial" ganha alcance a mais (2026-08-29). Ela e ARTILHARIA: se
posiciona 2 grids atras da linha de frente (ver TroopMovement.SLOT_STANDOFF) e
precisa alcancar de la. Sem isto ela pararia a ~2.78 do inimigo com alcance
2.0 — ficaria parada sem atirar, bonita e inutil.
```

<a id="damage-scale"></a>
## `DAMAGE_SCALE`

```
Apelidos das consts que migraram pro troop_combat_damage.gd no split de
2026-08-31 — ficam aqui pra `TroopCombat.DAMAGE_SCALE`, `.DAMAGE_FLASH_*` e
`.TROOP_HEAVY_HIT_RATIO` continuarem resolvendo em troop_visuals/
troop_movement/troop_abilities/match_renderer sem tocar naqueles arquivos.
```

<a id="burn-status"></a>
## `BURN_STATUS`

```
--- Fogo / DOT: apelidos e repasses -----------------------------------
O bloco de fogo saiu pro troop_combat_fire.gd no split de 2026-08-31. As
consts BURN_* ficam aqui como apelido pra `TroopCombat.BURN_STATUS` /
`.BURN_MAX_STACKS` etc continuarem resolvendo em troop_visuals /
match_renderer / (comentários de) troop_registry sem tocar naqueles
arquivos. As GOO_* NÃO migraram — seguem definidas mais abaixo, usadas
também por _troop_attack_cycle e _apply_goo.
```

<a id="lich-ember-aura-reapply"></a>
## `LICH_EMBER_AURA_REAPPLY`

```
Aura de Brasa do Lich (ver "ember_aura_level"/"ember_aura_radius"/
"ember_burn_damage" em troop_registry.gd): do nível mínimo pra cima, todo
inimigo dentro do raio pega "queimando" sem o Lich atacar. Roda a cada
frame junto dos outros ticks de status — não depende de o Lich estar
lutando (mesmo motivo de _tick_burning_troops). A LichFireAura (cena) só
fica VISÍVEL do nível mínimo pra cima — ver _sync_lich_ember_aura em
troop_visuals.gd.
```

<a id="bloco-51"></a>
## `bloco-51`

```
--- Ataques por nível do exército Slime (2026-08-30) ------------------
Os sprites das 4 tropas já trocam de ELEMENTO a cada visual_level (o
usuário mandou o sheet inteiro): esporo->gelo->fogo no melee_base,
bomba->fogo->cristal no melee_especial. A IDENTIDADE da tropa (Divisão/
Corrosão) nunca muda entre níveis — o que muda é o EXTRA que o nível
mais alto acrescenta, pro upgrade valer mais que só número (mesmo
princípio do valor de upgrade de torre, 2026-08-24).
```

<a id="bloco-52"></a>
## `bloco-52`

```
Slime Padrão (melee_base): os três níveis batem IGUAL, e o ganho de nível
dele é a DIVISÃO — que já cascateia sozinha por nível (nv1 divide uma vez,
nv2 duas, nv3 três; ver "split_on_death" em troop_registry.gd e
TroopAbilities._split_dying_troop). O que muda entre os níveis na tela é o
elemento do sprite (esporo/gelo/fogo, sheet do usuário) e o estouro da
mordida logo abaixo.

O gelo GRUDAVA (nv2) e o fogo QUEIMAVA (nv3) até 2026-09-05 — saíram na
faxina de identidade do Lumali (usuário: "não sei distinguir direito o que
cada coisa faz... só vejo um monte de gosma e ácido sendo spammado pelas
tropas e torres"). Eram duas das SETE fontes de `grudado` do mesmo herói, e
no melee_base elas ainda roubavam a leitura da própria Divisão: o jogador
via um status pendurado onde devia estar vendo a bolota se partir em duas.
Hoje a regra é uma tropa, um verbo: dividir aqui, corroer na Elite, quicar
no Alcance (slime_ricochet.gd), engolir no Chefe.
```

<a id="spawn-slime-padrao-bite-vfx"></a>
## `_spawn_slime_padrao_bite_vfx`

```
Visual do bote (nasce na VÍTIMA, antes do dano — mesmo instante das
outras cenas de "melee_impact_vfx" acima). Puro TEATRO desde 2026-09-05: o
gelo e o fogo aqui são a cara do sprite daquele nível, não um efeito de
jogo — nenhum status sai deste golpe (ver o bloco logo acima).
```

<a id="bloco-54"></a>
## `bloco-54`

```
nv1 (esporo) removido 2026-08-30 — pedido do usuário: "ta mto
carnaval, mta coisa acontecendo na tela". Fica só o splat que o
próprio sprite já mostra na animação; a Divisão continua sendo o
ganho real deste nível.
```

<a id="slime-elite-burst-radius"></a>
## `SLIME_ELITE_BURST_RADIUS`

```
Slime Elite (melee_especial): a DONA DO ÁCIDO do Lumali — desde 2026-09-05
ela é a única tropa do herói que corrói (o Cuspe Corrosivo do Chefe saiu, e
as torres continuam com o Cuspidor). O dano + a corrosão cheia no alvo à
frente saem sempre (ver _apply_melee_acid, chamado por quem chama esta
função); o que esta função acrescenta é o ganho de NÍVEL dela: do nv2 pra
cima o golpe estoura e corrói MAIS FRACO quem estiver colado no atacante.

Nível 1 não estoura mais (2026-09-05): a Elite começa single-target e vira
área ao evoluir, em vez de os três níveis fazerem a mesma coisa com cor
diferente. Além de virar um degrau de upgrade de verdade, tira da tela um
estouro POR GOLPE da tropa mais comum do slot — parte do "muita coisa
acontecendo" que o usuário relatou (a mesma queixa que já tinha aposentado
o esporo do Padrão em 2026-08-30).

Nada MORRE aqui: a Elite explode e volta pro ciclo de ataque normal
(respiro -> idle) como qualquer outra tropa — o gesto dela É uma explosão.
```

<a id="acid-status"></a>
## `ACID_STATUS`

```
--- Gosma (exército Slime, 2026-08-26) -------------------------------
Dois status novos, do mesmo naipe genérico de "queimando"/"amaldicoado":
quem aplica não precisa ser slime, é só chamar _apply_acid/_apply_goo.

"corroido" (Slime Elite, Cuspidor Ácido e Poça Pegajosa): por 3s, o alvo
recebe 20% a mais de dano depois das defesas normais. Reaplicar renova o
tempo; não há stacks, dano próprio, quebra de escudo ou remoção de armadura.
```

<a id="acid-max-stacks"></a>
## `ACID_MAX_STACKS`

```
Removido em 2026-10-01: corrosão não usa stacks.
```

<a id="goo-status"></a>
## `GOO_STATUS`

```
"grudado" (poça, tropa de alcance e as torres de poça/catapulta): a gosma
atrasa E corrói um pouco enquanto gruda. Multiplica a velocidade de
marcha (ver troop_movement._move_troops) e estica o ciclo de ataque (ver
_troop_attack_cycle) enquanto durar, e agora também tique um dano baixo
(ver GOO_DOT_DAMAGE/_tick_goo_troops, pedido do usuário 2026-08-28: "só
grudado não é suficiente, precisa causar dano") — mesmo intervalo do fogo
(GOO_TICK_INTERVAL = BURN_TICK_INTERVAL) pra ficar previsível junto na
tela, mas SEM stack: gosma não empilha, só renova o prazo (_apply_status).
```

<a id="nausea-status"></a>
## `NAUSEA_STATUS`

```
"enjoo" — o novo efeito do Caixão elite do vampiro (2026-08-30). O caixão
abre e solta o odor; quem está na névoa fica enjoado e marcha mais devagar
enquanto o fedor gruda (VAMPIRE_MIST_NAUSEA_DURATION renova a cada pulso e
dura um pouco além da nuvem). NÃO empurra mais ninguém de volta — o recuo
de 1 grid era esforço de lane inteiro anulado sem contrapartida (queixa do
usuário). Sem tique de dano, sem stack: só atrasa (ver
troop_movement._move_troops) e renova o prazo (_apply_status).
```

<a id="fury-status"></a>
## `FURY_STATUS`

```
--- FÚRIA: a marca do exército Orc (2026-08-30) -----------------------
Pedido do usuário: "o nosso orc está muito, muito fraco... o vampiro
engole eles, os infernais e os slimes também". Ver o comentário longo em
troop_registry.gd (campo "fury") pro diagnóstico inteiro; aqui fica só a
mecânica.

Regra: TODO golpe que uma tropa orc RECEBE acende um stack (ver
_gain_fury, chamado de _damage_group). A fúria esfria sozinha depois de
FURY_DURATION segundos sem levar nada — o prazo é RENOVADO a cada golpe
novo (mesma regra de _apply_status), então um orc que está apanhando sem
parar fica furioso e continua furioso enquanto a briga durar.

Por que "apanhar" e não "bater": é o que resolve o problema de verdade.
O orc perde a PRIMEIRA troca de golpes contra todo mundo (ver os stats
comparados em troop_registry.gd) — se a marca dele dependesse de ganhar,
ela nunca ligaria. Apanhando, ele entra em cada briga perdendo e sai
ganhando, que é exatamente a fantasia.

Vale pras 4 tropas do Orc (campo "fury" em game.TROOP_TYPES) e por
ninguém mais — qualquer tropa futura ganha isto só de ter a chave.
```

<a id="fury-max-stacks"></a>
## `FURY_MAX_STACKS`

```
Teto de stacks. 6 é escolhido junto com FURY_ATTACK_PER_STACK abaixo: no
topo o orc bate +90%, quase o dobro — o suficiente pra virar uma troca
que ele estava perdendo, longe do que viraria "imbatível" (o Diabrete já
dobra dano contra quem queima, e o teto de buff de torre é +200%).
```

<a id="fury-duration"></a>
## `FURY_DURATION`

```
Segundos sem apanhar até a fúria esfriar de vez. 4s cobre com folga o
ciclo de golpe mais lento do jogo (o "especial", ~2s de respiro): tropa
em combate ativo nunca perde a fúria no meio da briga, mas quem venceu e
saiu marchando chega no próximo inimigo já calmo, sem carregar a raiva da
luta anterior o mapa inteiro.
```

<a id="fury-attack-per-stack"></a>
## `FURY_ATTACK_PER_STACK`

```
PESOS INVERTIDOS em 2026-08-30, no mesmo dia (pedido do usuário depois de
ver rodando: "vamos fazer eles aumentarem a VELOCIDADE que atacam? isso
fica mais visível para os players em vez de aumentar o dano"). Ele está
certo, e o motivo vale registrar: dano é um número que some dentro da
barra de vida do inimigo — o jogador só percebe pelo resultado, dois
segundos depois. Velocidade de ataque ele vê ACONTECENDO, no sprite, no
frame em que acontece. Numa marca de exército, que precisa ser lida de
relance, a segunda ganha da primeira mesmo valendo o mesmo DPS.

Então a fúria virou RITMO com tempero de dano, e não o contrário:
+5% de dano por stack (+30% no topo) — sobrou só como peso, não é mais o
motor. Continua sendo multiplicador SEPARADO do bônus de torre em
_troop_attack_multiplier: se entrasse na mesma soma, seria comido pelo
teto MAX_ATTACK_BONUS justamente no jogador que montou torre — a marca do
exército sumiria de quem mais investiu nele. Assim os dois se
MULTIPLICAM, e a torre amplifica a fúria.
```

<a id="fury-recovery-per-stack"></a>
## `FURY_RECOVERY_PER_STACK`

```
O MOTOR agora. São três engrenagens diferentes, e as três precisam andar
juntas senão a coisa fica errada na tela:

1) RESPIRO entre golpes (-13% por stack, piso em 25% do original). É a
   maior parte do ganho de ritmo — no topo o orc quase não para entre
   uma pancada e a seguinte;
2) VELOCIDADE DA ANIMAÇÃO (+25% por stack, 2,5x no topo, ver
   _troop_attack_anim_speed). Sem isto o orc furioso ficaria com a MESMA
   animação lenta de sempre, só repetida com menos pausa — leria como
   "travando", não como "rápido". É esta engrenagem que o jogador
   realmente vê — e desde 2026-09-01 só ela: o speed_scale do sprite
   (ver TroopVisuals._update_troop_visual_node) passou a valer SÓ durante
   o clipe de ataque, então o idle/walk logo depois volta sozinho pro
   ritmo normal (pedido do usuário: "ele ter ainda aquele idle após o
   ataque normal"). Subiu de +10%/stack (1,6x) pra +25%/stack porque
   aquele valor, rodando em CIMA do idle também, ainda lia como "meio
   rápido"; isolado só no golpe, precisa ser mais forte pra realmente
   parecer "furioso" no instante em que acontece;
3) o ciclo e o frame de impacto acompanham as duas (ver
   _troop_attack_cycle e _troop_attack_impact_delay) — senão o dano sairia
   num frame que a animação já passou faz tempo.

Conta no topo (Orc Recruta, animação de 8 frames a 12fps = 0,67s, respiro
de 1,0s): parado, o ciclo é 1,67s. Com 6 stacks o golpe em si roda a 2,5x
(0,27s) + respiro no piso (0,25s) = 0,52s de ciclo — mais de 3 golpes no
tempo de um, e cada um deles visivelmente relâmpago.
```

<a id="acid-duration-per-level"></a>
## `ACID_DURATION_PER_LEVEL`

```
Removido em 2026-10-01. Corrosão tem duração fixa de 3s em todos os níveis
e fontes.
```

<a id="bloco-66"></a>
## `bloco-66`

```
PELOTÃO DESLIGADO (2026-08-29, decisão do usuário). Cada tropa vive e
morre sozinha: nada mais se funde, então "members" fica com 1 corpo pra
sempre e _group_count devolve 1 ou 0.

O motivo não foi estético, foi de conta: _troop_damage_roll fazia
`_group_count * _troop_attack`, ou seja o número de corpos multiplicava
TAMBÉM os buffs. Um pelotão de 10 batia 10 de uma vez; com a Célula de
Força (+6) batia 70. Enquanto o tamanho do grupo fosse multiplicador de
dano, nenhum buff podia ser balanceado — o valor escrito na tabela nunca
era o valor entregue no jogo.

Está aqui, e não apagado, de propósito: apagar `return false` devolve o
comportamento antigo inteiro pra comparar. O resto do maquinário de grupo
(_merge_troop_groups, _split_single_member, as formações de
troop_visuals.gd) continua no lugar mas nunca mais roda — só limpar
depois que a decisão estiver firmada.
```

<a id="bloco-67"></a>
## `bloco-67`

```
Bug 2026-08-22: uma unidade separada do pelotão pra fugir com medo (ver
ts._split_single_member/game.tower_system._vampire_mist_fire/_vampire_ranged_fire)
nasce na MESMA posição/lane/tipo/time do pelotão original — sem esta
trava, ela se fundia de volta no próprio ts._form_combat_groups deste
mesmo frame antes de sequer começar a fugir, e o pelotão inteiro
herdava o "medo" de volta (o bug que devia ter sido corrigido).
```

<a id="bloco-68"></a>
## `bloco-68`

```
Mesma trava acima, mas pro alvo isolado do Míssil Arcano (ver
ts._fire_lich_missile_shot/ts._split_single_member) — o empurrão é só de 1
grid, dentro de TROOP_JOIN_RANGE, então sem isto ele se fundia de
volta no pelotão original no frame seguinte e o empurrão/congelamento
acabava valendo pro grupo inteiro de novo. Pedido do usuário
2026-08-22.
```

<a id="bloco-69"></a>
## `bloco-69`

```
Níveis diferentes não se juntam (2026-08-24, ver TROOP_LEVEL_STATS em
troop_registry.gd): cada membro de um grupo tem a MESMA vida máxima
(ver _group_max_hp), então misturar um reforço nível 3 num pelotão
nível 1 apagaria a diferença que o jogador acabou de pagar pra ter —
e o pelotão de elite sumiria dentro do comum na tela. Uma torre
evoluída manda os três níveis na mesma batida de propósito: são três
pelotões marchando lado a lado, não um só.
```

<a id="bloco-70"></a>
## `bloco-70`

```
Filhote de Divisão (ver "slime_generation" em
TroopAbilities._split_dying_troop) só se junta com outro filhote. Sem
isto ele se fundia de volta no pelotão que acabou de perder o membro —
a Divisão virava um "nada aconteceu" na tela, e a vida pela metade dele
sumia dentro da barra do grupo cheio. Filhote com filhote pode: é a
poça se juntando de novo, que é justamente a leitura que se quer.
```

<a id="troop-buff-field"></a>
## `_troop_buff_field`

```
Valor numérico de um buff permanente (chave livre, ex.: "value",
"execute_bonus") — devolve `default` se a tropa não tiver aquele ícone.
Usado tanto pra ler dano/redução (_troop_attack, _damage_group) quanto
execução (_troop_damage_roll).
```

<a id="spawn-x-slash-effect"></a>
## `_spawn_x_slash_effect`

```
--- VFX de golpe/status: SÓ REPASSE. O corpo destas funções mudou-se pra
troop_combat_vfx.gd (TroopCombatVfx) no split de 2026-08-31 — elas só
instanciam a cena do efeito e dão add_child, não decidem nada de combate.
Os comentários de contexto de cada uma moraram junto no módulo novo.
```

<a id="ricochet-shot-frame"></a>
## `_troop_attack_impact_delay` com RICOCHETE

```
O Caçador Orc normalmente usa `run_attack` de 8 quadros e solta a lança no
6º. A variante RICOCHETE usa o ataque parado de 5 quadros e solta no 4º,
para o projétil sair enquanto a pose de arremesso está visível.
```
