# Notas de `scripts/towers/tower_projectile_flight.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_projectile_flight.gd — o VOO do projétil de torre, tirado de
tower_system.gd em 2026-08-31 (mesma leva de tower_combat/tower_ghost;
só reorganização, nenhum comportamento mudou).

O que mora aqui: instanciar a cena do projétil, tocar o som de tiro,
montar o tween da trajetória (reto / com vida / teleguiado), disparar o
on_hit e o som de impacto na chegada, e sumir com o projétil
(_fire_tower_projectile). Mais o miolo de geometria da trajetória
(_move_projectile_lively / _move_projectile_homing_lively /
_lively_flight_point) e a tabela de estilos de voo (_flight_style_for /
_style_arc_height / _style_wobble_amplitude / _style_wobble_cycles).

Só `_fire_tower_projectile` tem chamador de fora (os 4 módulos de herói e
tower_combat, sempre via `core._fire_tower_projectile`) — ele ganhou um
repasse de 1 linha em tower_system.gd. O resto é uso interno deste arquivo.

Ficou em tower_system.gd: `_resolve_projectile_hit` (golpe sem projétil
pra esperar), `_tower_level`, o const `SLIME_PROJECTILE_SCRIPT` — chamados
aqui via `core.`. Tudo que é da partida, `game.`.
```

<a id="fire-tower-projectile"></a>
## `_fire_tower_projectile`

```
shot_index (0-based) só importa pra torres com mais de um ponto de disparo
na mesma rajada — ver TowerProjectileConfig.get_projectile_scene_for_shot
em tower.gd (hoje só o vampiro à distância nível 3 usa: "tiro1"=índice 0
com o projétil normal, "tiro2"=índice 1 com level_3_projectile_scene_2).
"scene_override" (2026-08-24): torre que dispara projéteis DIFERENTES na
mesma salva passa a cena de cada tiro direto, em vez de tudo sair do
Inspector da torre. Nasceu pra Ossos Amaldiçoados, que tem 4 projéteis
(ver INFERNAL_ELITE_PROJECTILES) e não caberia nos 2 campos de tower.gd.
Sem override, nada muda: continua lendo a cena da própria torre.
Devolve o projétil criado (2026-08-25) pra quem chamou poder configurá-lo
antes de ele chegar — hoje só o feixe do Beholder usa isso (ver
infernal_tower._vampire_beholder_fire, que manda o "sustain" do
kamehameha). Devolve null quando não houve tiro. Quem ignora o retorno
continua funcionando exatamente igual.

`on_hit` (2026-08-26, pedido do usuário: "o dano só pode ser aplicado
quando o projétil colidir") é O ponto onde o dano/efeito de QUALQUER torre
entra. Até aqui todas as torres chamavam esta função e aplicavam o dano na
linha SEGUINTE, fora do tween — a barra de vida caía no instante do
disparo, com o projétil ainda saindo do cano. Agora quem chama entrega o
golpe como Callable e ele roda no fim da viagem, junto do som de impacto.
Torre sem nó/sem cena de projétil (nada pra voar) resolve o golpe NA HORA
em vez de engolir o dano — o inimigo continua levando o que levava.
```

<a id="own-attack"></a>
## `own_attack`

```
ATAQUE PRÓPRIO (2026-09-05): torre cujo golpe é um efeito PERMANENTE
preso nela, e não um projétil que nasce e morre a cada tiro — hoje só o
rabo da Infernal MeleeBase (ver scripts/effects/demon_tail_leash.gd).
Vem antes de tudo: essas torres não têm projétil pra instanciar.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Posição e z ANTES do add_child: vários projéteis têm emissor de espaço
global (local_coords desligado) que já começa a soltar partícula no
_ready — nascendo em (0,0), o primeiro sopro fica largado no canto do
mapa em vez de sair da torre (queixa do usuário 2026-08-26 nas gosmas).
```

<a id="bloco-5"></a>
## `bloco-5`

```
z_index 0 pros 4 projéteis do Slime (2026-08-30, pedido do usuário:
"diminua a zindex de todos os projeteis dos slimes... pra ficarem
abaixo das tropas e em cima do chão") — 1 continua sendo o padrão de
toda outra torre do jogo. Checado pelo SCRIPT (projectile_slime.gd é
comum às 4 cenas do Slime) em vez do tipo de nó, pra não precisar de
um `if hero == "slime"` aqui — esta função nem recebe o herói.
```

<a id="travel-time"></a>
## `travel_time`

```
TEMPO DE VOO PRÓPRIO (2026-09-05, queixa do usuário sobre a borbulha da
Fornalha: "eu mal tô conseguindo ver o projétil saindo do caldeirão, acho
que está muito rápida a velocidade"). game.RANGED_PROJECTILE_TRAVEL_TIME
são 0,4s pra TODO projétil do jogo — o bastante pra uma flecha, curto
demais pra qualquer voo cuja GRAÇA seja a curva: em 0,4s um arco alto
vira um borrão que aparece e some. metadata/travel_time na raiz da .tscn
deixa a cena pedir o próprio tempo; sem a meta, nada muda pra ninguém.
Vale pro voo, pro travel_end_scale e pro instante do golpe (o on_hit está
na cauda do MESMO tween), então o dano continua saindo quando o projétil
encosta de verdade, seja lá quanto ele demore.
```

<a id="target-net-id"></a>
## `target_net_id`

```
net_id do alvo (quando houve teleguiado) pro cliente refazer a mira na
tropa que anda em vez de ir reto pro ponto congelado — ver
NetMatch.record_projectile. Tropa recém-nascida pode ainda não ter
net_id (só é atribuído no 1º build_snapshot): 0 = bala reta, sem perda.
```

<a id="travel-direction"></a>
## `travel_direction`

```
Rotação inicial: a arte de cada cena (lança, flecha...) nasce apontando
pra DIREITA (ângulo 0), então o ângulo origem->alvo já serve. Durante o
voo com vida (abaixo) a rotação passa a seguir a TANGENTE da curva, pra
ler pra onde o projétil vai de verdade (pedido do usuário 2026-08-21).
```

<a id="is-slime-projectile"></a>
## `is_slime_projectile`

```
── TRAJETÓRIA COM VIDA + TELEGUIADO (2026-08-31) ──────────────────────
Pedido do usuário, duas coisas de uma vez:
  (a) "os projéteis vão quase todos bem retos igual tábua — quero curva,
      subida, zig-zag, capricha, pra TODAS as torres, MENOS as do Slime
      que a gente já tá fazendo à parte";
  (b) "quando o projétil mira a tropa ele vai reto e a tropa anda — quase
      nunca parece que acerta. Coloca teleguiado."

O arco/serpenteio era OPT-IN por metadata desde 2026-08-30 (só a
Catapulta do Slime usava). Agora é o PADRÃO de toda torre que passa por
aqui: sem metadata nenhuma, _flight_style_for() sorteia um estilo
ESTÁVEL por cena (hash do caminho .tscn) — cada tipo de tiro ganha uma
personalidade fixa (arco / curva-banana / esse-curva / zig-zag /
morteiro), então as torres param de parecer todas iguais. A .tscn ainda
manda por cima: metadata/flight_style ("straight" volta ao reto E
desliga o teleguiado), /travel_arc_height, /travel_wobble_amplitude,
/travel_wobble_cycles continuam valendo.

TELEGUIADO: com target_troop (a Dictionary da tropa, por REFERÊNCIA) o
voo recalcula a posição dela a cada passo em vez de mirar um Vector2
congelado no disparo — o projétil curva atrás dela e encosta de verdade.
O dano continua saindo só no on_hit, que revalida o alvo.

DE FORA (voo reto legado, sem teleguiado): projéteis do Slime (script
comum projectile_slime.gd, tratados à parte) e o feixe do Beholder
(has_method("sustain") — ele já cola no alvo sozinho depois de chegar).
```

<a id="bloco-10"></a>
## `bloco-10`

```
Opt-in (2026-08-26, caixão do vampiro à distância: nasce grande demais
perto das tropinhas — pedido do usuário: "diminuir enquanto viaja").
metadata/travel_end_scale na raiz da cena do projétil, ver
Projectile_Torre_Vamp1/2/3A/3B.tscn — sem a meta, escala não muda.
```

<a id="flash-team"></a>
## `flash_team`

```
FLASH DE IMPACTO (ver match_lighting_system.flash_impact(), item 7):
incondicional, sem checar on_hit — o lampejo é sobre o projétil ENCOSTAR,
não sobre existir golpe pra aplicar. `projectile.position` e não
`target_position` de propósito: no voo teleguiado o alvo pode ter
andado, e a posição REAL de chegada é onde o projétil está agora.
team/nível do dono da torre -> cor (P1/P2) e preset por nível do lampejo
(ver impact_flash_pool.gd). `tower_level` já foi resolvido lá em cima.
```

<a id="bloco-12"></a>
## `bloco-12`

```
Opt-in (2026-08-23, ver Projectile_AltarDemonio.gd/play_impact): um
projétil que sabe tocar seu próprio impacto (explosão, chama residual,
rastro dissipando aos poucos) fica encarregado da própria morte — o
queue_free() direto matava tudo no mesmo frame que a viagem terminava,
sem deixar nada terminar de animar. Projétil sem esse método continua
no comportamento de sempre (soma/lança/some na hora).
```

<a id="tower-own-attack"></a>
## `_tower_own_attack`

```
O nó de ataque próprio da torre, se existir: um filho chamado
"AtaqueProprio" que saiba `strike`. Convenção por NOME (e não por tipo ou
grupo) pelo mesmo motivo do has_method("play_impact") logo acima — a torre
opta pelo comportamento na .tscn, sem precisar de nenhum `if hero ==` aqui
e sem tocar em tower.gd. Busca recursiva porque o nó mora junto do ponto de
tiro (torre1/Nivel1/Tiro1), não na raiz da torre.
```

<a id="fire-tower-own-attack"></a>
## `_fire_tower_own_attack`

```
O disparo de uma torre de ataque próprio. Faz o mesmo que a cauda de
_fire_tower_projectile (som de tiro, lampejo, golpe, som de impacto), só
que o "tempo de viagem" não é o do projétil: é o que o próprio efeito
informa ao ser acionado — o instante em que a ponta encosta no inimigo.
Sem isso o dano sairia no frame do disparo, com o chicote ainda recuando.
```

<a id="projectile-retire-fade-duration"></a>
## `PROJECTILE_RETIRE_FADE_DURATION`

```
Sumico natural do projétil (2026-08-30, pedido do usuário: "de o tempo do
Particles2D sumirem em alpha pra só depois remover a cena, faça nos
rastros dos projéteis também"). Sem isto, um projétil sem play_impact()
próprio (a maioria) sumia com queue_free() no MESMO frame em que
encostava — qualquer rastro dele (Rastro/Trail/Pingos, ver os .tscn de
Slime/Vampiro/etc.) que ainda estivesse voando pelo ar cortava seco em
vez de acabar de cair. Agora: para de NASCER partícula nova (emitting =
false em cada CPUParticles2D filho — as que já estão no ar continuam
até o próprio fim de vida delas), espera a cena toda desbotar, só então
libera. Projétil com play_impact() próprio (Slime, Diabrete, Altar...)
não passa por aqui — ele já cuida da própria morte.
```

<a id="move-projectile-lively"></a>
## `_move_projectile_lively`

```
Um passo do voo com arco e/ou serpenteio (ver "travel_arc_height"/
"travel_wobble_amplitude" acima). `t` vai de 0 a 1. Três componentes
somados em cima da reta origem->alvo:
  - ARCO: um seno subtraído no eixo Y do MUNDO — sobe até a metade do
    caminho e desce no fim, parábola desenhada, não física.
  - SERPENTEIO: um seno no eixo PERPENDICULAR à direção do voo (não o Y
    do mundo — senão um tiro na vertical serpentearia no eixo errado),
    ida-e-volta `wobble_cycles` vezes ao longo do trajeto.
Sem nenhuma das duas metas o chamador nem entra aqui (cai no tween reto
de sempre) — arc_height/wobble_amplitude em 0.0 aqui são só o caso de só
UMA das duas estar presente.

is_instance_valid porque o tween continua rodando um frame a mais do que a
vida do projétil em alguns caminhos (outra coisa pode liberá-lo no meio do
voo), e um tween_method mexendo em nó liberado quebra a partida.
static: o CLIENTE online remonta a mesma curva sem instância desta classe
(ver net_vfx_replay._replay_projectile). Só matemática + o nó recebido, nada
de game/core.
```

<a id="move-projectile-homing-lively"></a>
## `_move_projectile_homing_lively`

```
Voo com vida PADRÃO de toda torre não-Slime (2026-08-31). Mesma parábola +
serpenteio de _move_projectile_lively, com dois acréscimos:
  - TELEGUIADO: se homing_troop não está vazio, a mira (`aim`) é a posição
    ATUAL da tropa, relida a cada passo — o projétil persegue quem anda em
    vez de ir pro lugar onde ela estava no disparo. homing_troop é a mesma
    Dictionary que vive em game.troops (por referência); quando a tropa
    morre ela para de andar e `aim` congela onde ela caiu — o on_hit
    revalida e o golpe simplesmente não acha ninguém (sem crash).
  - ROTAÇÃO PELA TANGENTE: amostra um passo à frente com a MESMA fórmula e
    encara a diferença, então o arco "pitcha" e o zig-zag "chicoteia" em
    vez de deslizar de lado apontando sempre reto.
Os senos zeram em t=1 pros ciclos que uso (0.5 / 1.0 / 3.0 -> múltiplos de
meia volta), então a chegada pousa limpa em cima da mira, sem tranco.
```

<a id="aim"></a>
## `aim`

```
Teleguiado: segue a posição ATUAL da tropa. Quando ela morre/esvazia, o
grupo some do tabuleiro — aí congela na última mira (to_position) em vez
de ler um corpo que já não existe (mesmo cuidado do rastreador do feixe
do Beholder, ver _vampire_beholder_target_tracker).
```

<a id="move-projectile-aimed-lively"></a>
## `_move_projectile_aimed_lively`

```
Mesmo passo do voo com vida acima, mas com a mira FIXA (sem tropa pra
perseguir): posição E rotação pela tangente. Existe pro CLIENTE online
refazer o voo idêntico ao do host sem instância desta classe (por isso
`static`, ver net_vfx_replay._replay_projectile) — o host chega aqui pelo
_move_projectile_homing_lively com homing_troop vazio, que faz exatamente
isto. Antes o cliente usava _move_projectile_lively, que só move e nunca
gira: o projétil pousava no ponto certo com o ângulo errado, e numa cena
cuja arte não nasce na origem do nó (o caixão do vampiro) o ângulo errado
joga o desenho pra longe do ponto de pouso.
```

<a id="lively-flight-point"></a>
## `_lively_flight_point`

```
Um ponto do trajeto com vida em `t` (0..1): reta origem->mira, menos o
seno de ARCO no Y do mundo, mais o seno de SERPENTEIO no eixo perpendicular.

O avanço horizontal é LINEAR em `t`, e isso não é um detalhe: é o que faz
todo arco do jogo parecer um corpo jogado no ar. Em 2026-09-05 eu tentei
atrasar esse avanço (t² em vez de t) pra reforçar o "jorro" do chafariz da
Fornalha, e o usuário pegou na hora: "quando a torre está no sul, o
projétil vai pra cima e depois vai em teleguiado no inimigo". Atrasar o
avanço horizontal é acelerar o projétil de lado no meio do voo — nenhuma
força explica isso, e o olho lê como míssil corrigindo rota, não como
água caindo. O que faz um jorro parecer jorro é o ÂNGULO DE SAÍDA (arco
alto sobre distância curta, ver _style_arc_height), não deformar o tempo.
```

<a id="flight-styles"></a>
## `_FLIGHT_STYLES`

```
Estilo de voo de um projétil de torre (2026-08-31). metadata/flight_style
na cena manda; sem ela, sorteio ESTÁVEL pelo caminho da .tscn — cada tipo
de tiro tem sempre o mesmo estilo, partida após partida, sem caso especial
por torre. Estilos:
  arc     — sobe e cai (parábola), sem desvio lateral
  curva   — bananinha: uma única barriga lateral (meia volta de seno)
  scurve  — vai de um lado ao outro (volta inteira de seno)
  zigzag  — serpenteia rápido (3 voltas)
  lob     — arco ALTO, de morteiro
  chafariz— JORRO: arco ALTÍSSIMO sobre distância curta, então sai do cano
            quase na vertical e cai quase na vertical. Mesma parábola de
            todo mundo — o que muda é só a proporção altura/distância.
  straight— reto de verdade (opt-out; também desliga o teleguiado)

"chafariz" está de fora do sorteio de propósito: ele é forte demais pra
cair numa torre por acaso, e a leitura dele ("saiu de dentro de alguma
coisa") só faz sentido em quem tem um recipiente na arte. Quem quiser pede
por metadata/flight_style — hoje só a borbulha da Fornalha de Ossos pede
(ver Projectile_Infernal_Borbulha.tscn).
```

<a id="bloco-22"></a>
## `bloco-22`

```
CHAFARIZ: altura MAIOR que a distância (1.1x), que é o contrário de todos
os outros estilos. É só isso que faz um jorro parecer jorro, e é
geometria pura: com avanço horizontal linear, o ângulo de saída é
atan(altura * PI / distância). Em 1.1x a borbulha sai a ~74° da
horizontal em qualquer alcance — praticamente pra cima, pra fora do
caldeirão — e cai no mesmo ângulo do outro lado. Em tiro curto (alvo
colado) passa de 80°, quase vertical, que é exatamente o que se espera de
alguém jogando uma pedra dentro do caldeião do lado.

2026-09-05, 2ª tentativa. A 1ª deformava o TEMPO em vez da geometria e o
usuário derrubou na hora ("vai pra cima e depois vai em teleguiado no
inimigo") — ver o comentário grande em _lively_flight_point.
```

<a id="above-actors"></a>
## `above_actors` — projétil que voa POR CIMA da torre (2026-09-30)

Pedido dele pra pomba do Relicário: "z index acima da torre, em arco, 50% mais
devagar". Todo projétil de torre é rebaixado pra z -2 (`ProjectileVisualDepth.
set_below_actors`, chamado no host, no replay do cliente e pelo gancho de
cena), ou seja ATRÁS da torre (corpos e torres ficam em -1). Cena com
`metadata/above_actors = true` sai dessa regra e mantém o z dela
(`z_index = 1`, `z_as_relative = false`): acima da torre e das tropas.

A receita completa da pomba (`Projectile_Religiosos_Pomba.tscn` e
`..._PombaVermelha.tscn`), só metadata na raiz da cena:
- `flight_style = "arc"`: arco de `clamp(distância*0.28, 22, 64)` px; host e
  cliente leem a mesma meta, então o desenho é igual nos dois lados;
- `travel_time = 0.8`: o padrão é `RANGED_PROJECTILE_TRAVEL_TIME` = 0.4, então
  0.8 = metade da velocidade. A cura/dano só entra quando ela CHEGA, ou seja
  0,4 s mais tarde que antes;
- `upright`: a arte é de perfil e só espelha. O arco tem tangente, e o passo
  `_move_projectile_homing_lively`/`_aimed_lively` girava o nó inteiro pelo
  rumo — agora `upright` pula a rotação nos dois.
Sem teste em jogo.
