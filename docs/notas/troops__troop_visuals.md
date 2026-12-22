# Notas de `scripts/troops/troop_visuals.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_visuals.gd — bloco de RENDERIZAÇÃO tirado de troop_system.gd no
split de 2026-08-22 (o arquivo tinha passado de 1900 linhas). Aqui mora só
o que decide COMO uma tropa aparece na tela: posição mundial, sincronização
dos nós visuais reais, escolha de animação/frame, flip, tint. Nada aqui
decide dano ou movimento de jogo — isso é troop_combat.gd/troop_movement.gd,
este arquivo só LÊ o estado deles pra desenhar.

`ts` é a referência de volta pro TroopSystem (a fachada que junta os 4
módulos, ver troop_system.gd) — usado sempre que este arquivo precisa
chamar algo que mora em combate/movimento/habilidades (ex.:
_troop_is_blocked, _has_status, _instantiate_troop_body). Chamadas a
funções deste PRÓPRIO arquivo continuam diretas, sem `ts.`.
Nomes reais das 3 animações de voo do Diabrete nível 3 (ver
"imp_flying" em troop_combat.gd), fora do padrão do resto do jogo —
"down_voando"/"up_voando" (direção ANTES) e "voando_side" (direção
DEPOIS), sem sufixo de nível. Mapa direto em vez de montar o nome
(ver _update_troop_visual_node).
```

<a id="member-bob-amplitude"></a>
## `MEMBER_BOB_AMPLITUDE`

```
Balanço vertical independente de cada corpo DENTRO do mesmo pelotão
(2026-08-27, pedido do usuário: "quando um decide atacar TODOS atacam
junto, quando um decide andar pra baixo TODOS andam pra baixo... quero
individualidade"). A posição de marcha continua sendo UMA só pro grupo
inteiro (x/lane/wide_offset — é assim que o pelotão luta como unidade,
isso não muda), mas cada corpo balança fora de fase dos irmãos, então o
grupo deixa de ler como um bloco rígido colado. Puramente visual, soma
em cima do offset de formação — não mexe em alcance/colisão/dano.
Desliga durante o ataque pra não brigar com o stagger de frame que
_troop_member_frame já faz (o corpo entra em pose de golpe parado).
```

<a id="pending-joins"></a>
## `pending_joins`

```
Bug 2026-08-21: um reforço que acabou de se fundir (ver
ts._merge_troop_groups) já soma no member_count na hora, mas o corpo
dele continua andando de verdade até encostar no grupo
(game.joining_troop_visuals, ver ts._start_troop_join_walk) — sem este
desconto, o grupo já crescia o pool pro tamanho novo ANTES do nó
antigo sumir, e a tela mostrava um corpo a mais do que membros de
verdade (ex.: 2 membros, 3 corpos na tela) até o nó velho terminar
de andar e ser liberado.
```

<a id="bloco-4"></a>
## `bloco-4`

```
UMA leitura por tropa e por frame (ver _refresh_marching): ela consome a
posicao do frame anterior, entao chamar de novo pra cada corpo do grupo
faria o 2o corpo em diante ver "nao andou" e ficar em idle no meio da
marcha. Guarda o resultado e cada corpo so le.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Mesma ideia do "marching" acima: UMA leitura por tropa e por frame, não
uma por corpo do grupo — sem isso o contador de histerese logo abaixo
incrementaria N vezes por frame (uma por membro visível) e a confirmação
de 2 quadros virava 2/N quadros de verdade.
```

<a id="hit-hop-duration"></a>
## `HIT_HOP_DURATION`

```
Duração e altura do "pulinho" de quem é pego pelo slam em área do Gnoll
de Pedra (ver "hit_hop_started" em ts._resolve_splash_impact, pedido do
usuário 2026-08-22: "como se fossem jogados pra cima"). Curva parabólica
simples (0 nas pontas, pico no meio) — sobe rápido, desce rápido, sem
precisar de Tween (o node.position abaixo é reescrito TODO frame por
esta função, então um Tween direto no nó seria pisado no frame seguinte).
2026-08-30: subiu de 0.28s/8px pra 0.34s/14px junto com a reescrita da Onda
Gama (terremoto de verdade nas lanes largas) — o pulinho tímido não lia como
"a placa jogou o inimigo pra cima". "hit_hop_shove" (Vector2, setado só pelo
slam em área — ver _resolve_splash_impact) leva o corpo um tico no sentido
da onda enquanto ele está no ar; o arremesso de pedregulho não seta essa
chave e continua só com o pulo vertical.
```

<a id="hunter-charge-tuning"></a>
## `HUNTER_CHARGE_TUNING`

```
Investida do Caçador Orc antes do arremesso (2026-09-03, evolução do
antigo "coice"; refeita 2026-09-04 depois da queixa "esse movimento antes
de atacar não está muito bom"). Puro TEATRO: desloca o nó visual, sem
tocar em troop.x/grid. Direção pelo AVANÇO DO TIME (mesma convenção de
back_dir em TroopRangedFire._apply_shot_recoil: azul avança +x, vermelho
-x) — não depende de recalcular a posição do inimigo no meio do gesto.

3 recortes (ver _hunter_charge_phase), pedido do usuário 2026-09-04:
 - "advance": SEM recuo pra trás (a versão anterior tinha um, o usuário
   pediu pra tirar) — só avança, acelerando, com o pico EXATAMENTE no
   frame de impacto (6º de run_attack_*_lvl*, ver TROOP_ATTACK_IMPACT_
   FRAMES/"orc_hunter" em impact_frames.gd).
 - "hold": uma travadinha curta no pico, no instante do arremesso — sinal
   de que a lança realmente saiu, antes de puxar de volta.
 - "recover": volta pro lugar de origem (mais recuado). SÓ nesta janela,
   ts._hunter_is_recovering troca a animação pra "walk" (ver
   _update_troop_visual_node) — a versão anterior deixava run_attack
   tocando a passada de AVANÇO enquanto o offset arrastava o corpo de
   volta, e isso lia como moonwalk (pernas indo pra frente, corpo
   deslizando pra trás). Com "walk" as pernas cicladas junto do
   deslocamento fazem ele parecer estar andando pra trás de verdade.

Ancorado em "attack_started" (setado pra QUALQUER ataque, ts._troops_fight)
e na duração até o frame de impacto (ts._troop_attack_impact_delay) — os
dois já existem e já são os mesmos valores que atrasam o disparo de
verdade, então a investida sempre fica sincronizada com a hora real que a
lança sai, mesmo se a fúria ou outro buff acelerar a animação.
Tuning em OrcHunterChargeTuning — ver res://tuning/orc_hunter_charge_tuning.tres.
```

<a id="hunter-charge-phase"></a>
## `_hunter_charge_phase`

```
Único ponto que sabe os 3 recortes de tempo da investida (ver comentário
acima) — tanto o deslocamento visual (_hunter_charge_offset) quanto a
escolha de animação (ts._hunter_is_recovering) leem daqui, pra nunca
dessincronizar. "" = fora da janela inteira (tropa parada/marchando/outro
tipo) ou tropa que não é Caçador Orc.
```

<a id="imp-flight-height"></a>
## `IMP_FLIGHT_HEIGHT`

```
Subida do Diabrete nível 3 durante o ataque voador (ver "imp_flying"/
"imp_landed_at" em TroopCombat, pedido do usuário 2026-08-25: "faz ele
subir de verdade" + mudança de plano — voa 1 ciclo, faz o ataque NORMAL
ainda no ar, só então desce). A fração 0..1 abaixo (0 = chão, 1 = altura
cheia) also dá o tamanho — ver IMP_FLIGHT_SCALE_MULT em
_update_troop_visual_node ("aumenta um pouco pra dar a sensação que ele
está voando", senão "parece que ele só subiu pro grid de cima").
```

<a id="imp-flight-fraction"></a>
## `_imp_flight_fraction`

```
0 = no chão, 1 = altura/tamanho cheios. Três trechos, NENHUM deles fixo
em duração total (ao contrário do design antigo de 2 ciclos): sobe rápido
ao entrar em "imp_flying" (e FICA lá o resto do ciclo de voo, sem tempo
fixo — o ciclo em si já é curto); segura no topo durante a duração real
da animação de ataque (attack_*_lvl3, começada em "imp_landed_at" — ver
_resolve_pending_imp_flights); só então desce.
```

<a id="especial-troop-scale"></a>
## `ESPECIAL_TROOP_SCALE`

```
Escala da tropa ESPECIAL de cada herói (ver "especial_scale" em
_update_troop_visual_node abaixo) — era 1.0 (tamanho normal, o dobro das
comuns), baixado pra 0.75 no mesmo dia: o usuário achou 1.0 grande
demais.
0.75 -> 0.875 (2026-08-26): sobe junto com game.TROOP_VISUAL_SCALE pra a
especial continuar visivelmente maior que a tropa comum. 0.875 e 7/8:
64 * 0.875 = 56px EXATOS (0.88 daria 56.3, quebrado).
```

<a id="giant-body-scale"></a>
## `GIANT_BODY_SCALE`

```
O Gnoll de Pedra é um GIGANTE — desenhado maior que a tropa "especial" já é
(ESPECIAL_TROOP_SCALE), pra ler como colosso de pedra ao lado do Lich e cia.
(pedido do usuário 2026-08-30). Fator ÚNICO por tipo, multiplicado EM CIMA
das escalas de sempre (nunca escrita absoluta — ver o BUG de 2026-08-25
logo abaixo). É só desenho: mira/alcance/dano são grid, e os corpos de tropa
não têm física, então crescer o nó não mexe em colisão. Um número só pra
afinar. GIANT_BODY_LIFT sobe o desenho um tico pra o pé não afundar quando
ele cresce a partir do centro (termo aditivo no offset local, não absoluto).
```

<a id="bloco-13"></a>
## `bloco-13`

```
z_index 0 RELATIVO: o corpo é filho de game.troop_body_layer (z_index 2
relativo ao mapa em z=-3), então seu z efetivo é -1. A mesma camada recebe
as torres para o Y-sort ordenar os dois pelo pé. Um invólucro fica no pé da
tropa enquanto o nó da cena recebe os offsets visuais de pulos e voos, sem
alterar a profundidade.
```

<a id="especial-scale"></a>
## `especial_scale`

```
Tamanho do nó — dois fatores independentes multiplicados em cima da
escala BASE (game.TROOP_VISUAL_SCALE, 0.625, a mesma que
_instantiate_troop_body já usa na criação):

1) Tropa ESPECIAL (a única-por-lane de cada herói: Gnoll de Pedra,
   Lich, Cogumelo, Beholder Infernal — ver "especial" em
   MatchConfig.HERO_ROSTERS) fica em tamanho NORMAL (1.0/0.5 = o
   dobro das outras — era 1.0, baixado pra 0.75 no mesmo dia porque
   1.0 ficou grande demais), pedido do usuário 2026-08-25 — ela já é
   rara e forte, o tamanho maior é o que deixa isso óbvio olhando o
   campo. Reaproveita _troop_slot_of_type, o MESMO lookup que
   TROOP_ATTACK_RECOVERY já usa pra dar ritmo por slot — não um campo
   novo em troop_registry.gd.
2) Diabrete nível 3 aumenta um pouco enquanto voa (ver
   _imp_flight_fraction acima: sem isto "parece que ele só subiu pro
   grid de cima" — o tamanho maior é o que lê como "mais perto da
   câmera/no ar"). Fração 0 pra qualquer outra tropa, incluindo a
   especial — os dois fatores multiplicam sem conflito.

BUG 2026-08-25 (achado pelo usuário: "aumentou o tamanho de TODAS as
tropas"): escrever Vector2.ONE aqui direto pisava na escala 0.5 de
_instantiate_troop_body todo frame, forçando escala 1.0 (2x o tamanho
normal) em QUALQUER tropa. Multiplicar pela escala base, não
substituí-la, é o que faz os dois bônus valerem só EM CIMA do
tamanho de sempre.
```

<a id="bulge-scale"></a>
## `bulge_scale`

```
5) Chefe Slime de bochecha cheia (ver SlimeBossSuction._swallow,
   "devour_bulge_until"): incha ~18% do instante em que engole até cuspir
   o último corpo. Multiplica igual os outros fatores, nunca escreve
   escala absoluta.
```

<a id="bloco-16"></a>
## `bloco-16`

```
Esqueleto do Caixão elite do vampiro correndo até o alvo (ver
game.tower_system._vampire_launch_skeleton/troop_movement.
_spawn_charging_troop) — toca "run_<facing>" em vez do "walk_
<facing>" padrão, pedido do usuário 2026-08-27 ("ele tem a
animação de RUN, usa ela"). Sem essa animação na cena do tipo
(só o esqueleto tem hoje), cai no "walk" normal mais abaixo. A direção
acompanha o vetor de perseguição atualizado naquele quadro, inclusive
quando o alvo muda de posição.
```

<a id="entering-cave"></a>
## `entering_cave`

```
Pedido do usuário 2026-09-18: a tropa puxada pela Entrada da Caverna do
Orc (ver _orc_cave_pull_one em orc_tower.gd) não tinha ramo próprio em
_decide_animation — caía em "hurt" (se tinha apanhado antes de ser
agarrada) ou em "idle" via "elif not marching", porque o movimento dela
vem de outro_curve/sample_baked, não da marcha normal. Resultado: sprite
parado em pose de dor/parado enquanto desliza pela trilha ENCOLHENDO
(TroopPullVisual.scale_factor) — o usuário descreveu como "sem animação,
parece que elas tao voando". Fix: mesmo padrão do ramo "charging"
(ver charge_dx acima) — força "walk" e vira pela direção real da rota
(outro_from_*/outro_target_*).
```

<a id="charge-dx"></a>
## `charge_dx`

```
Direção pela ROTA de verdade (outro_from_*/outro_target_*, ver
troop_movement._spawn_charging_troop), não pelo avanço padrão do
time — a carga pode ser mais vertical que horizontal se o alvo
estiver em outra lane. Pedido do usuário 2026-08-27: "se ele
estiver indo mais pra baixo, usa run down... pra cima, run up".
Só "down"/"up"/"side" existem na cena (sem "left"/"right" —
"side" já vira espelhado sozinho pelo flip_h de time padrão,
correto aqui porque o alvo é sempre um inimigo, ou seja, sempre no
rumo de avanço normal do time dono do esqueleto).
```

<a id="bloco-18"></a>
## `bloco-18`

```
Zumbi da lápide subindo/descendo até a lane (ver ts._move_troops):
usa walk_up quando vai pro norte (lane menor), walk_down quando vai
pro sul. Sem deslocamento vertical (spawn já na lane) fica walk_down,
de frente pro tabuleiro. Pedido do usuário 2026-08-27.
```

<a id="bloco-19"></a>
## `bloco-19`

```
Diabrete nível 3 voando pro ataque (ver "imp_flying" em
troop_combat.gd) — toca "voando" em vez de idle/attack pelos 2
ciclos inteiros do golpe, disparo incluso. Pedido do usuário
2026-08-25.
```

<a id="bloco-20"></a>
## `bloco-20`

```
Caçador Orc voltando da investida pro lugar de origem (2026-09-04,
ver _hunter_charge_phase/_hunter_is_recovering acima) — troca pra
"walk" só nesse trecho, senão run_attack continuava tocando a
passada de AVANÇO enquanto o offset arrastava o corpo pra trás
(lia como moonwalk). Mesma direção que ele já estava encarando.
```

<a id="bloco-21"></a>
## `bloco-21`

```
Slime Chefe sugando (ver slime_boss_suction.gd): usa o clipe de
ATAQUE, mas ele não vai TOCAR — logo abaixo, _slime_suction_frame
congela o sprite alternando entre dois quadros, que é o pedido do
usuário ("quando ele for atacar, bater no quinto frame, volte para o
4, faça isso várias vezes, é quando ele fica de boca bem aberta").
```

<a id="bloco-22"></a>
## `bloco-22`

```
Caçador Orc (2026-09-03): usa run_attack_*_lvl* em vez de
attack_*_lvl* — arte com a investida antes do arremesso (ver
_hunter_charge_offset acima, que desloca o nó em cima disto e já
está sincronizado com o mesmo frame de impacto). Mesmo padrão de
nome "<ação>_<direção>[_lvl<N>]" de sempre, só troca a ação.
```

<a id="bloco-23"></a>
## `bloco-23`

```
Manobra de flanco do melee elite (ver TroopMovement._advance_flank_maneuver):
corrida LATERAL, sempre.

Chegou a usar "up"/"down" pelo rumo vertical (2026-08-29) e ficou feio
quando o passo virou diagonal — o corpo cruzando a tela na diagonal com a
arte de costas/de frente não lê como corrida, lê como erro. O "side" já
está espelhado pro lado certo do avanço (ver _should_flip_side_sprite) e
é o único clipe com passada boa pra esse movimento.

Fica DEPOIS do ataque de propósito: golpear durante a volta continua
mostrando a animação de ataque, que manda mais que a de andar.
```

<a id="bloco-24"></a>
## `bloco-24`

```
Parada encarando o inimigo: o idle olha pra ELE, não pro rumo da marcha
(2026-08-29, mesma queixa do "side sempre" — ver
ts._troop_attack_facing). Sem isto a tropa girava pra cima só no frame do
golpe e voltava pro perfil lateral no respiro entre um golpe e outro.
Lê o valor JÁ com histerese (ver _refresh_blocked_visual, calculado 1x
por tropa em _sync_troop_visuals) — chamar ts._troop_is_blocked direto
aqui era o que piscava idle/attack por 1-2 quadros durante a marcha
(2026-09-02). O fallback pro cru cobre só quem desenha fora do ciclo
normal de _sync_troop_visuals (não deveria haver nenhum hoje).
```

<a id="bloco-25"></a>
## `bloco-25`

```
PAROU, mas nao por briga: o caso classico e o elite esperando o porrada
abrir a frente (ver TroopMovement._flank_opportunity) — ele fica no
proprio grid, sem inimigo no alcance, entao nada acima pega o caso e ele
ficava tocando "walk" parado no lugar. Era exatamente a queixa do
usuario 2026-08-29: "esta feio eles andando no mesmo lugar parado".

A regra e generica de proposito, nao um "if elite": QUALQUER tropa que
nao saiu do lugar neste frame fica em idle — trava de formacao, fila
atras de um aliado, empurrao, o que for. Sem alvo pra encarar, mantem o
"side" do rumo da marcha, entao ela continua olhando pra onde ia.
```

<a id="decap-part"></a>
## `decap_part`

```
Decapitação do Vampiro (ver TroopAbilities._decapitate_vampire): a cabeça-
drone e o corpo sem cabeça usam a MESMA cena Vampire.tscn, forçados nas
animações head_*_lvl3 / body_*_lvl3 que o usuário desenhou — um loop só
por direção, sem variação de walk/attack/idle.
```

<a id="bloco-27"></a>
## `bloco-27`

```
Voo do Diabrete (ver IMP_VOANDO_ANIMATION_BY_FACING abaixo, pedido
do usuário 2026-08-25): a arte não segue o padrão
"<ação>_<direção>[_lvl<N>]" de baixo — nomes trocados/sem nível
("down_voando", não "voando_down"; sem sufixo de nível porque só o
nível 3 voa, uma arte serve). Mapa direto em vez do padrão de sempre.
```

<a id="base-animation"></a>
## `base_animation`

```
As 8 cenas de game.TROOP_TYPE_BODY_SCENES têm nível dentro
("<ação>_<direção>_lvl<1-3>"); as mais antigas (Esqueleto/Espadachim/
Beholder solo) não têm sufixo de nível — tenta com nível primeiro, cai
pro nome sem nível, e só then pro "default" das cenas mais simples.
```

<a id="bloco-29"></a>
## `bloco-29`

```
Congelado de verdade (status "preso", ver ts._apply_lich_knockback) — a
animação trava no frame atual em vez de continuar rodando (idle/walk
normal), e volta sozinha quando o "preso" expira (a lógica de
play/pause acima já cuida de retomar, este bloco só reimpõe a pausa
TODO frame enquanto durar). Pedido do usuário 2026-08-22.
```

<a id="bloco-30"></a>
## `bloco-30`

```
Fúria do Orc acelera o PRÓPRIO sprite (ver FURY_ANIM_SPEED_PER_STACK em
troop_combat.gd) — é a engrenagem que o jogador enxerga. SÓ no clipe de
ATAQUE (2026-09-01, pedido do usuário: "quero a animação do golpe bem
mais rápida, mas o idle depois do ataque continua normal") — antes isto
rodava todo frame pra QUALQUER animação (idle/walk incluídos), e por
isso a fúria "não parecia" acelerar nada: o idle logo depois do golpe já
absorvia a mesma velocidade e a troca de ritmo se perdia no meio do
resto do movimento. Setado todo frame, e vale 1.0 fora do golpe (ou pra
quem não está furioso), então o valor volta sozinho sem mais ninguém no
jogo precisar mexer em speed_scale.
```

<a id="draw-color"></a>
## `draw_color`

```
Balanceamento visual 2026-08-21: sem tingir mais de azul/vermelho por
time — o tabuleiro já é dividido ao meio, a cor de time em cima do
sprite não fazia falta. "tint" (placeholder de tipo emprestando arte de
outro, ver game.TROOP_TYPES) continua, isso não é sobre P1/P2.
```

<a id="flash-until"></a>
## `flash_until`

```
Flash complementar ao clipe hurt real: o sprite de dano é montado por
TroopHurtArt já está registrado nas cenas a partir dos sheets Hurt dos três
níveis e três direções (exceto a Cria de Slime, que não tem sheet próprio), e
este flash vermelho claro decai de volta pra cor normal em
TroopCombat.DAMAGE_FLASH_DURATION. A piscada aparece em qualquer dano real;
a animação completa fica reservada para um membro que perde pelo menos
TroopCombat.TROOP_HEAVY_HIT_RATIO da vida máxima (ver "damage_flash_until"
em ts._damage_group).
```

<a id="bloco-33"></a>
## `bloco-33`

```
MATERIALIZANDO: a tropa que ainda não cruzou a própria borda entra
ganhando corpo (ver troop_entry_fade.gd). Multiplica no alfa em vez de
escrever: draw_color já carrega o flash de dano e a corrupção de runa
logo acima, e sobrescrever apagaria os dois.
```

<a id="bloco-34"></a>
## `bloco-34`

```
Efeitos que FICAM pendurados no corpo enquanto um status durar. Ao
contrário de todos os outros efeitos do jogo (que nascem no `game` e se
autodestroem por tempo), estes viram filhos do próprio corpo: assim
andam junto com quem está marcado, e somem sozinhos quando o corpo é
liberado (morte, fusão de grupo) sem nenhum rastreamento à parte.

z_index é RELATIVO ao corpo (que já é z=1, ver Demon.tscn etc.):
- fogo em -1 (z=0 absoluto, abaixo de qualquer tropa) — com +1 a chama
  era desenhada por cima das tropas VIZINHAS, não só de quem queima
  (pedido do usuário 2026-08-24, mesmo motivo do z_index do impacto do
  Altar do Demônio, ver ImpactoChaoAltarDemonio.tscn);
- marca da maldição em +1, porque ela fica ACIMA DA CABEÇA: lá em cima
  não tem sprite de tropa pra ela atropelar, e escondida atrás do corpo
  ela não serviria pra nada.
```

<a id="bloco-35"></a>
## `bloco-35`

```
Os dois do Slime (2026-08-30). GRUDADO em -1 pelo mesmo motivo do fogo
e da fúria: é uma poça no chão embaixo dos pés, e por cima ela cobriria
as tropas vizinhas. CORROÍDO em +1, junto do escudo: o efeito fica na
superfície do alvo, escondido atrás do corpo ele não serviria pra nada
— os emissores dele são apertados na cena justamente pra caber em cima
de um corpo só.
```

<a id="sync-pull-trail"></a>
## `_sync_pull_trail`

```
Poeira grudada em quem a Caverna do Orc está arrastando pra dentro —
pedido do usuário 2026-08-28 ("precisamos de algo pra mostrar visualmente
que a caverna puxou o inimigo", a provocação em texto sozinha passava
despercebida). Mesmo molde de _sync_status_effect logo abaixo, só que a
condição de "ligado" é o campo de movimento troop.outro (ver
_orc_cave_pull_one em orc_tower.gd/troop_movement.gd "entering_cave"),
não um status de combate — por isso não reaproveita aquela função, que é
escrita em cima de ts._has_status.
```

<a id="slime-suction-node"></a>
## `SLIME_SUCTION_NODE`

```
Corrente de ar entrando na boca do Slime Chefe enquanto a sucção dura (ver
slime_boss_suction.gd e SlimeSuctionBreath.tscn — um sopro de dragão com o
sentido invertido). Mesmo molde do _sync_pull_trail acima: o gatilho é um
campo do dicionário da tropa, não um status de combate.

Duas diferenças em relação aos outros efeitos pendurados:
 - a cena não tem script (é puro CPUParticles2D, editável no Inspector),
   então o desligamento é feito aqui — para de emitir e libera depois que a
   última partícula viveu, em vez do extinguish() que os efeitos com script
   expõem;
 - ela tem LADO. O sopro invertido chupa o ar de UMA direção só, então o nó é
   espelhado no X junto com o sprite (mesmo _should_flip_side_sprite que a
   tropa usa), todo frame — o Chefe pode trocar de lado no meio da sucção, e
   sem isto ele passaria a sugar o ar às próprias costas.

Funciona no CLIENTE sem nenhuma linha de rede: "slime_suck_until" é um campo
comum do dicionário da tropa e viaja no retrato como qualquer outro (ver o
checklist de online no CLAUDE.md) — o cliente vê a boca e a corrente porque
está desenhando o mesmo estado, não porque alguém mandou um evento.
```

<a id="direction"></a>
## `direction`

```
Lado + posição da boca, reescritos TODO frame: `scale.x` negativo
espelha a corrente inteira, e o X do offset troca de sinal junto — senão
o efeito saltaria pro lado errado do corpo. Ver mouth_offset no tuning.

2026-09-05: estava saindo PELAS COSTAS do Chefe (relato do usuário). O
gatilho era `_should_flip_side_sprite`, que espelha o SPRITE mas não diz
pra onde a boca aponta — pro Chefe a boca (e o sopro) fica no rumo de
AVANÇO do time dele, igual ao _forward_landing do cuspe: azul empurra
pra +X, vermelho pra -X.
```

<a id="slime-suction-frame"></a>
## `_slime_suction_frame`

```
A BOCA ABERTA (pedido do usuário 2026-09-05: "quando ele for atacar, bater
no quinto frame, volte para o 4, faça isso várias vezes"). Em vez de deixar
o clipe de ataque rodar, o sprite fica PARADO alternando entre dois quadros
do meio da animação — os dois em que a boca do Chefe está escancarada. Lê
como uma boca abrindo e fechando com força, e não como um golpe em loop.

Os dois índices e o intervalo são de tuning
(res://tuning/slime_boss_suction_tuning.tres), não constantes daqui: quem
desenhar uma animação nova pro Chefe só troca os números no Inspector.
Índice ancorado no relógio de ANIMAÇÃO da partida (não num contador local),
pelo mesmo motivo do resto deste arquivo: o cliente desenha o mesmo estado e
chega no mesmo quadro sem sincronizar nada.
```

<a id="sync-cave-tether"></a>
## `_sync_cave_tether`

```
Irmão do _sync_pull_trail acima, mesmo gatilho (troop.outro ==
"entering_cave"): pendura no corpo a corrente + a rota desenhadas
(orc_cave_tether.gd) ligando a boca da Caverna ao inimigo agarrado. Os
pontos de MUNDO (cave_mouth/cave_from) e o dono (cave_owner) foram gravados
no dicionário da tropa por _orc_cave_pull_one. Pedido do usuário 2026-08-30:
a poeira sozinha não deixava claro QUAL tropa nem POR ONDE.
DESLIGADO 2026-08-30: o avental de tiles (nó "terreno" em
Torre_Orc_Especial.tscn) deixou a caverna encaixada no chão e o usuário
dispensou a corrente aqui ("nem precisamos mais desses tentáculos"). O
efeito orc_cave_tether.gd fica de pé pra ser reaproveitado (Torre Infernal
Especial). A caverna faz o inimigo ANDAR pela trilha (o Path2D da cena, ver
orc_cave_path.gd) até a portinha em vez do puxão reto — ver troop_movement.
```

<a id="sync-lich-ember-aura"></a>
## `_sync_lich_ember_aura`

```
Aura de Brasa do Lich (ver "ember_aura_level" em troop_registry.gd): a
LichFireAura já vem instanciada dentro de Lich.tscn (nó "LichFireAura",
alpha baixo, decorativa). No nível 1 ela fica ESCONDIDA; do nível mínimo
pra cima liga e fica mais forte — o dano (queimando em quem chega perto) é
aplicado em _tick_lich_ember_aura, aqui é só o liga/desliga visual.
```

<a id="blood-bond-color"></a>
## `BLOOD_BOND_COLOR`

```
Fio do Vínculo de Sangue do Vampiro (ver "blood_bond_level" em
troop_registry.gd): enquanto _tick_vampire_blood_bond gravar um
"blood_bond_ally" no dicionário, mantém uma linha fina VERMELHA no mundo
ligando o Vampiro ao aliado que ele está sangrando pra curar. É a versão
"de tropa" da corrente de rune_core_drag_effect.gd — bem mais fina.
```

<a id="sync-burn-stack"></a>
## `_sync_burn_stack`

```
Repassa o STACK atual da queimadura (1-3, ver BURN_MAX_STACKS em
troop_combat.gd) pro efeito visual já pendurado — chamado TODO frame
(barato: set_stack() só troca alguma coisa quando o valor muda de
verdade). Sem isto o fogo ficava sempre no visual do stack 1, mesmo
empilhando até 3. Pedido do usuário 2026-08-27.
```

<a id="fury-echo-script"></a>
## `FURY_ECHO_SCRIPT`

```
--- Eco da fúria -------------------------------------------------------
Ver fury_echo.gd pro porquê de ser um rastro e não uma cor. Aqui fica o
GATILHO: enquanto o orc está furioso E golpeando, ele cospe uma cópia
congelada do próprio frame a cada FURY_ECHO_INTERVAL, que apaga pra trás.
```

<a id="fury-echo-min-stacks"></a>
## `FURY_ECHO_MIN_STACKS`

```
Só a partir daqui o eco liga. Com 1-2 stacks o orc mal acelerou (1,1x-1,2x)
e o rastro seria uma mentira visual — ele promete velocidade que não
existe ainda. A partir de 3 a aceleração já é de 1,3x pra cima e o eco
está descrevendo uma coisa real.
```

<a id="spawn-fury-echo"></a>
## `_spawn_fury_echo`

```
Copia o frame que o corpo está mostrando AGORA num Sprite2D solto e solta
ele no mundo pra apagar sozinho. Nada de duplicate() do nó da tropa: o
corpo carrega efeitos pendurados (fogo, escudo, o rack de armas), e
duplicá-lo traria tudo junto — o que se quer é a silhueta, só.
```

<a id="sync-fury-stack"></a>
## `_sync_fury_stack`

```
Repassa o stack de FÚRIA (1-6, ver FURY_MAX_STACKS em troop_combat.gd) pro
efeito já pendurado — mesmo esquema do fogo em _sync_fury_stack acima,
chamado todo frame (set_stack só faz alguma coisa quando o valor muda).

Os 6 stacks são COMPRIMIDOS em 3 degraus visuais: a mecânica precisa de
granularidade (cada golpe recebido tem que valer algo), mas o olho não lê
seis intensidades diferentes de aura numa briga de seis corpos — lê três.
1-2 = esquentando, 3-4 = fervendo, 5-6 = no talo.
```

<a id="sync-acid-stack"></a>
## `_sync_acid_stack`

```
Removido em 2026-10-01. O efeito corrosivo tem uma única aparência fixa,
pois o status não acumula stacks.
```

<a id="max-visible-members-wide"></a>
## `MAX_VISIBLE_MEMBERS_WIDE`

```
Teto de sprites visíveis num pelotão. Era 3 (o grid tinha uma fileira só e
mais que isso virava amontoado); com a lane larga (cena2) a faixa dobrou de
altura e cabem 6 — pedido do usuário 2026-08-26. O marcador ×N continua
valendo pros grupos acima disso.
```

<a id="bloco-50"></a>
## `bloco-50`

```
Espalhamento 2026-08-26: TODOS os offsets abaixo foram multiplicados por
1.25, o mesmo fator que a tropa cresceu (TROOP_VISUAL_SCALE 0.5 ->
0.625). Sem isso o pelotao de 5-6 vira uma mancha so -- o sprite
cresce mas a distancia entre eles nao. A FORMA da formacao e a mesma
de antes, so escalada junto.
```

<a id="base-frame"></a>
## `base_frame`

```
Calculado direto do relógio (2026-09-02, era um contador
"walk_frame"/"walk_frame_clock" persistido na própria tropa e
incrementado a cada _process — ver o comentário antigo em cima do
laço removido de arcane_feint_match._update_animation_state). Igual
"idle" logo abaixo: sem estado nenhum pra guardar/mandar pela rede,
só depende de game.animation_clock (já sincronizado nos dois lados).
NA PARTIDA ONLINE isso importa de verdade: o contador antigo era um
campo de tropa que o HOST simulava E o CLIENTE também simulava
sozinho em paralelo (pra não travar entre retratos) — toda vez que
um retrato novo chegava, o valor de rede "atropelava" o valor local
e vice-versa, um cabo de guerra que fazia a marcha parecer travada/
presa nos primeiros frames (relatado pelo usuário 2026-09-02).
animation_clock não tem esse problema: idle/attack já provam isso.
```

<a id="bloco-52"></a>
## `bloco-52`

```
Mesma aceleração da fúria que o corpo de cena aplica no speed_scale
(ver _update_troop_visual_node) — os dois caminhos de desenho têm
que concordar, senão a tropa desenhada pelo renderer ficaria com o
ritmo antigo enquanto a de cena acelera.
```

<a id="bloco-53"></a>
## `bloco-53`

```
Dividido pela velocidade da fúria pelo mesmo motivo de
TroopCombat._troop_attack_cycle: com o sprite rodando mais rápido o
clipe acaba antes, e sem isto o orc furioso ficaria segurando o último
frame do golpe esperando um relógio que não é mais o dele.
```

<a id="troop-is-hurt"></a>
## `_troop_is_hurt`

```
Reação iniciada por TroopCombatDamage quando um membro perde ao menos
TroopCombat.TROOP_HEAVY_HIT_RATIO da vida máxima. A duração curta deixa
ataques comuns fluírem e ainda permite ler o clipe de hurt nos golpes fortes.
```

<a id="level-rank-setback"></a>
## `LEVEL_RANK_SETBACK`

```
Recuo de FILEIRA por nível de pelotão (2026-08-25, pedido do usuário: "nv1
na frente, nv2 um pouco atrás e nível 3 atrás ainda, mas no mesmo grid").
O espaçamento de saída da torre (TowerSystem.TOWER_REINFORCEMENT_LEVEL_
DELAY) só resolve a MARCHA: quando a leva alcança o grupo da frente e o
combate começa, todo mundo trava na mesma célula e os pelotões voltam a se
sobrepor. Aqui a separação é permanente e puramente visual — em pixels, e
sempre abaixo de meia célula (CELL = 32), então nenhum pelotão parece ter
saído do próprio grid.

Vale a leva inteira, não só o combate: como é offset fixo (nunca
recalculado pela composição), a tropa não salta de posição ao encostar no
inimigo.
```

<a id="slot-rank-setback"></a>
## `SLOT_RANK_SETBACK`

```
Recuo por ARQUÉTIPO, somado ao recuo por nível (LEVEL_RANK_SETBACK acima).
Pedido do usuário 2026-08-26: melee base e elite ocupavam o mesmo ponto e a
elite — a cara — sumia atrás da tropa comum. Agora a base segura a frente e
a elite fica meio passo atrás, no MESMO grid: é leitura de linha de frente
+ reforço, não mudança de posição lógica.
```

<a id="march-still-epsilon"></a>
## `MARCH_STILL_EPSILON`

```
Quanto a tropa precisa ter andado no frame pra contar como MARCHANDO. E bem
menor que um passo real (marcha = ~0.68 celula/s, ou ~0.011 celula por frame
a 60fps) e bem maior que o tremor de ponto flutuante do empurra-empurra entre
corpos, entao separa "andando devagar" de "parado tremendo".
```

<a id="march-still-frames"></a>
## `MARCH_STILL_FRAMES`

```
Quantos quadros PARADOS seguidos pra realmente contar como idle (ver
_refresh_marching abaixo). Pedido do usuário 2026-09-01 (print de um
especial "girando rapidamente" ao começar a andar, sempre pegando
idle_down no meio da marcha): um único quadro em que a tropa mal se moveu
— empurra-empurra de formação, fila atrás de um aliado, o próprio hop de
impacto — já bastava pra _refresh_marching devolver false e o corpo
piscar pra idle por um frame antes de voltar pro walk. Tropa GRANDE
(especial/gigante) esbarra nisso mais porque empurra mais forte os
vizinhos, gerando mais desses quadros isolados no meio de uma marcha
normal. Exigir alguns quadros SEGUIDOS filtra o tremor sem esconder uma
parada de verdade (formação travada por meio segundo ainda vira idle bem
rápido, só não mais em 1/60s).
```

<a id="refresh-marching"></a>
## `_refresh_marching`

```
Andou desde o ultimo frame? Guarda a posicao lida na propria tropa
("march_last_x"/"march_last_offset") e compara. Mede o resultado FINAL do
movimento em vez de perguntar pra cada regra da marcha se ela travou a tropa
— assim qualquer motivo de parada (formacao, fila, borda, espera pelo tanque)
cai no idle sem precisar ser listado aqui um por um.

Primeiro frame da tropa: nao ha posicao anterior, entao devolve true (walk).
Uma tropa recem-nascida esta sempre entrando marchando.
```

<a id="bloco-60"></a>
## `bloco-60`

```
CLIENTE ONLINE: quem responde isto é o HOST (ver
NetMatch._reconcile_troops / "_net_marching"). A medida local abaixo
compara a posição deste frame com a do frame anterior — no cliente essas
duas posições são o resultado de uma INTERPOLAÇÃO entre retratos que
chegam ~10x/s, então "não andou" era a resposta na maioria dos frames e
a tropa piscava entre andar e parada durante uma marcha perfeitamente
normal. A chave só existe em tropa vinda da rede; no host e no modo
offline nada muda.
```

<a id="blocked-visual-confirm-frames"></a>
## `BLOCKED_VISUAL_CONFIRM_FRAMES`

```
Quantos quadros o resultado de ts._troop_is_blocked precisa DISCORDAR do
estado confirmado antes da animação seguir a mudança (ver
_refresh_blocked_visual abaixo). Mesmo número do MARCH_STILL_FRAMES —
histerese simétrica pros dois lados (entrar E sair do bloqueio).
```

<a id="refresh-blocked-visual"></a>
## `_refresh_blocked_visual`

```
2026-09-02 (achado pelo usuário: "os heróis piscam idle/attack virado pra
baixo por 1-2 frames do NADA enquanto andam"): MARCH_STILL_FRAMES acima já
filtra o mesmo sintoma quando a causa é _refresh_marching devolvendo false
por um quadro isolado — mas _update_troop_visual_node checa
ts._troop_is_blocked (encostou num inimigo, ver troop_combat.gd) numa
ramificação SEPARADA, ANTES do "not marching" cair no idle, e essa
checagem não tinha histerese nenhuma. Duas tropas se aproximando cruzam a
borda do alcance quadro a quadro; se a distância oscila um tico em volta
dela — o mesmo tremor de subpixel que motivou o MARCH_STILL_FRAMES — o
bloqueio "pisca" true por 1 quadro sozinho, a tropa continua andando de
verdade (march_last_x mudou, marching=true) mas a animação pula pra
idle/attack virada pro inimigo naquele único quadro, sem nunca ter
realmente parado. Mesmo padrão de _refresh_marching: só troca o estado
CONFIRMADO depois de ver o valor cru diferente por alguns quadros
SEGUIDOS — filtra o tremor sem atrasar perceptivelmente uma parada de
combate de verdade (2 quadros a 60fps).

UMA leitura por tropa e por frame (ver o chamador em _sync_troop_visuals),
não uma por corpo do grupo — senão o contador andaria mais rápido que um
quadro por quadro.
```

<a id="saida-rapida-dos-status"></a>
## `saida-rapida-dos-status` — as 11 sincronizações (2026-09-17)

─── DE ONDE VEIO ───
Leitura da placa MEM PROBE no CELULAR dele (é lá que o jogo cai; no M4 está
bom): `troops:sync_visuals` = **5,42 ms/quadro** na virada 11, contra um
orçamento de 33 ms (`max_fps 30`). Ver
`docs/notas/ui__mem_probe.md#blocos-na-placa`.

─── O QUE ERA ───
`_update_troop_visual_node` roda POR CORPO VISÍVEL, por quadro, e terminava com
11 sincronizações de efeito de status (`_sync_status_effect` ×8 +
queimado/fúria/ácido). Cada uma faz uma busca de nó POR NOME pra descobrir que
não há nada a fazer — e a maioria das tropas nunca recebe status nenhum.

Medido (MicroBench, 60 tropas): as 11 custavam **7,8 dos 24,9 µs** do corpo.

─── O QUE FICOU ───
| | antes | depois |
|---|---|---|
| `_update_troop_visual_node` (1 corpo) | 24,9 µs | **17,4 µs** |
| `_sync_troop_visuals` (60 tropas) | 3,71 ms | **3,27 ms** |

O carimbo `teve_efeito` (`META_TEVE_EFEITO`) **nunca é apagado de propósito**:
quem já teve status uma vez volta a pagar as 11 pra sempre. Um contador seria
mais apertado e estaria ERRADO — `extinguish()` some com o nó DEPOIS, desbotando,
e o contador derivaria, deixando efeito preso no corpo.

─── O QUE NÃO FOI FEITO (e por quê) ───
O resto de `_update_troop_visual_node` (animação, direção, escala, tinta) é
decidido POR MEMBRO, mas é **idêntico pros membros do mesmo grupo** — dá pra
hoistar pra uma decisão por grupo (~2 ms no celular). Não fiz: é um refactor de
função de 300 linhas e o ganho não muda o regime (ver abaixo).

─── O TETO ───
Com ~60 grupos e ~2,5-3 corpos por grupo são ~150 corpos × 17 µs = o laço não
desce de ~15 ms só aparando. **Para 60 FPS o orçamento inteiro é 16,6 ms**
(já com 5 ms de `rcpu`), então o laço precisaria de ~6 ms — 3x menos, não 20%
menos. O multiplicador dominante é o NÚMERO DE CORPOS, não o custo de cada um.
Ver [[project_fps_60_alvo]].

<a id="decisao-de-animacao"></a>
## `decisao-de-animacao` — o clipe é escolhido a 10 Hz (2026-09-17)

─── O PEDIDO ───
*"Isso roda 60 vezes por segundo... meu deus do céu. reduz pra 10x por segundo."*

─── O QUE RODAVA 60x ───
A cadeia que decide QUAL clipe tocar e PRA QUE LADO virar: ~25 `if/elif`
(atacando, apanhando, conjurando, voando, flanco, parado, corredor...), depois
monta o nome (`attack_side_lvl2`) e confere no `SpriteFrames` com
`has_animation`, com fallbacks. Tudo isso **por corpo desenhado, por quadro** —
e a resposta só muda quando a tropa TROCA DE ESTADO.

Virou `_decide_animation` (a cadeia) + `_animation_plan` (o prazo e o cache).
O plano fica na tropa, não no corpo: os membros do mesmo grupo compartilham.

─── AS DUAS EXCEÇÕES (o que salva a porrada) ───
`attacking` e `_troop_is_hurt` refazem **na hora**, sem esperar o prazo. São os
dois estados em que 100 ms de atraso apareceriam — o clipe de golpe entrando
tarde é exatamente o que tira o peso da pancada. Conferido na MicroBench:

    PLANO parado=walk  cache_igual=true  batendo=attack  (refez na hora: true)

O prazo usa `TroopAttackStagger.next_scan_at`, que espalha as tropas entre os
quadros — senão as 24 voltariam a decidir no mesmo quadro.

─── NÚMEROS (MicroBench, 24 tropas, M4) ───
| | antes de tudo | com saída rápida | + 10 Hz |
|---|---|---|---|
| custo de 1 corpo | 24,9 µs | 17,4 µs | **13,8 µs** |
| `_sync_troop_visuals` | — | 1,02 ms | **0,79 ms** |

Corpo quase pela metade (**-45%**). No celular dele `troops:sync_visuals` era
5,42 ms → deve cair pra ~4 ms.

─── REVERTER ───
`tuning/troop_visual_tuning.tres` → `decisao_animacao_hz = 0` volta a decidir
todo quadro.

─── NÃO CONFERIDO ───
A bancada não encosta os dois exércitos, então **golpe/dor/idle em partida de
verdade não foram vistos rodando** — só `walk` (400 quadros, 3 níveis, nada
congelado) e a exceção testada na unha. Olhar isso numa partida jogada.

<a id="ricochet-stationary-shot"></a>
## Caçador Orc com RICOCHETE

```
O Caçador Orc normalmente toca `run_attack` porque sua lança é arremessada
durante a corrida. RICOCHETE usa o clipe `attack` parado para a saída no
4º quadro corresponder à pose de arremesso, sem parecer que ele só anda e
dispara.
```

<a id="penance-counter"></a>
## Contador da Penitência removido (2026-09-30)

O "1/3 ... 3/3" em cima da cabeça do Monge/Padre (`_sync_penance_counter`, Label fonte 10) saiu a pedido dele: "vamos só tirar isso". A carga continua na tinta dourada (`MonkPenance.tint`). Backup `../backups/penitencia-sem-contador-2026-09-30/`.
