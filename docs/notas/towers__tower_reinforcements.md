# Notas de `scripts/towers/tower_reinforcements.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_reinforcements.gd — pedaço de tower_system.gd (quebra de 2026-09-09):
a LEVA. Quantos corpos cada torre despeja por batida e de que nível
(TOWER_PULSE_BATCH / RANGE_TOWER_PULSE_BATCH / FORGE_PULSE_BATCH), a ordem
de formação por arquétipo,
os atrasos que desencostam irmãs e torres, e o `_spawn_tower_reinforcements`
que põe tudo isso no campo.

As tabelas de tuning e o histórico de cada mudança de ritmo vieram junto —
é aqui que se mexe quando a queixa é "meu nível 3 não produz" ou "o campo
está entupido".
```

<a id="enviar-nao-segura-a-leva"></a>
## `enviar-nao-segura-a-leva`

```
Até 2026-09-18 este laço pulava a torre inteira (`continue`) enquanto
TowerMarch.away(cell) fosse true — ou seja, do momento em que o ritual
ENVIAR fechava até a sombra terminar de marchar, a torre não soltava NENHUM
reforço normal naquela virada. A ideia original era "ela É a leva".

Pedido do usuário (2026-09-18), depois de mandar uma PORRADA nível 3 pra
lane e ver ela ir sozinha: "do jeito que tá, se eu faço uma torre nv3 e
envio ela pra lane... ela vai sozinha... tinha que vir a galera toda".
Ou seja: ENVIAR é a torre virando UMA tropa extra que marcha e ataca, não
uma pausa na produção normal dela. Removido o `continue` — a torre de
saída/rising/marchando conta como qualquer outra torre de pé pra este
laço, e solta a guarnição normal dela na mesma virada, em paralelo com a
sombra que já está indo embora.

Nada mudou do lado do TowerMarch: KEY_CELL continua marcando a sombra como
"não é reforço normal" (TroopBandDodge/TroopCombat pulam ela do mesmo
jeito), e a torre ainda desaparece pra sempre quando a sombra morre/pontua
— só a produção normal dela voltou a rodar até esse instante.
```

<a id="tower-pulse-batch"></a>
## `TOWER_PULSE_BATCH`

```
Quantos reforços, e de QUE nível, cada torre manda por batida (pedido do
usuário 2026-08-24). Era 1 tropa por torre por batida, sempre, com o
nível da torre mexendo só no sprite — por isso construir 3 torres nível 1
era estritamente melhor que evoluir uma até o 3: mesmo preço, TRÊS vezes
mais exército. Agora evoluir engrossa a leva:
  nível 1 -> 1 tropa nível 1
  nível 2 -> 2 tropas nível 1 + 1 nível 2
  nível 3 -> 2 nível 1 + 2 nível 2 + 1 nível 3
Os níveis 2/3 não são só "mais corpos": cada um tem mais vida e mais
ataque (ver TROOP_LEVEL_STATS em troop_registry.gd) e marcha em pelotão
separado (ver TroopCombat._can_join_groups), então o jogador VÊ os três
pelotões saindo da torre evoluída.
TESTE 2026-08-29 (ideia do usuario): UMA tropa por torre por batida, sempre.
O nivel da torre vira o nivel DA tropa, nao a quantidade delas.

Era {1:[1], 2:[1,1,2], 3:[1,1,2,2,3]} — uma torre nivel 3 despejava 5 corpos
por batida, e com 4 torres dava uns 20 por jogador por batida. O campo vivia
lotado, e campo lotado nao tem flanco: tem so frente. Nenhuma IA de
flanqueamento resolveria isso, porque nao havia por onde passar. Cortar o
spawn vem ANTES do alvo inteligente, nao depois.

O que se espera ver: caminho aberto, cada soldado seguivel com o olho, e os
buffs percentuais finalmente legiveis num corpo de cada vez.
O que se espera SENTIR de ruim (e ja e esperado, nao e bug): a partida ficando
longa demais, porque o nucleo leva 1 de dano por CORPO que chega — com 5x
menos corpos, 5x mais tempo. Se aparecer, a correcao e o dano no nucleo passar
a contar o nivel da tropa, nao o teto de spawn voltar.

Voltar atras e so restaurar as tres linhas antigas acima.
O QUE SAI POR BATIDA, por nivel da torre.

ATUALIZAÇÃO 2026-09-14 (pedido do usuário): quando há duas lanes disponíveis,
a torre de alcance despeja 2 corpos por batida, um em cada lane, ambos no
nível da torre. No campo largo, isso vira uma lane lógica com duas faixas.

REESCRITO 2026-09-08 (pedido do usuario: "esta bem estranho upar as torres e
ficar sem gerar"). A ONDA ACUMULADA MORREU. Entre 2026-08-29 e hoje a torre
juntava `nivel` batidas antes de despejar — nivel 2 so cuspia de 2 em 2,
nivel 3 de 3 em 3 — o que dava vazao media identica nos tres niveis mas
fazia o upgrade PARECER uma punicao: voce pagava 45 de ouro e a torre ficava
MUDA nas duas batidas seguintes. Ninguem le "vazao media"; todo mundo le "a
minha torre parou de produzir".

Regra nova, uma linha so: TODA torre despeja TODA batida, UM corpo, no
PROPRIO nivel dela. O upgrade deixa de mexer na quantidade e passa a mexer
so na QUALIDADE do corpo (ver TROOP_LEVEL_STATS: hp x1/x2/x3, ataque
+0/+3/+6) — que e a leitura que o jogador ja esperava do botao de evoluir.

Efeito colateral esperado e desejado (o usuario: "pode ate melhorar e fazer
com que as tropas passem e acertem logo o nucleo"): a producao TOTAL do
campo cai de ~3 corpos por batida de uma torre nv3 pra 1, entao a frente
para de entupir e o dano no nucleo (`corpos x nivel`, ver
TroopMovement._move_troops) sobe por corpo em vez de por multidao.

Nivel 4 e o unico com dois corpos, e so a torre neutra chega la (ver
game.NEUTRAL_TOWER_EVOLVE_BEATS) — ver FORGE_PULSE_BATCH abaixo, que hoje
carrega os mesmos numeros.
```

<a id="forge-pulse-batch"></a>
## `FORGE_PULSE_BATCH`

```
A FORJA segue a MESMA regra das torres desde 2026-09-08 (a tabela do usuário
ia até o nível 4, e só a Forja chega lá — ver NEUTRAL_TOWER_MAX_LEVEL):
  nv1 -> 1x Ossos nv1, todo turno
  nv2 -> 1x Ossos nv2, todo turno
  nv3 -> 1x Ossos nv3, todo turno
  nv4 -> 2x Ossos nv3, todo turno

ATENÇÃO AO REVERTER: ela era uma leva REDUZIDA de propósito (metade dos
corpos de uma torre normal no nv2/nv3), pra "segurar a Forja virar vantagem
sem virar produção de exército grátis obrigatória". Com a regra unificada
essa redução SUMIU — a Forja nv1-3 produz igual a qualquer torre do jogador,
e só o nv4 a destaca. Se ela ficar obrigatória demais em teste, é aqui que
se corta (ex.: voltar o nv2 pra [] em batida ímpar), não no pulso geral.
Números antigos, se precisar: {1:[1], 2:[2], 3:[3,2], 4:[3,3,3]} com a
cadência acumulada de "a cada N turnos".
```

<a id="tower-reinforcement-level-delay"></a>
## `TOWER_REINFORCEMENT_LEVEL_DELAY`

```
Respiro entre um pelotão e o do nível seguinte. Deixou de ser um passo
único multiplicado pelo nível (era 0.8 * (nivel-1), ou seja 0/0.8/1.6) e
virou uma tabela por nível em 2026-08-25: o usuário estava lendo o pelotão
nível 3 como "duas tropas" porque ele saía encavalado no rasto do nível 2.
O nível 3 agora espera bem mais que o dobro do 2 — ele é o pelotão único
da leva e precisa sair sozinho na tela pra ser reconhecido como tal.

Aqui a separação é de TEMPO, não de distância: com TROOP_SPEED = 0.68
célula/s, 0.8s abre só ~0.54 célula entre os pelotões — abaixo de
TROOP_JOIN_RANGE (1.15) — e os 2.6s do nível 3 abrem ~1.2 célula cheia,
que é o que faz ele sair destacado. Eles continuam sem se fundir porque o
que impede a fusão é o NÍVEL diferente (ver TroopCombat._can_join_groups),
não a distância; o tempo aqui é só legibilidade de saída.
```

<a id="tower-reinforcement-sibling-stagger"></a>
## `TOWER_REINFORCEMENT_SIBLING_STAGGER`

```
A tabela acima atrasa por NÍVEL, e só. Isso deixava dois buracos que o
usuário viu em 2026-08-26 ("os spawn estão acontecendo muito estacados"):

1) Uma torre nível 3 solta [1, 1, 2, 2, 3] (ver TOWER_REINFORCEMENT_LEVELS).
   As DUAS de nível 1 pegam o mesmo 0.0 e nascem no mesmíssimo instante, no
   mesmíssimo ponto da borda — um sprite exatamente por cima do outro.
   IRMA_STAGGER separa quem divide o nível.
2) TODA torre do mesmo dono nasce no MESMO spawn_x (a borda do lado dela) e,
   se caírem na mesma lane, todas despejam junto na mesma batida.
   TORRE_STAGGER dá a vez a cada torre.

Os dois valores são pequenos de propósito: com TROOP_SPEED = 0.68 célula/s,
0.45s abre ~0.31 célula. Isso desencosta os sprites mas fica MUITO abaixo de
TROOP_JOIN_RANGE (1.15), então irmãs do mesmo nível continuam se fundindo
num pelotão só, que é o comportamento de sempre — o atraso aqui é só pra
elas serem vistas nascendo, não pra separar de verdade.
```

<a id="tower-reinforcement-slot-order"></a>
## `TOWER_REINFORCEMENT_SLOT_ORDER`

```
LINHA DE FORMAÇÃO (2026-08-29, pedido do usuário). Antes a ordem de saída
era a ordem em que as torres aparecem em game.towers — na prática, a ordem
em que foram construídas. Dava a cena que ele reclamou: o ELITE nascia
primeiro e ficava parado na borda esperando o PORRADA, que só saía depois.
Agora quem manda é o ARQUÉTIPO, e a leva sai como uma formação de combate:
o porrada (a carne) abre caminho, o elite entra meio grid atrás, depois o
alcance, e a especial fecha a fila. Assim a linha de frente já está formada
quando encosta no inimigo, em vez de cada corpo chegar solto.

A separação é ESPACIAL, não temporal (2026-08-29, 2ª passada): cada rank
nasce `rank * SLOT_GAP_CELLS` grids ATRÁS da borda, e a formação inteira
ainda leva um `FORMATION_LEAD_CELLS` de recuo pra caber fora do tabuleiro e
entrar marchando. O atraso por tempo (o antigo _slot_march_delay) fazia
todo mundo nascer no MESMO x e só "parecer" enfileirado enquanto a marcha
os espalhava — no primeiro contato a formação já tinha se desmanchado.
```

<a id="tower-reinforcement-formation-lead-cells"></a>
## `TOWER_REINFORCEMENT_FORMATION_LEAD_CELLS`

```
Quanto a FRENTE da formação (o melee_base, rank 0) já nasce recuada pra fora
da própria borda — a tropa entra caminhando de fora pra dentro em vez de
"aparecer" na linha. 1 grid inteiro (pedido do usuário: "nascer 1 grid
antes do que já está nascendo"). Os ranks de trás somam o SLOT_GAP em cima
disto, então a especial (rank 3) nasce a 2.5 grids da borda.
```

<a id="tower-pulse"></a>
## `tower_pulse`

```
A torre ESPECIAL fica de fora da leva acima de propósito: ela já tem teto
de 1 unidade viva por lane (ver _spawn_tower_reinforcements — o usuário
cortou isso em 2026-08-22 porque a especial empilhando no mapa "virava
circo"). Multiplicar por 5 desfaria justamente aquilo. Ela continua
mandando UMA por batida, mas essa uma sobe de nível junto com a torre —
que é o que faz evoluir a especial valer a pena.
ONDA EM VEZ DE GOTEJAMENTO (2026-08-29) — REVERTIDO EM 2026-09-08. O bloco
abaixo fica como REGISTRO do que a onda acumulada tentava resolver; a
mecanica em si nao existe mais (ver TOWER_PULSE_BATCH e o gate removido em
_tower_reinforcement_levels). Hoje: 1 corpo por torre POR BATIDA, no nivel
da torre, sem acumular nada.

O que derrubou a onda: ela custava exatamente a leitura que o jogador tem do
botao de evoluir. "Vazao media identica" e verdade na planilha e mentira na
tela — quem sobe a torre pro nivel 3 ve ela ficar CALADA duas batidas, e le
isso como "gastei 45 de ouro e quebrei minha torre". Custo de leitura maior
que o ganho de ritmo.

O texto original, preservado:
  Quantas batidas cada torre junta antes de despejar, e quantos corpos saem
  no despejo: os dois sao o NIVEL dela.
    nivel 1 -> 1 corpo, toda batida (nada muda)
    nivel 2 -> 2 corpos de nivel 2, a cada 2 batidas
    nivel 3 -> 3 corpos de nivel 3, a cada 3 batidas
  A vazao media e IDENTICA a de antes (1 corpo por batida). O que muda e a
  forma: o campo passa a respirar — calmo, calmo, INVESTIDA.

FICA DE PE o diagnostico que a motivou, e ele volta a valer agora: uma
unidade SOZINHA nao fura linha nenhuma. Se depois deste teste a frente
empacar no meio de novo, a resposta NAO e ressuscitar a onda — e dar VERBO
pra tropa (ver a conversa de 2026-09-08 sobre tropa base com zero
habilidade), ou mexer no dano ao nucleo.

Por que isso existe: o usuario reportou duas coisas que sao o mesmo problema.
(1) "ficou um pouco monotono" — gotejar 1 corpo por batida pra sempre e um
metronomo, e metronomo nao tem ritmo. (2) "meu nivel 3 nunca passa do meio" —
uma unidade SOZINHA nao fura linha nenhuma, por mais forte que seja: ela chega
sozinha, luta sem cura nenhuma e morre de desgaste depois de vencer todos os
duelos. Furar exige SUPERIORIDADE NUMERICA LOCAL, e o gotejamento dava
exatamente o mesmo pinga-pinga pros dois lados.

A leva antiga ([1,1,2,2,3]) criava investida por acidente. Cortar o spawn
tirou a multidao E a investida junto — isto devolve so a segunda.

Bonus: 3 corpos chegando juntos tambem DILUEM o fogo das torres, que so
acertam um alvo por vez. Sozinho, o elite comia tudo.
SEM USO desde 2026-09-08 (ver o gate removido em _tower_reinforcement_levels).
Guardava, por celula de torre, quantas batidas ela ja tinha juntado sem
despejar. Fica declarado porque o snapshot do online e os comentarios de
economy_tuning.gd apontam pro nome; nada escreve nele hoje.
```

<a id="bloco-9"></a>
## `bloco-9`

```
A FORJA (2026-09-01, pedido do usuário: "tirar essa trava, deixe
spawnando fluido"): voltou a soltar a leva (reduzida, ver
FORGE_PULSE_BATCH) todo pulso, igual às torres normais — sem esperar a
leva anterior morrer inteira. `_forge_troops_alive` fica sem uso aqui
(era só o freio que este gate aplicava).
```

<a id="bloco-10"></a>
## `bloco-10`

```
A ESPECIAL: 1 corpo do proprio nivel, toda batida. Desde 2026-09-08 isso e
exatamente o que TOWER_PULSE_BATCH ja diz pros niveis 1-3, entao este
atalho virou redundante — fica porque a especial tambem tem teto de 1 viva
por lane e este `return` deixa explicito que ela nunca participou da onda
acumulada que existia aqui.
```

<a id="bloco-11"></a>
## `bloco-11`

```
Nota: este registro histórico foi supersedido em 2026-09-14. Hoje a torre
de alcance usa `RANGE_TOWER_PULSE_BATCH` e, quando há duas lanes disponíveis,
produz 2 corpos por batida — 1 em cada lane. No campo largo, isso é 1 em cada
faixa da lane lógica.

O GATE DE ACUMULACAO MORREU EM 2026-09-08 (ver TOWER_PULSE_BATCH). Aqui a
torre juntava `nivel` batidas caladas antes de despejar; era o que fazia
evoluir uma torre parecer que a desligava. Agora toda torre despeja toda
batida e a tabela sozinha decide o que sai.
A leva do ALCANCE foi DOBRADA entre 2026-09-01 e 2026-09-06 (`batch +=
batch.duplicate()`, pra compensar o footprint 2x2 contra o 1x2 das
melee). REVERTIDO pelo usuário: em toda partida ele via "uma formação em
arco de tropas de alcance, muitas". Dois problemas de uma vez —
  1) quebrava a regra que sustenta o resto do balanço (1 corpo por torre
     por batida em média, ver TOWER_PULSE_BATCH; foi ela que obrigou o
     corte de 50% no dano de torre, ver TowerDamageTuning);
  2) piorava justamente o que ele estava tentando resolver — mais corpos
     no meio da lane é mais massa parada, e a frente EMPACA mais.
O footprint de 2x2 já se paga no alcance de 4 grids, o maior do jogo
(TOWER_RANGE_CELLS): não precisa pagar duas vezes.
```

<a id="slot-formation-setback"></a>
## `_slot_formation_setback`

```
Quantos grids atrás da própria borda este arquétipo nasce (ver
TOWER_REINFORCEMENT_SLOT_ORDER): o recuo fixo da formação inteira mais meio
grid por posto. O melee_base (rank 0) já nasce 1 grid fora; a especial
(rank 3) nasce 2.5 grids fora. Todo mundo entra marchando pra dentro.
```

<a id="forge-bonus-cell"></a>
## `forge_bonus_cell`

```
2026-08-29: o "+1 nível" era em TODA torre do dono — virava exército inteiro
um tier acima, ridículo. Agora é UMA torre só: a do dono mais PERTO da
Forja (a "guarnição" que ela municia). Empate de distância -> a primeira que
aparecer em game.towers, estável entre turnos.
```

<a id="towers-done"></a>
## `towers_done`

```
Quantas torres DESTE dono já despejaram nesta batida — vira o
TOWER_REINFORCEMENT_TOWER_STAGGER de quem vem depois. Contado só para
torre que realmente nasceu alguém (os `continue` acima do incremento
pulam a torre desligada / a especial sem vaga), senão uma torre muda no
meio da lista abriria um buraco de tempo à toa.
```

<a id="banner-historico"></a>
## `banner` (HISTORICO)

```
HISTORICO — bloco APAGADO de _spawn_tower_reinforcements em 2026-09-18,
junto com TowerVariantEffects.banner_bonus / apply_banner.

O que era (2026-09-02): enquanto um estandarte DESTE dono estivesse vivo
em campo, todo reforco que nascesse depois vinha 25% mais forte — inclusive
reforco de torre sem variante nenhuma, por isso o bloco ficava FORA do
`if not variant_mods.is_empty()`.

Por que saiu: a varredura procurava a variante "estandarte", que nao existe
mais no catalogo (virou PORTALANTE e depois foi apagada). O bonus nunca
saia — mas a varredura de `game.troops` rodava assim mesmo, uma vez POR
TORRE a cada batida. Ver docs/notas/towers__tower_variant_effects.md
#banner-bonus-historico pro texto completo e pra como refazer isso caso a
aura volte (carimbo no nascimento ou contador por time, nunca varredura).
```

<a id="setback"></a>
## `setback`

```
A leva de cada torre nasce FORA da borda do próprio lado; quando há duas lanes,
a torre de alcance produz dois corpos por batida, um em cada lane. Cada corpo
nasce FORA da borda do próprio lado (não na coluna da torre — spawnar em cell.x fazia a tropa nascer
no meio do tabuleiro) e entra marchando. Quão fora depende do
arquétipo (ver _slot_formation_setback): o melee_base abre a formação
1 grid fora, cada rank de trás soma meio grid. Assim a fila de combate
— porrada na frente, elite, alcance, especial — já nasce montada, em
vez de sair todo mundo do mesmo x e só parecer enfileirado.
O nível da torre vira o nível visual do reforço (ver game.TROOP_TYPE_BODY_SCENES).
```

<a id="bloco-17"></a>
## `bloco-17`

```
Máx 1 especial vivo POR LANE (não "2 no total") — pedido do
usuário 2026-08-22: a torre especial nascia reforço toda batida
igual as outras, empilhando vários especiais no mapa (virava
"circo"). Se a lane de sempre já tem um especial deste dono vivo,
procura a primeira OUTRA lane do PRÓPRIO pool (2026-08-24: uma torre
da zona de baixo no mapa de 2 lanes só tem o rodapé, então ela
simplesmente pula — não "vaza" o especial pra rota central); se
nenhuma lane do pool tiver vaga, pula o nascimento desta batida (a
torre não "perde" a batida — é só reforço até um especial anterior
morrer e abrir vaga de novo).
```

<a id="level-delay"></a>
## `level_delay`

```
Espaço entre PELOTÕES, não entre corpos: as duas tropas de um
mesmo nível saem juntas (e se fundem num pelotão só, ver
TroopCombat._can_join_groups), e é o NÍVEL que atrasa. Ver
TOWER_REINFORCEMENT_LEVEL_DELAY.
O atraso por nivel existia pra separar os pelotoes DENTRO da leva (ver
TOWER_REINFORCEMENT_LEVEL_DELAY). Com uma tropa so por torre nao ha nada
a separar — e aplicar mesmo assim viraria castigo: a torre nivel 3
cuspiria 2.6s DEPOIS da nivel 1, ou seja evoluir atrasaria seu exercito.
So vale quando a leva tem mais de um corpo.
```

<a id="sibling-index"></a>
## `sibling_index`

```
Sem atraso por nivel nas ondas. Aquele atraso existia pra separar pelotoes
de niveis diferentes DENTRO de uma leva; numa ponta de lanca ele faria o
oposto do que se quer — jogaria o elite 2.6s atras dos escoltas e desfaria
a superioridade numerica local, que e a razao inteira da onda existir. Quem
desencosta os sprites e o TOWER_REINFORCEMENT_SIBLING_STAGGER abaixo.
```

<a id="stagger"></a>
## `stagger`

```
A separação entre arquétipos agora é ESPACIAL (ver spawn_x /
_slot_formation_setback): cada rank nasce mais recuado, não mais
tarde. O stagger aqui só desencosta irmãs do mesmo tipo/nível e
torres do mesmo dono entre si, no mesmo instante de nascimento.
```

<a id="north-zone"></a>
## `north_zone`

```
Banda fixa por torre (2026-08-27, pedido do usuário: duas torres
nível 1 na MESMA lane nascendo "encavaladas" — o sorteio de altura
de _make_troop às vezes dava quase a mesma altura pras duas, e a
separação só empurrava DEPOIS de já terem nascido grudadas).
towers_done[owner] é a ORDEM desta torre entre as do mesmo dono
nesta batida: a 1ª nasce perto do topo da faixa, a 2ª perto do
fundo, a 3ª volta pro topo (alternando) — nunca competem pela
mesma altura de saída. Só vale na lane larga; fora dela
_make_troop ignora o hint.
Altura de entrada no campo unico. A zona NORTE despeja na parte de cima
do campo e a SUL na de baixo — e o que sobrou do antigo "esta torre
alimenta qual lane": onde voce constroi ainda decide de onde seu exercito
entra, so que agora e um degrade em vez de duas rotas separadas.
O passinho por ordem de torre (towers_done) mantem duas torres da MESMA
zona nascendo em alturas diferentes, que era o motivo original desta
variavel (2026-08-27, "encavalado mesmo com apenas duas torres nivel 1").
```

<a id="spawn-level"></a>
## `spawn_level`

```
Controle da FORJA nível 2+ (ver _forge_reinforcement_bonus_team):
UMA torre do dono (a mais perto da Forja, forge_bonus_cell) solta o
reforço um nível acima (teto 3). Era em todas — virava exército
inteiro um tier acima (pedido do usuário 2026-08-29).
```

<a id="bloco-23"></a>
## `bloco-23`

```
Cada entrada pendente leva a célula da torre que a criou. Ao nascer, a fila
revalida essa torre: se ela foi removida, mudou de dono ou está profanada, o
reforço é descartado. Não existe mais uma contagem agregada para outra lane
ecoar; a lane é escolhida aqui, a partir da zona e da fileira da própria
torre.
```

<a id="tower-pulse-tuning"></a>
## `PULSE_TUNING` — a leva voltou a engrossar por nível (2026-09-16)

```
As três tabelas (TOWER_PULSE_BATCH / RANGE_TOWER_PULSE_BATCH /
FORGE_PULSE_BATCH) viraram campos de res://tuning/tower_pulse_tuning.tres
(TowerPulseTuning), editáveis no Inspector. O que mudou de número:

  melee  n1 [1]   n2 [1,1,2]   n3 [1,1,1,2,2,3]   (era 1 corpo do nível N)
  forja  igual à melee
  alcance n1 [1]  n2 [1,2]     n3 [1,2,3]  — x2 porque ela ESPELHA na outra
          faixa (second_band): 2 / 4 / 6 corpos, paridade de massa com a melee
  especial 1 corpo do próprio nível (não mudou)

POR QUE VOLTOU (palavras do usuário, depois de jogar o combate até a última
tropa): "o jogo está calmo agora, eu gosto disso, mas está calmo demais...
acho que agora podemos voltar o spawn frenético que era antes — eu tive que
nerfar o spawn por causa de FPS e muita coisa na tela... isso é pra dar peso
às torres nível 3 pra forçar o mind game de feint."

POR QUE É SEGURO AGORA: o corte de 2026-08-29 (ver TOWER_PULSE_BATCH acima)
existiu porque a tropa ACUMULAVA — 7s de combate não davam pra ninguém morrer
e a frente virava estoque. Com o combate durando até o campo limpar
(docs/notas/match__combat_phase.md), 6 corpos de uma n3 são um PICO da virada,
não um saldo que cresce. A auditoria de FPS de 2026-09-16 (~40 FPS com 80
tropas) cobre o pico de um lado inteiro nível 3.

O QUE VIGIAR: o dano de torre foi cortado 50% em cima da regra "1 corpo por
torre por batida" (TowerDamageTuning) — com 3-6x mais corpos, a torre pode
ter ficado fraca demais pra segurar a travessia. Se a tropa vencedora
atravessar as torres sem sentir, é ali que se mexe, não na leva.

level_delay ficou como knob (0/0/0, ver #sibling-index): a briga de
2026-08-25 ("o n3 tem que sair sozinho pra ser lido") x 2026-09-14 ("a ponta
de lança não pode atrasar o elite") agora se resolve no Inspector.
```

<a id="leva-no-mesmo-grid"></a>
## `leva-no-mesmo-grid`

Pedido do usuário (2026-09-28), gostou da skill CHAMADO do Zarak: "quero que o spawn da tropa
nasça no mesmo grid onde a bola de fogo caiu; arrume a posição das tropas caso tenha 3 (nível
3); a de alcance tem que ter DUAS bolas de fogo, pq ela spawna nas duas lanes".

Duas peças novas, as duas OPCIONAIS (parâmetro default vazio, ninguém mais chama isto):

- `_reinforcement_landing_spots(cell)`: função PURA que devolve onde a leva desta torre
  aterrissaria — 1 ponto (coluna + faixa) pro slot normal, 2 pro ALCANCE (repete a MESMA
  lógica do espelhamento norte/sul que o `if slot == "alcance"` já fazia, só sem o contador
  mutável `tower_grid_spawn_count` — não precisa: quem chama isto decide o ponto e depois FORÇA
  o spawn real a usar o mesmo, então não existe alternância pra rastrear numa chamada só).
- `_spawn_tower_reinforcements(only_cells, cluster_at)`: `cluster_at` é `{cell: [pontos]}`. Com
  um cell presente, a fileira `spawn_band`/`spawn_x` da PRIMÁRIA (e da segunda, se ALCANCE) usa
  o(s) ponto(s) direto, com um leque pequeno e CENTRADO (`CALL_CLUSTER_GAP_CELLS = 0.4`,
  `cluster_total = reinforcement_levels.size()` já com JUNTAR/GÊMEOS/golpe da FeintHardening
  somados) em vez da fila longa presa na borda (`setback` + `SAME_GRID_SPAWN_GAP_CELLS = 0.8`
  crescendo pra fora). Assim 3 corpos (nível 3) saem em -0.4/0/+0.4 células ao redor do impacto,
  não espalhados numa fila. `tower_grid_spawn_count[cell]` (a alternância dos 2 grids do slot
  normal) NÃO conta quando clustering — a bola extra do CHAMADO não deveria empurrar a
  alternância das PRÓXIMAS viradas normais dessa torre.

Quem usa isto: `hero_skill_call.gd::_release/_land_bolts`. Chama
`_reinforcement_landing_spots(cell)` pra saber pra onde mandar a(s) bola(s) de fogo, guarda os
mesmos pontos em `_bolts`, e quando a bola cai passa ELES DE VOLTA como `cluster_at` — os dois
lados (visual da bola e posição real da tropa) nunca desalinham porque é a mesma conta chamada
duas vezes, não duas contas parecidas.

## Chamado por nível — 2026-10-01

`call_options` opcional preserva os demais chamadores. `skill=true` e
`max_level` filtram a leva antes de `top_only`, evitam bônus individuais
guardados e limitam nível após a Forja. Gêmeos só dobra a skill na leva
completa (nv4), para os primeiros degraus continuarem sendo uma tropa.

## Consulta de mina — 2026-10-02

`_tower_reinforcement_levels` retorna `[]` no slot mina. O emissor já pulava
minas; agora as consultas usadas pela IA e pelo Chamado também descrevem a
regra corretamente, sem atribuir o batch melee à renda.
