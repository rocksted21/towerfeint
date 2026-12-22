# Notas de `scripts/net/net_vfx_replay.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
net_vfx_replay.gd — reproduz no CLIENTE os efeitos passageiros que o HOST
registrou desde o retrato anterior (ver net_match.record_projectile /
record_cone / o campo "vfx" do retrato). O cliente não simula combate
nenhum, então sem isto ele nunca vê tiro, sopro nem estouro — só as tropas
perdendo vida do nada.

Cada evento diz o MÍNIMO pro cliente recriar o efeito com a MESMA cena que
o host usou (a arte bate sempre); o que não viaja é a física/curva, porque
o dano já foi resolvido no host e aqui é puramente visual.

Tipos de evento ("k"):
  "proj" — corpo que VIAJA de um ponto a outro (flecha, lança, pedregulho,
           feixe...). O cliente instancia e faz viajar em linha reta; a
           curva original (bumerangue, kamehameha) vira reta.
  "chrg" — efeito de CARGA com duas fases e estado: nasce, fica carregando
           por um tempo, e depois alguém manda ele estourar (o olho do
           Beholder puxando energia até o kamehameha sair, ver
           infernal_tower._vampire_beholder_start_cast/_release). Precisa
           de identidade (a célula da torre) porque o "estoura agora" chega
           num evento SEPARADO, retratos depois. Se esse segundo evento se
           perder, a própria cena se apaga sozinha (ver
           beholder_charge_effect._safety_free) — nada fica preso na tela.
  "shot" — bala RETA E SEM ALVO: nasce num ponto, segue num RUMO na
           velocidade da própria cena e some ao sair da tela (a bala do
           canhão do túmulo, ver net_match.record_straight_shot). Não é
           "proj": aquele viaja de A até B num tempo fixo, e esta bala não
           tem B — desde 2026-09-07 ela não tem alcance.
  "vcan" — o canhão do túmulo girou e tocou a animação de tiro. Como o
           "lash", não instancia nada: a torre do cliente é a mesma cena,
           só se repete o ângulo e a animação (ver record_cannon_aim).
  "cone" — efeito que NASCE num ponto APONTADO pra outro e não viaja: o
           corpo fica parado e quem "viaja" são as partículas dele (sopro
           de dragão do Diabrete, ver infernal_tower._infernal_imp_fire).
           Reproduzir isso como "proj" estaria errado nos dois sentidos —
           o nó não anda, e o que importa é a ROTAÇÃO (a mira), que o
           evento ponto-a-ponto não carregava. Era por isso que o sopro
           do Diabrete não tinha como aparecer no cliente de jeito nenhum
           (relatado pelo usuário 2026-09-03): não existia evento capaz
           de descrevê-lo.
  "ufx"  — efeito DECORATIVO de tiro único que nasce PARADO numa posição
           (sem mirar, sem viajar) — a folha de efeitos das 4 receitas de
           ULTIMATE DE HERÓI (ver net_match.record_ultimate_fx / o
           cabeçalho de hero_ultimate_fx.gd): ground slam, weapon impact,
           pilares de fogo, respingo de ácido, ondas com direção, anéis de
           choque recoloridos. Reusa HeroUltimateFx.spawn/spawn_ex pra não
           duplicar a lógica de instanciar — o replay É a mesma função que
           o host chama, só que ela nunca re-registra fora do host.
  "utrv" — corpo que nasce num ponto e VIAJA até outro antes de sumir —
           meteoro do Infernal, caixão do Vampiro, bomba de ácido do Slime
           (ver net_match.record_ultimate_travel). Puramente decorativo:
           sem callback de pouso — alguns desses corpos são nós de
           GAMEPLAY de verdade no host (o caixão bate sozinho por conta
           própria depois de pousar); replicar isso rodaria simulação no
           cliente. O estouro do pouso em si, quando existe, chega como um
           evento "ufx" separado (gravado no callback real do host).

Separado de net_match.gd de propósito (regra do projeto: código novo em
módulo próprio, não inchando o arquivo principal) — cada tipo novo de
efeito entra aqui, não lá.

INSTÂNCIA, não estático: o tipo "chrg" precisa lembrar qual nó pertence a
qual torre entre um retrato e outro. Uma instância por partida (ver
NetMatch._vfx_replay) garante que essa memória morre junto com a partida,
sem sobrar nó de uma partida anterior apontando pra árvore antiga.
```

<a id="war-echo"></a>
## Eco de Guerra — 2026-10-03

`wecho` reconstrói o corpo holográfico com a mesma cena e a mesma apresentação
do host. `NetMatch.record_war_echo` envia uma receita explícita com tipo, time,
lane, posição, nível, faixa, direção, velocidade de animação e apenas as cargas
numéricas de Fúria. Os atrasos de conjuração e permanência também viajam.
Não envia nós visuais, alvos, caches ou callbacks, e não cria uma tropa na lista
da partida. O replay chama `_spawn_eco_guerra_hologram` sem callback de ataque;
o cliente só apresenta a animação. Dano e habilidades continuam no host, e os
projéteis são reproduzidos pelos seus próprios eventos.

O evento usa a fila de VFX já confirmada pelo fluxo de retratos; não abre um
canal novo. O corpo projetado é informação pública da luta e pode aparecer no
retrato de espectador sem redação adicional. O registro no VFX deve ocorrer
somente quando `net_match.is_host()` para o replay não regravar o evento.

<a id="beholder-skills"></a>
## Skills do Beholder — 2026-10-03

`bskill` reproduz `beam` e `eye` do Beholder tanto para a tropa real quanto para
o Eco de Guerra. Antes esses nós eram instanciados diretamente na simulação e
não chegavam ao cliente. O evento envia apenas skill, origem e destino; o olho
também envia duração e número de piscadas. A lista de scripts é fixa no replay,
sem caminho recebido da rede.

O feixe usa `fire(length)` e a mesma rotação do host, mas seu sinal `landed`
não recebe callback de dano. O olho repete o tween de viagem e agenda piscadas
nos mesmos intervalos. `_blink_beholder_eye_visual` cria apenas a pálpebra e o
estouro; não chama o resolvedor de impacto do host, não consulta tropas e não
aplica fogo, dano ou cura. Cada nó e tween termina com o prazo já usado pelo
efeito original. Não existe laço novo por quadro.

<a id="replay-event-grant"></a>
## `_replay_event_grant`

```
"evgrant"/"evlost" — resultado do evento de mapa (célula/relíquia/
gerador), ver net_match.record_event_grant/record_event_lost. Não
instancia nada: só liga o estouro de vitória que map_event_system.
draw_marker já sabe animar (mesmo código do host, ver _start_grant_flash),
ou esconde o marcador na hora quando ninguém ganhou. map_event_system
SEMPRE existe no cliente (só não roda a simulação — ver o cabeçalho de
net_match.gd), então dá pra chamar os mesmos métodos direto.
```

<a id="replay-charge"></a>
## `_replay_charge`

```
Espelha infernal_tower._vampire_beholder_start_cast: add_child ANTES de
posicionar (ao contrário do "cone", que posiciona antes — cada um segue a
ordem que o host usa, e as duas ordens dão resultados diferentes quando o
nó da partida não está na identidade).
```

<a id="forget-dead-charges"></a>
## `_forget_dead_charges`

```
A cena de carga se apaga sozinha quando o "estoura agora" não chega (ver
beholder_charge_effect._safety_free) — então o dicionário aqui pode ficar
com entradas apontando pra nó já liberado. Limpa na hora de guardar uma
nova, que é raro o bastante pra não valer nada mais esperto.
```

<a id="bloco-5"></a>
## `bloco-5`

```
NÍVEL de quem atirou (ver net_match.record_projectile), ANTES do
add_child: projétil que muda de cara por nível decide a aparência no
setter/_ready (a skin do filhote do Slime Chefe, o número desenhado no
rojão do Diabrete) — chegar depois de entrar na árvore já teria mostrado
um frame com a cara errada. Mesmo opt-in por propriedade que o host usa;
quem não expõe `level` passa batido.
```

<a id="homing"></a>
## `homing`

```
CURVA DO VOO NO CLIENTE (2026-09-05, relato do usuário: "o projétil da
torre infernal elite não está fazendo a trajetória em arco, está indo
reto"). O cliente não simula combate — antes TODO "proj" ia reto no
RANGED_PROJECTILE_TRAVEL_TIME fixo (0,4s). Projétil cuja GRAÇA é o arco
(a borbulha "chafariz" da Fornalha de Ossos infernal, arremessada num
ponto do chão) chegava reto e rápido demais. Como o cliente tem a MESMA
cena que o host, ele lê a MESMA metadata (flight_style / travel_time /
travel_arc_height…) e refaz a MESMA parábola desenhada de
TowerProjectileFlight — funções `static` justamente pra serem chamadas
daqui sem instância. Só o ARCO/serpenteio: o teleguiado do host precisa
da tropa por referência, que o cliente não tem, e a mira dele já vem
congelada no ponto de impacto que o host resolveu.
TELEGUIADO NO CLIENTE (2026-09-08): com "tnid" o host disse qual tropa este
tiro perseguia (ver NetMatch.record_projectile). Reancoram a mira na tropa
LOCAL a cada passo — é o que tira o "projétil varando a tropa" da torre
PORRADA (corpo-a-corpo, o alvo anda o suficiente pra sair de baixo da bala
que ia reto pro ponto congelado). Sem tnid, ou com a tropa já fora do
campo, cai no voo reto/arco de sempre.

DURAÇÃO EXPLÍCITA: `record_projectile` pode mandar `dur` quando o host move
o projétil por velocidade em vez de tween com duração fixa. O cliente usa
esse prazo no mesmo voo/homing; eventos antigos continuam usando a metadata
da cena ou `RANGED_PROJECTILE_TRAVEL_TIME`.
```

<a id="bloco-7"></a>
## `bloco-7`

```
_move_projectile_aimed_lively e não _move_projectile_lively: a MESMA
curva, mais a ROTAÇÃO pela tangente que o host aplica no voo com vida
(ver TowerProjectileFlight._move_projectile_homing_lively — é por lá
que TODA torre não-Slime do host passa, com ou sem teleguiado). Sem
ela o corpo chegava deitado no ângulo da reta origem->alvo, e numa
cena cuja arte não nasce na origem do nó isso não é só "pose": gira
o desenho inteiro em volta de um ponto que fica longe dele.
```

<a id="bloco-8"></a>
## `bloco-8`

```
ENCOLHER NO VOO (2026-09-09, relato do usuário: "o caixão do vampiro, no
cliente, está indo pra um lugar totalmente fora do inimigo; no host está
certo"). metadata/travel_end_scale é opt-in da cena e o HOST sempre
aplicou (ver TowerProjectileFlight._fire_tower_projectile) — o cliente
não, então o mesmo tiro chegava no dobro do tamanho dos dois lados do
campo. No caixão da Torre_Vampire_Alcance (travel_end_scale = 0.5) isso
não é só "grande demais": a arte dele é um TileMapLayer com peça em
célula NEGATIVA (Vamp2/Vamp3A têm um tile em (-14,-4), ou seja -224px da
origem do nó), e a escala multiplica esse afastamento — em 1.0 o caixão
aparece ~112px (3,5 grids) ao lado de onde o host desenhou o dele.
Paralelo ao voo e no MESMO travel_time, igualzinho ao host.
```

<a id="projectile-homing-step"></a>
## `_projectile_homing_step`

```
CLIENTE: um passo do voo TELEGUIADO — a mira é a posição ATUAL da tropa
local (relida a cada passo), com o mesmo arco/serpenteio do voo "com vida" de
TowerProjectileFlight. Não dá pra ser `static` como as outras: precisa de
game.troop_system. Quando a tropa morre / sai do campo, `_group_count` zera e
a mira congela no `fallback_to` (o ponto que o host mandou no disparo).
```

<a id="replay-lash"></a>
## `_replay_lash`

```
Espelha EXATAMENTE a ordem que o host usa em
infernal_tower._infernal_imp_fire: posição -> aim_at -> add_child. A ordem
importa duas vezes: (1) `aim_at` roda antes do `_ready()` da cena, que já
dispara o jato na hora de entrar na árvore — mirar depois deixaria o cone
sempre apontado pra direita; (2) `global_position` de um nó fora da árvore
é a posição local, então setar antes ou depois do add_child dá resultados
diferentes — fazendo igual ao host, os dois lados caem no mesmo lugar.
A cena se autodestrói quando as partículas acabam (ver
infernal_dragon_breath.gd), então não tem tween nem queue_free aqui.
CLIENTE: torre de ataque próprio (ver net_match.record_lash). Não
instancia nada — o efeito já está pendurado na torre do cliente, porque a
torre dele é a MESMA cena (tower_system._sync_tower_nodes roda nos dois
lados). Só manda o mesmo strike() que o host mandou no dele.
```

<a id="replay-straight-shot"></a>
## `_replay_straight_shot`

```
CLIENTE: bala reta sem alvo (ver o comentário "shot" no topo). Mesma ordem
do host (add_child -> posição -> lança, ver
vampire_tower._vampire_spawn_cannon_ball): `launch_visual` depende do
@onready do sprite, que só resolve depois de entrar na árvore.
```

<a id="bloco-12"></a>
## `bloco-12`

```
"sz"/"z" só vêm no pacote quando o chamador pediu (ver
net_match.record_cone) — o sopro de torre do Diabrete nunca manda esses
campos, então este ramo não muda nada pra ele; o sopro do ULTIMATE do
Infernal (maior, camada própria) é quem usa.
```

<a id="replay-ultimate-fx"></a>
## `_replay_ultimate_fx`

```
ULTIMATE DE HERÓI — ver o comentário "ufx" no topo do arquivo. Reusa
HeroUltimateFx.spawn()/spawn_ex() em vez de duplicar a lógica de
instanciar/posicionar/z/escala — chamar essas funções aqui do CLIENTE é
seguro porque o registro de rede embutido nelas (HeroUltimateFx._record)
só dispara quando `game.net_match.is_host()`, nunca aqui.
```

<a id="replay-ultimate-travel"></a>
## `_replay_ultimate_travel`

```
ULTIMATE DE HERÓI — ver o comentário "utrv" no topo do arquivo. Reta com
ease-in do início ao fim (mesma simplificação de _replay_projectile: "a
curva vira reta"). SEM callback de pouso de propósito — ver o comentário
grande em NetMatch.record_ultimate_travel.
```

<a id="replay-ricochet-projectile"></a>
## Ricochete e volta do bumerangue

```
O host registra cada trecho depois do impacto inicial. `ricochet` força o
cliente a repetir o voo reto e o tempo usados pelo host; `straight` marca
trechos retos da ida e da volta do bumerangue. `heal_return` troca o projétil
do Vampiro para a aparência verde e toca o estouro de cura ao chegar. O
cliente só reproduz o visual; dano e seleção de alvo continuam autoritativos
no host.
```
