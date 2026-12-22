# Notas de `scripts/troops/troop_flank.gd`

> **LEGADO (2026-09-20):** este módulo não participa mais do runtime. A
> manobra genérica de flanco e o `TroopFlankStun` foram retirados porque a
> escolha de alvo podia congelar um dos dois elites de forma dependente da
> ordem do quadro e o arco podia sobrepor corpos. O reposicionamento 2x1 agora
> pertence somente à `DOBRA-BRIGA`, em `troop_band_dodge.gd`; o restante desta
> página é histórico das regras antigas.

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_flank.gd — a MANOBRA DE FLANCO (quebra de troop_movement.gd,
2026-09-09). Quando existe brecha pra contornar a linha inimiga, o arco que
a tropa descreve pra passar por fora, o passo dentro do arco, o fim da
manobra e o multiplicador de velocidade enquanto ela dura.
```

<a id="flank-detect-range"></a>
## `FLANK_DETECT_RANGE`

```
MANOBRA DE FLANCO DO MELEE ELITE (2026-08-29, pedido do usuario: "usar
flancos e costas, cercar tropas inimigas... usar o campo de batalha
largo"). So o slot melee_especial faz isso, e so quando FICA TRAVADO de
verdade (ver FLANK_STUCK_THRESHOLD, disparado em _move_troops) — nao e o
comportamento padrao, e a diferenca real entre o melee base (so empurra de
frente) e o elite.

Como funciona, usando o mesmo wide_offset que ja da o "campo largo" (ver
game.FIELD_SPAN/_troop_visual_row): a tropa escorrega POUCO pro lado — o
suficiente pra passar raspando pelo corpo do inimigo, nao pra atravessar o
campo — enquanto continua avancando em x, ultrapassa o inimigo que a travou,
e so entao volta o wide_offset pra altura de origem. Nesse instante ela ja
esta do OUTRO LADO do alvo em x, entao a proxima luta acontece com ela na
posicao que seria "pelas costas". Nao precisa de mecanica de direcao/facing
nenhuma: a distancia euclidiana que ja existe (ver
TroopCombat._combat_distance, 2026-08-29) encontra o encontro sozinha.

Efeito ("quebrar formacao", pedido do usuario — sem bonus de dano por
enquanto): quem termina flanqueado ganha "formation_broken" e para de
contar como parede pra qualquer um (ver TroopCombat._troop_is_blocked) —
os aliados dele que ficavam presos atras dele ganham passagem, e o proprio
alcance/especial que se escondia atras dele solta da formacao (ver
_break_formation).
A que distancia o elite AVISTA o inimigo e ja sai pro lado, sem nunca trocar
golpe de frente (TESTE 2026-08-29 — ver o gatilho em _move_troops).

2.0 e a faixa da tropa de ALCANCE (as ranged miram de 2.0 a 3.0, ver
TroopCombat._troop_attack_reach): foi a regua que o usuario pediu, "1 range de
distancia, distancia da tropa alcance". Sobra bastante espaco pra ele sair de
lado com o inimigo ainda longe do encosto.

Substituiu os dois gatilhos anteriores, que dependiam do contato ter
acontecido: FLANK_STUCK_THRESHOLD (travado por N segundos) e "wants_flank"
(marcado quando um golpe frontal acertava). Se este teste nao vingar, e por
aqui que se volta atras.
```

<a id="flank-pass-margin"></a>
## `FLANK_PASS_MARGIN`

```
(Aqui morava FLANK_ROW_SPEED_ROWS, a velocidade vertical propria da manobra.
Saiu em 2026-08-29: com o passo em diagonal — ver _flank_step_toward — os dois
eixos andam JUNTOS num vetor so, entao uma velocidade vertical separada era
exatamente o que produzia o caminho em L.)
Margem de ultrapassagem em COLUNAS: o quanto ele precisa passar do x do alvo
antes de fechar o cerco.

0.35 -> 0.12 (2026-08-29, usuario: "esta indo um pouco mais do que deveria,
dai ele tem que andar um pouco de volta ate o alvo"). O recuo era real e vinha
exatamente daqui: ele parava 0.35 coluna ALEM do alvo e ainda estava 0.9
fileira de lado, entao a distancia de combate dava ~0.97 — fora dos 0.78 que
contam como engajado. Pra fechar essa sobra ele tinha que voltar em x enquanto
fechava a altura, e o passo pra tras aparecia na tela. Com 0.12 ele passa o
bastante pra ficar do outro lado e quase nao sobra x pra desfazer.
```

<a id="flank-arc-rows"></a>
## `FLANK_ARC_ROWS`

```
O quanto ele desvia de lado pra dar a volta, EM FILEIRAS. Era "vai ate a
borda do campo" (0.0/1.0 em wide_offset) ate 2026-08-29 e ficou ridiculo: com
FIELD_SPAN de 3 fileiras, sair de 0.3 pra 1.0 = 2 fileiras inteiras de
desvio, e o usuario viu o elite "descer laaa pra baixo uns 2 grids e voltar"
em vez de contornar o inimigo em combate corpo a corpo. 0.9 fileira e pouco
mais que a altura de um corpo (BODY_ROW_HEIGHT 0.55): passa por fora do
sprite sem sair do combate.
```

<a id="flank-speed-mult"></a>
## `FLANK_SPEED_MULT`

```
Corrida da manobra (2026-08-29). Foi 1.4, virou 2.0 e agora 3.0.

O 2.0 media a velocidade so no eixo x. Quando o passo virou DIAGONAL (ver
_flank_step_toward), o mesmo 2.0 passou a ser o modulo do vetor inteiro, entao
o avanco pra frente virou so a componente horizontal dele — na tela parecia
que o elite tinha voltado pra velocidade de marcha normal, que foi o que o
usuario reportou. 3.0 devolve a leitura de CORRIDA na diagonal.

E o unico momento em que uma tropa do jogo corre mais rapido que a marcha,
entao a manobra se anuncia sozinha na tela. O custo continua existindo — ele
corre PARADO DE BATER, e o relogio do FLANK_TIMEOUT nao para nunca.
```

<a id="flank-speed-level-step"></a>
## `FLANK_SPEED_LEVEL_STEP`

```
...e a corrida ESCALA COM O NIVEL do elite (2026-08-29, pedido do usuario:
"nivel 2 corre mais rapido, nivel 3 mais rapido ainda"). Multiplica o
FLANK_SPEED_MULT acima, entao a corrida efetiva fica 3.0 / 3.6 / 4.2.

O passo e de 20% por nivel de proposito, nao dobrando junto com a vida (ver
TROOP_LEVEL_STATS): velocidade aqui nao e so numero, e tempo de tela — o
FLANK_TIMEOUT nao muda, entao correr mais rapido tambem significa completar
mais manobras dentro do mesmo prazo. E o nivel 3 ja e o corpo mais forte do
campo; se ele tambem teleportasse, a manobra deixaria de ser legivel.
```

<a id="flank-timeout"></a>
## `FLANK_TIMEOUT`

```
Desistencia. Sem isto, um elite que nao consegue passar (alvo empurrando
junto, borda do campo, aliado na frente) ficaria em "flanking" pra sempre —
fora da marcha normal E fora da formacao, que e o pior dos dois mundos.
Era 3.0; virou 4.5 quando o passo passou a congelar durante o golpe (ver
ts._troop_is_attacking em _advance_flank_maneuver). Sem essa folga, um elite
que trocasse dois golpes no meio da volta estourava o tempo e abortava sempre.
```

<a id="flank-cooldown"></a>
## `FLANK_COOLDOWN`

```
Descanso depois de uma manobra. Sem isto o elite rodeia, para, e como o alvo
continua bloqueando (que e o certo — ver TroopCombat._formation_is_broken) ele
ficaria travado de novo e sairia pra outra volta na hora, pra sempre: um elite
dancando em circulos sem nunca bater.

6.0 -> 2.5 (2026-08-29): 6 segundos era o grosso do "demorando demais" que o
usuario viu — depois de UM flanco ele passava a partida inteira jogando de
melee_base. 2.5 ainda garante uma troca de golpes de verdade parado (o ciclo
de ataque e ~1s) antes de ele querer se reposicionar de novo, entao o que se
ve e briga-reposiciona-briga em vez de rodopio.
```

<a id="flank-ally-fight-range"></a>
## `FLANK_ALLY_FIGHT_RANGE`

```
O elite NAO abre a briga (2026-08-29, pedido do usuario: "quando o elite
detecta inimigo ele corre na frente dos melee base, perdendo totalmente o
sentido dele ser elite e os base serem os tanks"). O gatilho de flanco
sozinho fazia isso: FLANK_DETECT_RANGE (2.0) e maior que a distancia em que o
porrada encosta, entao o elite avistava primeiro e disparava — em corrida,
ainda por cima (FLANK_SPEED_MULT) — ultrapassando a propria linha de frente.

O flanco e uma manobra sobre uma briga que JA EXISTE. Ver _flank_opportunity:
a decisao nao e uma trava fixa, sao tres leituras do campo.

Perto o bastante do alvo pra dizer "a briga e ALI" — o aliado engajado tem
que estar no mesmo amassado, nao brigando do outro lado da lane.
```

<a id="flank-tank-lead-slack"></a>
## `FLANK_TANK_LEAD_SLACK`

```
Folga pra considerar que o tanque "vai chegar la antes de mim". Ele conta
mesmo estando um pouco atras do elite (0.6 celula): os dois marcham na mesma
velocidade, entao um aliado meio corpo atras ainda encosta no inimigo
praticamente junto — esperar por ele e o certo. Mais atras que isso e o elite
esta sozinho na ponta de verdade e ai a decisao muda.
```

<a id="flank-opportunity"></a>
## `_flank_opportunity`

```
Vale a pena flanquear ESTE alvo agora? Tres leituras, nesta ordem:

1. Ja tem aliado meu trocando golpe perto do alvo -> SIM. E exatamente o
   momento do flanco: alguem segura de frente, ele entra por tras.
2. Nao tem briga, mas tem aliado de linha de frente que chega la junto ou
   antes de mim -> NAO. Ele deixa o porrada abrir e segue marchando normal;
   dai a briga comeca e o caso 1 acorda sozinho no frame seguinte.
3. Nao tem briga NEM tanque -> SIM. Ele e a linha de frente agora (as tropas
   daquela lane morreram, ou ele chegou sozinho): esperar por um tanque que
   nao existe seria ele parado tomando dano de graca. Este e o caso que
   impede a regra de virar robotica.
```

<a id="theirs"></a>
## `theirs`

```
O lado do desvio e RELATIVO AO ALVO: ele contorna pelo lado de fora, se
afastando da altura do inimigo. A regra ate 2026-08-29 era
`1.0 if home + arc <= 1.0 else -1.0`, que nao olhava o inimigo nenhum e
por isso dava +1 quase sempre — o usuario viu todo elite "andando pro sul"
em vez de rodear.
```

<a id="bloco-13"></a>
## `bloco-13`

```
Empate (mesma altura exata, que e o caso mais comum quando os dois vem
marchando de frente um pro outro): contorna pelo lado que tem MAIS CAMPO,
nao sempre pra cima. Desempatar num lado fixo era parte do que fazia o
usuario ver "so de cima pra baixo" — com o exercito nascendo colado no
norte, o desempate pro norte batia na borda e caia no `if` abaixo, que
invertia pra baixo em todo mundo.
```

<a id="goal-row"></a>
## `goal_row`

```
ALTURA ABSOLUTA, NAO DESVIO SOMADO (2026-08-29, pedido do usuario: "ele ja
esta um pouco ao sul, entao nao precisa ir mais ao sul ainda"). Ate aqui o
arco era `home + side * arc`: o elite SEMPRE somava 0.9 fileira a onde ja
estava, mesmo quando ja estava de lado do alvo. Dava exatamente a cena que
ele descreveu — o elite corria pro sul pra "flanquear" um espaco vazio.

Agora o arco e medido a partir da altura do ALVO: o ponto de passagem e
`theirs + side * arc`, ou seja "passe 0.9 fileira ao lado dele", e o
deslocamento que o elite JA tem conta pra isso.
```

<a id="bloco-15"></a>
## `bloco-15`

```
Estourou o tempo (ver FLANK_TIMEOUT) ou o alvo morreu no meio da volta:
encerra e volta pra marcha normal a partir do proximo frame. Ninguem
"quebra formacao" nesse caso — a manobra nao se completou.

O tempo e ACUMULADO AQUI (flank_elapsed += delta), nao medido no relogio da
partida. Esta funcao so roda em frame que a tropa NAO esta golpeando (ver
"ANDA OU BATE" em _move_troops), entao contar pelo relogio fazia as pausas
de combate comerem o prazo: o elite passava a maior parte da janela parado
batendo e a manobra estourava antes de ele conseguir dar a volta. O flanco
abortava quase sempre e o usuario parou de ver flanco nenhum acontecer.
Assim o prazo mede PROGRESSO da manobra, que e o que ele sempre quis medir.
```

<a id="margin-dir"></a>
## `margin_dir`

```
Vai DIRETO pro ponto de ultrapassagem, na diagonal (ver
_flank_step_toward). Ate 2026-08-29 os dois eixos corriam com
velocidades proprias e independentes: o desvio de 0.9 fileira acabava em
~0.2s enquanto o avanco em x levava bem mais, entao o que se via era
descer primeiro e so depois andar pra frente — o usuario descreveu como
"movimento do cavalo do xadrez".
```

<a id="bloco-17"></a>
## `bloco-17`

```
"in": fecha o cerco VOLTANDO EM CIMA DO ALVO, agora pelo lado de tras.

Ate 2026-08-29 esta fase so corrigia a ALTURA (voltava pra flank_home_row) e
nao mexia no x. Parecia certo — "ele ja passou, so falta alinhar" — e estava
errado, porque os dois andam em sentidos OPOSTOS: enquanto ele fechava a
altura, o alvo continuava marchando pro outro lado e a distancia em x abria
sozinha. Quando a manobra terminava o inimigo ja estava fora dos 0.78 que
fazem alguem parar pra brigar, entao o elite seguia marchando reto. Foi
exatamente o que o usuario viu: "ele anda um pouco e nao para do lado da
tropa inimiga".

Agora ele PERSEGUE a posicao atual do alvo — tambem na diagonal — e a manobra
so acaba quando ele esta de fato engajado (ts._troop_is_blocked, a mesma
regra que o resto do jogo usa pra "estou em briga"). Dai o combate normal
assume e ele fica ali batendo.
```

<a id="flank-step-toward"></a>
## `_flank_step_toward`

```
Um passo EM LINHA RETA rumo a um ponto do campo, os dois eixos de uma vez.
Devolve true quando chegou.

Existe porque x e altura sao medidos em unidades diferentes: x em COLUNAS e o
wide_offset em 0..1 sobre a faixa inteira (ver game.FIELD_SPAN). Mover cada um
com sua propria velocidade da o caminho em L do cavalo de xadrez. Convertendo a
altura pra FILEIRAS antes de compor o vetor, o passo e um so nas duas direcoes
e o caminho sai na diagonal, que e a rota curta de verdade.
```

<a id="vaga-de-flanco"></a>
## A VAGA DE FLANCO (2026-09-17)

─── O SINTOMA ───
Uma torre elite nível 3, e no combate a leva inteira num ponto só. Ver
[[troops__troop_flank_stun]]#cabecalho pro contexto.

─── A CAUSA, QUE NÃO É TEMPO ───
A primeira suspeita foi verificação afrouxada — rescan longo demais do 1x1.
Não é: o rescan do flanco é de 0,1s (`TroopMovement.DECISION_RESCAN_SECONDS`),
escalonado por tropa. O flanco simplesmente **nunca consultava a vaga**:
`TroopMovement` dá `continue` no ramo `flanking` ANTES do
`TroopBandDodge.tick`. A 60 Hz o resultado seria idêntico.

O que existia era `_flank_opportunity`, e ela não conta ninguém. Ela responde
"vale a pena rodear este alvo?", e uma das respostas SIM é `fight_exists` —
já tem aliado brigando perto dele. Isso fica verdadeiro pra todas as outras no
instante em que a primeira engaja: quanto mais cheio, MAIS elites entram. E
como `goal_row` é `theirs + side * arc`, com o desempate do lado em
`home < 0.5`, todas calculam o MESMO destino.

─── POR QUE `fight_exists` FICOU ───
A ideia no dia anterior era invertê-lo — fazer a briga existente FECHAR a porta.
Isso mataria o desenho do flanco: o tanque segura de frente e a elite dá a
volta é exatamente o caso `fight_exists`, e é o mais interessante que a manobra
tem. O que faltava não era fechar a porta, era **contar quem já passou por
ela**.

─── A REGRA ───
`_flank_slot_taken` conta quantas aliadas estão no estado `flanking` com o
`flank_target_ref` apontando pro MESMO inimigo. Chegou em `flank_slots` (1), a
porta fecha pras seguintes — elas seguem a marcha e o `TroopBandDodge` resolve
normal, procurando outro alvo. É a irmã da vaga de briga
([[project_vaga_de_briga]]), decidida do mesmo jeito: sem estado, contando o
que já está em campo.

A checagem entra no TOPO de `_flank_opportunity`, que é o portão único da
manobra — assim todo chamador ganha a vaga de graça.

─── A REDE DE SEGURANÇA ───
`TroopPathing._drift_inside_wide_lane` dava `return` no ramo `flanking`, antes
da separação de corpos: duas elites rodeando podiam ocupar o mesmo pixel sem a
colisão macia enxergar. Agora ela roda, com quem flanqueia entrando como
ÂNCORA (só vertical — o x dela é rota própria de `_flank_step_toward`, e
empurrá-la pra trás faria a manobra tremer contra o próprio destino).

**Isto é rede, não solução.** O passo do flanco corre a `FLANK_SPEED_MULT`
(3x a marcha) e o empurrão da separação a 0,9 fileira/s: numa disputa direta o
flanco ganha e traz a tropa de volta pro destino. Ela só vale de verdade pra
corpos que não estão indo pro mesmo lugar — duas elites rodeando alvos
diferentes que ficaram perto. Quem resolve o empilhamento é a VAGA acima.

<a id="flank-target"></a>
## `_flank_target` e a mesma METADE (2026-09-17)

─── ALVO SÓ À FRENTE ───
O gatilho usava `_nearest_enemy_within(2.0)`, que não olha sentido. Um
inimigo que a elite acabou de ultrapassar (desviando ou brigando) virava
alvo: `goal_x` ficava atrás dela, `passed` já nascia verdadeiro e ela corria
DE COSTAS pra cima dele. Somado ao furo da vaga
([[troops__troop_flank_back_slot]]), dava o vai-e-volta: rodeia pra trás,
fica parada 4,5s, anda, esfria 2,5s, rodeia de novo.

─── MESMA METADE ───
`_flank_opportunity` filtrava aliado por `_same_lane` — no campo único a lane
é UMA só. Uma briga ou um tanque da OUTRA metade (que fica a ~1 fileira, dentro
de `FLANK_ALLY_FIGHT_RANGE` 1,5) contava: a elite rodeava achando que existia
briga, ou não rodeava achando que tinha tanque chegando — tanque que nunca
alcança esse alvo. Agora é `TroopBandLock.same_grid(aliado, alvo)`.

<a id="flank-row"></a>
## `_flank_row` — o arco pela régua da trava (2026-09-17)

─── O SINTOMA ───
A elite "rodeando" passava POR DENTRO do alvo e tremia contra o trilho.

─── A CAUSA (números de hoje) ───
`elite_ignores_lock = false` no .tres: a elite anda na coleira.
Coleira = `min(48px/2, vão entre sub-trilhos/2 − 4px)` = 0,123 (~12px).
O arco é 0,9 fileira = 0,3. Dois clamps diferentes brigavam:
- `_flank_step_toward` clampava em `home ± 0,123` CRU;
- `TroopBandLock.apply` (no quadro seguinte, antes do flanco) clampa com
  `MarchBand.clamp_to_selected_lane`, que corta o sub-trilho de dentro em 0,335.
Elite e alvo no sub-trilho 0,335 (empate, caso mais comum): destino 0,635 →
flanco deixa ir até 0,458 → trava puxa pra 0,335 → a elite corre na altura
EXATA do alvo, atravessando o corpo.

─── A REGRA ───
O flanco pega o CORREDOR emprestado (`TroopBodyCorridor.open`, renovado a cada
passo, igual ao desvio) e toda altura da manobra passa por
`TroopBandLock.clamp_to_home` — a mesma função da trava. Com o corredor aberto
a elite tem a METADE inteira (0,083..0,417 no norte) e a troca de lado do
`_start_flank_maneuver` passa a medir espaço contra essa régua, não contra a
borda do campo. Empate em 0,335 agora contorna por 0,083 (~24px do alvo).

`TroopBandDodge.clear` no começo da manobra: um `dodge_band` velho sobrevivia
ao flanco, prendia a mira (quem desvia não bate) e puxava pra outra altura
nos primeiros 0,2s depois do cerco.

<a id="so-a-propria-briga"></a>
## SÓ A PRÓPRIA BRIGA — 1x1 também pra elite (2026-09-17, mesmo dia)

─── O SINTOMA ───
*"O elite está batendo em inimigos que estão 1x1, mas acho que estão trocando
de lugar... mesmo sem a variante ligada. É só o elite."*

─── A CAUSA ───
Duas coisas desta mesma data, somadas:
1. `_flank_opportunity` respondia SIM pra `fight_exists` (aliado já brigando
   perto do alvo) — o desenho de 08-29, "alguém segura de frente, ela entra por
   trás". Com a vaga de costas ([[troops__troop_flank_back_slot]]) isso passou
   a FUNCIONAR, e virou 2x1 em briga que já tinha dono.
2. `_start_flank_maneuver` soltava o PAR da elite ([[troops__troop_pairing]]):
   o inimigo que era dela era repareado com outro aliado enquanto ela mergulhava
   na briga do porrada — a leva inteira se reorganizava, e na tela lia como
   troca de lugar (sem ROUBA-POSTO nenhum).

─── A REGRA ───
A elite só rodeia a briga que é DELA:
- com pareamento, `_flank_target` só devolve o PAR (à frente, a até
  `FLANK_DETECT_RANGE`); sem par, só inimigo cuja vaga está livre;
- `_flank_opportunity` recusa se `_slot_taken` (vaga com dono). `fight_exists`
  saiu; `FLANK_ALLY_FIGHT_RANGE` ficou sem uso. Com par, o tanque não impede
  (a briga é dela por decisão do pareamento); sem par, a regra do tanque de
  08-29 continua;
- o começo da manobra NÃO solta o par: o alvo vira (ou continua) o par dela;
- `TroopPairing._busy` não conta como "fora da briga" quem rodeia o PRÓPRIO
  par, e `_in_contact` trata a elite rodeando como já em contato — ninguém
  rouba a vaga no meio da volta.

O agarrão (TroopFlankStun) e o arco pela metade continuam iguais.

<a id="fecha-dentro-do-golpe"></a>
## Fecha DENTRO do golpe + especial fora do flanco (2026-09-17, mesmo dia)

- O cerco (`in`) termina quando a elite chega a `TroopPairing.stop_distance`
  (23px), não mais em `_troop_is_blocked` (borda do alcance, 25px). Na borda os
  dois ficavam de costas a 0,78 e qualquer deriva soltava a briga — ver
  [[troops__troop_pairing]]#segura-o-chao.
- O ESPECIAL não é alvo de flanco (`_fights_backwards`): ele só briga pra
  frente (`TroopReach._special_target_is_forward`), então depois da volta
  nenhum dos dois conseguia bater e a elite seguia pro núcleo.
