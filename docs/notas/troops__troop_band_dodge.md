# Notas de `scripts/troops/troop_band_dodge.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
troop_band_dodge.gd — A VAGA DE BRIGA e o DESVIO DE FAIXA (2026-09-14).
```

─── O PEDIDO ───
"Não tem motivo da tropa ficar ali parada atrás sem brigar e sem andar. A
tropa TEM QUE ANDAR, TEM QUE ACHAR UM DESVIO DO QUE TEM NA FRENTE, E ANDAR.
Temos 4 grids de lane e não estamos usando, tá sendo muito mal aproveitado."

O diagnóstico veio da sonda de dano (ver [[ui__debug__damage_probe]]): 2:20 de
partida, 105 × 112 mortos, e o núcleo em 30 × 30 — ninguém atravessa. A leva
inteira empoçava no primeiro contato e virava alvo parado de torre.

─── A REGRA ───
Cada inimigo tem `engage_slots` VAGAS (1 por padrão). Quem não pegou vaga —
isto é, quem tem aliado mais perto daquele inimigo — não para na fila atrás
da briga: escorrega pro lado e passa marchando. A vaga é decidida por
distância, sem estado nenhum: quem chegou primeiro briga, e a regra é a mesma
pros dois lados.

**A VAGA CONTINUA SENDO 1** (2026-09-14, à tarde, ao cortar o campo pra duas
faixas — ver `troops__march_band.md#duas-faixas`): *"quero que as tropas
avancem para fazer pontos e não fiquem paradas brigando e tomando hit de
torre"*. A conta de 1x1 não mudou; o que mudou foi PARA ONDE o excedente vai.

**Antes:** ele trocava de faixa, escolhendo a mais livre das 4.
**Agora:** ele escorrega pro lado DENTRO da própria metade. Cada faixa ficou
duas vezes mais gorda (2 fileiras = 64px), a coleira subiu pra 48px, e o
desvio de ±0,75 fileira é mais largo que os 0,7 de
`TroopPathing.CONVERGE_MAX_ROWS` — ou seja, quem desvia **fica fora do alcance
de alinhamento** da briga que está passando e segue reto pro núcleo.

Isso é o que preserva a promessa do clique: a tropa nunca sai da metade que o
jogador escolheu (`TroopBandLock`), mas também nunca fica parada nela.
`band_heights()` (as duas metades) agora só serve pra ELITE, que é a única que
atravessa.

O tick() continua chamado por quadro para avançar a trajetória lateral, mas a
busca do inimigo à frente e a decisão de disputar a vaga são reavaliadas a
10 Hz por tropa. A marcha pode responder com até 0,1s de atraso sem parar o
movimento, a animação ou a validação da vaga antes do golpe.

─── OS TRÊS GANCHOS ───
- `TroopMovement._move_troops` — o `tick()` antes do teste de bloqueio: quem
  está desviando não para, e anda a `dodge_speed_mult` da velocidade.
  Era 0,8 (penalidade); desde 2026-10-01 é **1,2**, pedido dele pra quem
  escapa do 1x1 atravessar as torres mais rápido (partidas sem K.O.).
- `TroopTargeting._attack_target_index` — quem está desviando não mira. Sem
  isso ela golpeia de passagem, e um golpe já trava a marcha (regra "anda ou
  bate, nunca os dois"), então o desvio nunca sairia do papel.
- `TroopMovement`, ramo de ataque — carimba `engaged_since`/`engaged_tick`
  também durante o golpe, não só no bloqueio. É esse carimbo que a torre lê
  pra saber quem está preso (abaixo), e ele oscilava enquanto a tropa batia.

─── A ULTRAPASSAGEM ───
Não parar não bastava: com um aliado à frente, a marcha caía pros 30% de
`TroopPathing.BLOCKED_ADVANCE_MULT` e a de trás só arrastava atrás do
engarrafamento. Agora, quando o aliado da frente está PRESO numa briga
(`pinned()`, o mesmo carimbo `engaged_tick`), ela passa a `overtake_speed_mult`
— por dentro do mesmo grid, no espaço que o sidestep de aliado já abre. Aliado
que está só andando na frente continua valendo fila: ali não há o que
ultrapassar.

─── SÓ NO CAMPO ÚNICO ───
`active()` exige `wide_central_lane` e a lane do campo. As lanes clássicas
(que não rodam, ver [[project_cena2_campo_unico]]) e o corredor da faixa de
virada ficam com o comportamento de sempre.

─── A TORRE MIRA QUEM ANDA ───
O par disto vive em `TowerDamage.prefer_marching` (knob
`target_marching_first` na régua das torres): enquanto houver inimigo
marchando no alcance, a torre ignora quem está preso na briga. A torre
defende o CAMINHO; executar quem já está ocupado era o que transformava toda
leva em cadáver no meio do campo. Com o campo inteiro travado ela volta a
atirar em quem estiver lá.

**DESLIGADA em 2026-10-01** (`target_marching_first = false` no .tres): o 1x1
já resolveu a leva parada (só 2 param por briga) e a regra passou a fuzilar
justamente quem escapava pra pontuar — partidas acabavam sem K.O. A torre
voltou a mirar o mais perto.

─── KNOBS ───
Tudo em `res://tuning/troop_band_dodge_tuning.tres`. `enabled = false`
devolve a marcha empoçada de antes em 1 clique; `engage_slots = 2` deixa dois
corpos por inimigo antes de o terceiro desviar; `ally_weight` acima de zero é
o que espalha a leva pelas 4 faixas em vez de mandar todo mundo pra mesma.

<a id="elite-caca"></a>
## A ELITE NÃO FOGE, CAÇA (2026-09-14)

Quando perde a vaga, a tropa comum escolhe a faixa mais VAZIA (`_freest_band`)
ou passa reto dentro da própria grid. A elite faz o contrário: `_elite_band`
procura, dentro de `elite_hunt_cols`, a briga mais perto que ainda tem VAGA em
OUTRA altura, e atravessa pra lá. Sem nenhuma vaga por perto ela cai no
`_freest_band` das outras.

O preço é justo e é o que dá leitura: enquanto atravessa ela está `dodging`, e
`dodging` não mira (ver TroopTargeting) — mas pode ser atacada.

Uma linha precisou sair de `_slot_taken` pra isso funcionar: o filtro
`same_grid(troop, other)`, que perguntava se o ALIADO está na MINHA grid. Quem
decide a vaga é quem pode brigar com o INIMIGO — `_direct_troop_combat_allowed
(other, enemy)`, logo abaixo. Pra tropa no trilho as duas perguntas dão a mesma
resposta (o inimigo está na minha grid); pra elite medindo uma vaga da faixa
vizinha, a primeira cegava a conta.

<a id="fim-da-ultrapassagem"></a>
## A ULTRAPASSAGEM TEM FIM (2026-09-14)

─── O SINTOMA ───
"Quando tem um 1x1 rolando e a unidade de trás chega, ela deveria ignorar esse
1x1 e seguir o caminho dela, e se encontrar um novo inimigo ela engaja 1x1.
Ela não tá fazendo essa última parte — tá andando sem parar até o núcleo sem
entrar em combate."

─── A CAUSA ───
`combat_overtake` liga uma imunidade BILATERAL (`TroopReach.
_direct_troop_combat_allowed` devolve false pros dois lados, `_is_engaged`
devolve false, `_attack_target_index` devolve -1). Ela existe pra durar UMA
travessia. Mas `_overtake_still_required` só perguntava três coisas — o
inimigo original está vivo? está na minha grid? a vaga dele ainda é de outro?
— e nenhuma delas fala de POSIÇÃO.

Resultado: a tropa passava pela briga, a briga continuava atrás dela, as três
respostas continuavam "sim", e a imunidade não desligava mais. Ela atravessava
o campo inteiro invisível, e o que a parava era o núcleo.

─── A CORREÇÃO ───
Uma quarta pergunta, a primeira de todas: **já passei?** Quando o inimigo que
causou a ultrapassagem fica pra trás mais de `pass_clearance_cols`, a imunidade
cai no mesmo quadro e o `tick()` segue reto pro `_enemy_ahead` — que acha o
PRÓXIMO inimigo e resolve normal: vaga livre vira 1x1, vaga tomada vira uma
ultrapassagem nova, com uma folga nova, contada a partir DESSE inimigo.

`pass_clearance_cols` já existia no `.tres` desde o dia do sistema, com a
descrição certa ("distância além do inimigo que a unidade precisa percorrer
antes de sair do modo overtake") — e nunca tinha sido lido por ninguém.

─── POR QUE A FOLGA, E NÃO ZERO ───
A folga (1.6) precisa ser maior que o alcance do corpo a corpo (`game.
TROOP_MELEE_RANGE`, 0.78). Soltando a imunidade ao lado do inimigo, ela fica
dentro do raio de parada dele: `TroopPathing._movement_is_blocked` trava a
marcha (ele não filtra vaga), e `_attack_target_index` recusa o golpe (ele
filtra). Ou seja, ela pararia colada na briga alheia sem brigar — exatamente o
empoçamento que o sistema inteiro existe pra apagar.

<a id="dono-da-vaga"></a>
## O DONO NUNCA PERDE A PRÓPRIA VAGA (2026-09-17)

─── O SINTOMA ───
Porrada brigando que, entre um golpe e outro, dava um passo pra frente e
entrava no corpo do inimigo (e a separação, sem ele ser âncora, empurrava pra
trás). Anda E bate.

─── A CAUSA ───
Duas perguntas sobre a MESMA vaga com respostas diferentes:
- a MIRA (`TroopTargeting._combat_slot_available`) diz "é minha" se eu tenho
  `combat_target_lock` nesse inimigo;
- a MARCHA (`_movement_is_blocked`, `_is_engaged`, `_troop_is_blocked`) caía
  direto em `_slot_taken`, que só conta OS OUTROS por distância. Um aliado
  passando rente ao inimigo (desvio, elite rodeando) ficava mais perto que o
  dono → `_slot_taken` dizia "ocupada" → o dono destravava a marcha por até
  0,2s (cache) enquanto a mira continuava batendo.

─── A REGRA ───
`_owns_slot` no topo de `_slot_taken`: trava persistente, golpe com impacto
pendente ou vaga de costas ([[troops__troop_flank_back_slot]]) = a vaga é
minha, ninguém tira. É a mesma frase da mira, agora dita pelos dois lados.

<a id="especial-vira-suporte"></a>
## O ESPECIAL VIRA SUPORTE, NÃO MELEE (2026-09-18)

─── O PEDIDO ───
No combate 1x1 existe a vaga de briga (melee) e a vaga de apoio (`alcance`,
1 por luta). O especial estava caindo na vaga de briga — competindo com o
melee pela mesma vaga — em vez de ficar como apoio, igual o `alcance`.

─── A CAUSA ───
Duas peças:
1. `stone_gnoll` (especial do Orc) era o único especial sem `"ranged": true`
   em `troop_registry.gd` — os outros 5 (`lich`, `beholder_vampire`,
   `mushroom`, `slime_boss`, `swordsman_7_9`) já tinham. Sem essa flag,
   `TroopReach._is_ranged_troop` devolve falso e `TroopPairing.verdict/hold`
   tratam a tropa como melee cheio (trava e segura a briga).
2. Mesmo os especiais já `ranged: true` continuavam disputando a vaga DIRETA
   em `_slot_taken` (`troop_band_dodge.gd`): só o slot `"alcance"` ganhava a
   capacidade de apoio (1 por luta) separada da vaga de briga.

─── A REGRA ───
`stone_gnoll` ganhou `"ranged": true` (agora todo especial é ranged, igual à
[[project_lumali_um_verbo_por_tropa]] — um comportamento por arquétipo).
`_slot_taken` agora trata `alcance` E `especial` como `support_slot`: os dois
têm vaga de apoio própria (1 por luta), nunca competem pela vaga de briga do
melee.
