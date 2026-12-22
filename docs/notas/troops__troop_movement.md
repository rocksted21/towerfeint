# Notas de `scripts/troops/troop_movement.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_movement.gd — bloco de MOVIMENTO/CICLO DE VIDA tirado de
troop_system.gd no split de 2026-08-22 (o arquivo tinha passado de 1900
linhas). Aqui mora tudo que faz uma tropa NASCER, MARCHAR, FUNDIR com
outro grupo e SUMIR da lista quando morre/funde — a marcha em si
(_move_troops) inclui os desvios especiais de movimento (medo, "preso",
empurrão, assombração do Fantasma, puxão da caverna) porque são todos
ramos do mesmo laço de posição por frame. Golpe/dano de verdade mora em
troop_combat.gd; skills especiais em troop_abilities.gd; desenho em
troop_visuals.gd.

`ts` é a referência de volta pro TroopSystem (a fachada que junta os 4
módulos, ver troop_system.gd) — usado sempre que este arquivo precisa
chamar algo que mora em combate/habilidades/visual (ex.: _troops_fight,
_has_status, _update_troop_visual_node). Chamadas a funções deste
PRÓPRIO arquivo continuam diretas, sem `ts.`.
Morte do núcleo (o intervalo entre o golpe final e o painel de fim) —
preload e não class_name pelo motivo de sempre: arquivo novo só entra no
cache de classes globais depois de uma varredura do editor.
```

<a id="corehitbox"></a>
## `CoreHitbox`

```
ONDE o núcleo pode ser atingido — o nó "HitBox" que o usuário desenhou dentro
de NucleoP1/NucleoP2. É o alvo da marcha e a linha de dano (ver _score_goal_x
e _core_funnel_offset). SÓ HOST: o cliente nem roda a marcha, o dano de
núcleo já viaja em blue_core/red_core no retrato.
```

<a id="charge-collision-radius"></a>
## `CHARGE_COLLISION_RADIUS`

```
Raio de "colisão de verdade" do esqueleto-projétil do Caixão elite do
vampiro (ver "outro == charging" em _move_troops) — quando ele chega
perto o bastante da posição ATUAL do alvo, explode ali mesmo. Não há dano
por fim de cronômetro: os dois corpos precisam entrar neste raio. 16px é a
soma dos raios de 8px das colisões de tropa.
```

<a id="outro"></a>
## `outro`

```
"intro" (só nos zumbis do Chamado dos Mortos, ver game.tower_system._vampire_grave_fire):
"reviving" fica parado no lugar enquanto a animação de morte toca
ao contrário; ao terminar (duração real da animação "death" desse
tipo), vira "walking_in" e caminha em LANE (não em x) até a lane de
combate mais próxima. Ao chegar, "intro" esvazia e a tropa segue o
resto do frame como qualquer outra — nunca mais entra aqui de novo.
"outro" (só a Entrada da Caverna do orc hoje, ver game.tower_system._orc_cave_fire):
oposto do "intro" acima — em vez de nascer sumindo e caminhar pra
DENTRO da formação, o grupo caminha pra FORA (rumo à boca da
caverna) e, ao chegar, desaparece de vez (_queue_troop_death, sem
voltar pra `survivors`). Não briga nem avança nesse meio-tempo.
```

<a id="outro-curve"></a>
## `outro_curve`

```
"outro_curve": a trilha que o usuário desenhou como Path2D na
cena da torre, já convertida pro espaço de célula em
OrcCavePath.pull_curve (ver scripts/towers/orc_cave_path.gd) —
é a MESMA Curve2D que o nó Path2D guarda por baixo, começando de
onde a tropa estava. sample_baked(dist) anda em VELOCIDADE
CONSTANTE por ela, igual a um PathFollow2D, então o `t` linear
vira passo uniforme. (Até 2026-09-08 existia aqui um segundo
caminho, "outro_path" + Catmull-Rom no braço: ele acelerava nos
trechos curtos perto da portinha e era ISSO que fazia a tropa
andar errática na frente da caverna. Morreu junto com os Area2D.)
O lerp reto abaixo é só a rede de segurança de sempre.
```

<a id="suck-duration"></a>
## `suck_duration`

```
SUCÇÃO do Slime Chefe (ver slime_boss_suction.gd): o corpo desliza
em linha reta até a boca dele e FICA lá parado até o módulo
resolver a engolida — não briga nem avança no meio disso, igual ao
"entering_cave" da caverna do Orc logo acima. A morte NÃO é aqui:
quem tira o corpo do campo é o próprio módulo, que precisa
fotografar tipo/vida/time antes pra poder cuspir de volta.
```

<a id="drag-dur"></a>
## `drag_dur`

```
Núcleo de Runas (torre "especial" do infernal, ver
vampire_tower._rune_core_capture): o golpe que MATARIA o inimigo em
vez disso o PARALISA. O time já virou o do dono no instante da
captura — aqui o corpo (ainda visível) é rebocado pelo tentáculo
até o ponto do ritual, fica preso "sendo corrompido" e então volta
a marchar como aliado. Não briga nem avança nesse meio-tempo.
```

<a id="bloco-8"></a>
## `bloco-8`

```
Fim do "hold": HP volta ao cheio e ele SAI do centro da torre
CAMINHANDO RETO (x constante) até a lane mais perto — só então
vira marcha normal. Fica "corrompido" (tinta vermelha
permanente, ver troop_visuals) pra sempre.
```

<a id="bloco-9"></a>
## `bloco-9`

```
"charging" (esqueleto do Caixão elite do vampiro, ver
game.tower_system._vampire_launch_skeleton/_spawn_charging_troop
abaixo): mesmo princípio do "entering_cave" acima só que em vez de
sumir numa boca de caverna, a tropa nasce correndo e segue a posição
ATUAL do inimigo-alvo (`charge_target`) com velocidade limitada. Se o
alvo morrer ou virar aliado no caminho, o esqueleto some sem causar dano. `charge_row`
guarda a altura absoluta da carga; usar `lane + wide_offset` também
somava uma faixa aleatória do esqueleto e fazia ele saltar para outro
grid na lane larga. No cliente, o campo é interpolado como a altura de
rota dos corredores.
```

<a id="collided"></a>
## `collided`

```
Colisão é pelo contato observado entre as posições atuais. A carga corrige
a direção todo quadro e move no máximo `charge_speed * CELL * delta`; ela
só aplica dano quando a distância fica dentro de `CHARGE_COLLISION_RADIUS`.
O impacto visual aparece entre os dois corpos no ponto de contato.
```

<a id="bloco-11"></a>
## `bloco-11`

```
SOME na hora, sem animação de morte (pedido do usuário
2026-08-27: "não coloque o animation de death dele") — a
explosão de ossos já É o efeito de morte dele. Por isso NÃO
chama _queue_troop_death (que joga a tropa em
game.fallen_troops pra tocar "death"): simplesmente não
entra em `survivors`, e _set_troops (no fim de
_move_troops) já libera o nó visual sozinho porque nenhum
troop sobrevivente aponta mais pra ele.
```

<a id="bloco-12"></a>
## `bloco-12`

```
"reanim" (Reanimação dos Ossos Amaldiçoados, ver skeleton_reanimate.gd):
igual ao "reviving" — parado no lugar tocando a morte ao contrário —
MAS sem a fase "walking_in" depois: o Osso volta EXATAMENTE onde
caiu, não marcha pra dentro da formação. Só espera a animação e
vira tropa comum ali mesmo. Não briga nem avança nesse meio-tempo.
```

<a id="target-lane"></a>
## `target_lane`

```
Duração FIXA (não por velocidade — ver game.VAMPIRE_REVIVE_WALK_IN_DURATION),
de propósito: bug 2026-08-21 achado testando — com passo em
game.TROOP_SPEED, uma torre nível 2/3 (cooldown de 1.3-1.6s) disparava
de novo ANTES do zumbi anterior terminar de reviver+andar (podia
levar quase 2s), empilhando vários zumbis distintos (lanes
ligeiramente diferentes = ts._can_join_groups nunca funde) perto da
própria torre. Tempo fixo garante reviver+andar sempre abaixo do
cooldown mais rápido do vampiro.
```

<a id="wide-field"></a>
## `wide_field`

```
Campo unico (ver game.FIELD_LANE/FIELD_SPAN): depois que as 4 fileiras
de combate viraram uma faixa so, game._nearest_lane so tem o id 2 pra
devolver — e o id 2 e a BORDA DE CIMA do campo, nao o meio. No mapa de
2 fileiras "wide_offset = 0.0" era so "a de cima da dupla" e o erro era
de meia fileira; agora joga o zumbi colado no teto do campo, 1.5
fileira acima de onde ele devia parar. Entao a marcha mira o MEIO do
campo e o wide_offset final vira 0.5.
```

<a id="bloco-15"></a>
## `bloco-15`

```
target_lane já chega em cima de um id exato de lane (sem resto
fracionário), então zerar aqui é continuar exatamente de onde
_troop_visual_row estava desenhando um instante atrás (que,
durante o intro, ignora wide_offset — ver aquela função). Sem
isso a tropa "herdava" o wide_offset aleatório sorteado lá no
spawn assim que o intro acabasse, pulando de novo.
```

<a id="bloco-16"></a>
## `bloco-16`

```
"Medo" (torres do vampiro, ver ts._apply_status) quebra a formação: o
grupo foge na direção OPOSTA do avanço normal, mesmo se estava
travado numa zona de combate — o pavor vence a luta. clampf evita
cruzar a própria borda do tabuleiro (senão dispararia dano de
núcleo pro lado errado, já que essa checagem abaixo assume avanço).
```

<a id="bloco-17"></a>
## `bloco-17`

```
Empurrão do Míssil Arcano do Lich (ver "knockback_started" em
ts._fire_lich_missile_hit, troop_abilities.gd) — desliza de knockback_from_x
até knockback_target_x num tempo fixo, ignorando marcha/bloqueio
normal (mesmo padrão de "entering_cave" acima). O projétil fica
reparentado no nó visual desta tropa (ver
ts._launch_lich_missile_knockback), então anda junto sozinho — aqui só
precisa mexer em troop.x. Pedido do usuário 2026-08-22.
```

<a id="bloco-18"></a>
## `bloco-18`

```
ANDA OU BATE, NUNCA OS DOIS — regra do JOGO INTEIRO (2026-08-29, pedido
do usuário: "ele tá atacando e se movendo ao mesmo tempo, isso não pode
acontecer, tem que ser um ou outro").

Parecia que já era assim, e não era: quem está brigando normalmente não
chega na marcha porque _troop_is_blocked corta antes — só que esse teste
usa _troop_range (0.78, o encosto) enquanto o GOLPE alcança
MELEE_SUPPORT_REACH (1.55, duas fileiras). Ou seja, todo mundo da segunda
fileira pra trás alcançava o inimigo e batia SEM nunca contar como
bloqueado, e seguia marchando no meio do próprio golpe. Não era do
flanco: era de sempre, em toda tropa de apoio do jogo.

Fica aqui em cima, antes de assombração/flanco/marcha, pra valer pra
todos os modos de andar de uma vez. Estados de roteiro (intro, outro,
medo, empurrão) ficam ACIMA de propósito: aqueles não são a tropa
decidindo andar, são animação/deslocamento forçado, e travar eles no meio
deixaria o corpo preso no ar.
```

<a id="bloco-19"></a>
## `bloco-19`

```
Assombração do Fantasma (ver "backline_raid_chance" em
troop_registry.gd, pedido do usuário 2026-08-22 — primeira tropa
a atravessar a própria linha de frente): enquanto "haunting", ele
ignora quem bloquearia um golpe comum e segue direto rumo à
tropa de ALCANCE inimiga, translúcido (ver "haunting" em
ts._update_troop_visual_node). Só para de andar quando entra no
alcance de um inimigo à distância de verdade; se o alvo sumir
(morreu antes dele chegar), a assombração acaba e ele volta a
seguir as regras normais de marcha a partir deste mesmo frame.
```

<a id="bloco-20"></a>
## `bloco-20`

```
TESTE 2026-08-29 (pedido do usuário: "vamos remover o primeiro ataque
frontal do elite... quando ele detectar um inimigo a 1 range de
distância ele já corre ali pra perto ou do lado, e começa os ataques").

O elite NUNCA chega a trocar golpe de frente: ele avista o inimigo de
longe (FLANK_DETECT_RANGE) e já sai pro lado. Por isso o gatilho subiu
pra cá, ANTES do teste de bloqueio — antes ele morava dentro do bloco de
"estou travado", ou seja, só existia depois do contato acontecer.
```

<a id="bloco-21"></a>
## `bloco-21`

```
Sorteio único (ver "haunting_rolled") no instante em que a
marcha esbarra na linha de frente inimiga: só tenta virar
espectro se existir uma tropa de alcance inimiga de verdade
pra caçar, senão ele atravessaria a linha inteira à toa rumo
ao núcleo.
```

<a id="bloco-22"></a>
## `bloco-22`

```
Estouro espectral no instante da transformação — sem
isto a única pista era o alpha 50% (ver "haunting" em
troop_visuals.gd), fácil de nunca notar. Pedido do
usuário 2026-08-26.
```

<a id="bloco-23"></a>
## `bloco-23`

```
Mensagem de status só pra dar visibilidade (2026-08-22,
ajuda a depurar já que o gatilho é 30% de chance e só
acontece se houver tropa de alcance inimiga por perto —
fácil de nunca ver acontecer num teste curto).
```

<a id="bloco-24"></a>
## `bloco-24`

```
INVESTIDA PÓS-VITÓRIA (ver POST_WIN_CHARGE_SECS): chegou aqui = NÃO
está mais travado. Se no frame passado ainda estava (engaged_tick) e a
briga durou o mínimo, o inimigo da frente caiu — corre pra dentro do
buraco antes do próximo reforço inimigo tapar. Só linha de frente.

REMOVIDA em 2026-09-25: o bloco hoje só apaga o `engaged_tick`.
```

<a id="bloco-25"></a>
## `bloco-25`

```
Lich "ocupado" (ver "lich_busy_until" em ts._troops_fight) — pedido
do usuário 2026-08-27: "eu quero calma... ele não vai andar até
terminar de soltar os 3 tornados", com meio segundo de respiro
depois. Trava a marcha mesmo se o inimigo já morreu/saiu do
alcance no meio da skill (_troop_is_blocked sozinho não cobre
isso — ele só olha se tem inimigo perto AGORA).
```

<a id="bloco-26"></a>
## `bloco-26`

```
Slime Chefe de boca aberta (ver slime_boss_suction.gd): a sucção
inteira acontece com ele PARADO. Além de ser o gesto certo (ele se
planta pra puxar), é o que deixa o destino congelado das vítimas
valer — elas deslizam pra onde a boca estava no instante do bote.
```

<a id="blocker"></a>
## `blocker`

```
Aliado na frente: CONTORNA, nao para (2026-08-29). Parar de vez era o que
produzia a fila indiana congelada — e o usuario apontou o outro lado do
mesmo problema: "ela nao e inteligente o bastante pra andar pro lado pra
dar espaco pra outra vir bater junto". Escorregando pro lado enquanto
avanca devagar, ela sai do caminho sozinha e abre vaga na linha de frente
pro proximo, sem ninguem precisar morrer primeiro.
```

<a id="limit"></a>
## `limit`

```
Formacao (ver SLOT_STANDOFF): alcance e especial nao ultrapassam a propria
linha de frente. Fica DEPOIS do desvio de proposito — a tropa continua
podendo escorregar de lado pra achar angulo de tiro, ela so nao ganha
terreno alem do limite.
Durante a investida a formação não segura: o tranco é justamente passar
à frente da própria linha pelo buraco que a vitória abriu.
```

<a id="bloco-29"></a>
## `bloco-29`

```
Dano no nucleo AGORA CONTA O NIVEL (2026-08-29). Era 1 por corpo, sempre —
e com uma tropa por torre por batida (ver TOWER_REINFORCEMENT_LEVELS) isso
multiplicaria por 5 a duracao de toda partida, so porque chegam menos
corpos. Um nivel 3 vale 3 no nucleo pela mesma razao que vale ~3 no campo
(ver TROOP_LEVEL_STATS): ele SUBSTITUI os corpos que a leva antiga trazia,
nao e um bonus em cima deles.
Reforço que nasceu FORA do tabuleiro pra entrar marchando (ver
TOWER_REINFORCEMENT_FORMATION_LEAD_CELLS em tower_system.gd): a formação
nasce 1+ grid atrás da própria borda. Enquanto essa tropa ainda não
cruzou a borda pela PRIMEIRA vez, um x fora de [0, COLS] é só ela
terminando de entrar — não é acerto de núcleo (sem esta guarda, um
azul nascendo em x = -1 debitava o próprio núcleo no mesmo frame).
```

<a id="core-damage"></a>
## `core_damage`

```
Dano de núcleo por corpo (2026-08-30). Tropa normal vale o próprio
nível: 1/2/3 -> 1/2/3. A tropa "especial" (ver ts._troop_slot_of_type)
é o esforço concentrado da partida — Interromper, células, chegar até
a base — então ela vale nível + 2: especial 1/2/3 -> 3/4/5 (queixa do
usuário: chegar lá com o especial nível 3 e tirar só 1 de 30 não
compensava).

A tropa da FORJA continua valendo 1 por corpo, sem contar nível
(pedido do usuário 2026-08-29 — o bônus da forja é vantagem de lane,
não de dano de núcleo).
```

<a id="scoring-blue"></a>
## `scoring_blue`

```
2026-09-01: a checagem passou a olhar o TIME. Antes era só "x >= COLS
é azul chegando, x < -inset é vermelho chegando" — verdade enquanto
toda tropa nascia numa borda e andava pra outra. Na FAIXA DE VIRADA a
linha de chegada é o PORTAL inimigo (ver _score_goal_x), e o reforço
vermelho da faixa NASCE em cima da coluna COLS-1: sem olhar o time,
ele "chegava" no próprio núcleo no frame em que nascia.
```

<a id="bloco-32"></a>
## `bloco-32`

```
O TUTORIAL nunca acaba em vitória/derrota: o vermelho está posando pro
roteiro, não jogando, então uma tropa azul solta derrubaria o núcleo dele
no meio da lição e jogaria a tela de fim de partida por cima da faixa.
Os núcleos continuam levando dano na conta (a barra mexe, o feedback é
real) — só o fim da partida é que não dispara.
```

<a id="bloco-33"></a>
## `bloco-33`

```
O painel NÃO sobe mais no mesmo frame do golpe (2026-09-04, pedido do
usuário: o pulso de dano do núcleo existia desde 2026-08-26 e ele
nunca tinha visto acontecer — a tela de fim cobria tudo antes do
primeiro quadro). Ver scripts/match/core_death_sequence.gd.
```
