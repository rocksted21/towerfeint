# Notas de `scripts/towers/slime_tower.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
slime_tower.gd — as 4 torres do Slime (2026-08-26), quinto módulo de
habilidade pendurado no TowerSystem (ver tower_system.gd, mesmo padrão de
vampire_tower.gd / orc_tower.gd / infernal_tower.gd).

`core` é a referência de volta pro TowerSystem (a fachada); `game` é o
Node2D da partida. Chamadas a funções deste PRÓPRIO arquivo continuam
diretas, sem `core.`.

A identidade das 4 é a mesma das tropas — dividir, corroer, grudar — e os
números todos moram em TowerStats (SLIME_POOL_STATS/SLIME_ACID_STATS/
SLIME_CATAPULT_STATS/SLIME_CORE_STATS), nunca aqui.

SOBRE A ARTE (estado em 2026-08-26): as quatro cenas de TORRE
(scenes/torres/Torre_Slime_*.tscn) ainda não têm o marcador "Tiro1" nem
projétil escolhido no Inspector. Tudo aqui foi escrito pra funcionar
assim mesmo: sem marcador o disparo sai do centro da célula (ver
core._vampire_marker_position, que já cai nesse fallback), e sem escolha
no Inspector a torre usa o projétil PADRÃO de tower.gd, que é a flecha —
por isso as torres de gosma andaram atirando flecha.

Os quatro projéteis de gosma já existem, um por torre (placeholders de
partícula, sem arte desenhada):
  melee_base      -> scenes/Projectiles/Projectile_Slime_Poca.tscn
  melee_especial  -> scenes/Projectiles/Projectile_Slime_Acido.tscn
  alcance         -> scenes/Projectiles/Projectile_Slime_Catapulta.tscn
  especial        -> scenes/Projectiles/Projectile_Slime_Nucleo.tscn
Arrastar cada um pros campos level_1/2/3_projectile_scene da torre
correspondente é o que falta; nenhuma linha daqui muda quando isso for
feito.
Zona de impacto = estouro esverdeado onde a área pega (ZonaImpactoSlime.tscn,
puro CPUParticles2D editável no editor, sem script de lógica). Só as duas
torres de área instanciam: Catapulta (no ponto de queda da bola) e Núcleo
(no centro da célula). O splat de UM acerto não vem daqui — vem do projétil
(ver projectile_slime.gd/play_impact).
```

<a id="troop-indices-in-range"></a>
## `_troop_indices_in_range`

```
Todos os índices de tropa de um time dentro do alcance da torre. As quatro
funções abaixo começam por aqui — a diferença entre elas é o que fazem com a
lista, não como a montam.
2026-08-30: deixou de receber um raio em pixel (a Poça e o Cuspidor tinham
raio próprio) — hoje todas leem o quadrado padrão da torre, ver
core._tower_reaches.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Grupo saindo de cena por um "outro" (hoje só a Entrada da Caverna do
Orc puxando inimigo, ver orc_tower.gd/_orc_cave_pull_one) — já não
briga (troop_combat.gd trata igual), então mirar nele também é
desperdício (pedido do usuário 2026-08-31).
```

<a id="play-shot"></a>
## `_play_shot`

```
Som da rajada pros pulsos que NÃO disparam projétil (o
core._fire_tower_projectile já toca o som junto com cada tiro, então
chamar os dois dobrava o som). Sobrou pra Poça vestindo aliado sem
inimigo por perto e pro Núcleo cuspindo tropa com o campo vazio — mesma
saída direta que a lápide do vampiro usa (_vampire_grave_fire).
```

<a id="bloco-6"></a>
## `bloco-6`

```
--- Impactos (2026-08-26) --------------------------------------------
As quatro torres do Slime saíam no mesmo vício do resto do jogo: dano e
gosma entravam na linha seguinte ao disparo, com o projétil ainda no ar.
Cada função abaixo é o `on_hit` de uma delas (ver
core._fire_tower_projectile) — o pacote inteiro de efeito daquele tiro, no
frame em que ele encosta. Todas revalidam o alvo: entre o disparo e a
colisão o pelotão pode ter morrido de outra fonte.
```

<a id="apply-acid-on-hit"></a>
## `_apply_acid_on_hit`

```
Aplica "corroido" por 3s no impacto. O alvo recebe 20% a mais de dano de
qualquer fonte enquanto durar; escudo e armadura continuam funcionando.
O golpe corpo a corpo da Slime Elite aplica o mesmo status depois do dano.
```

<a id="slime-pool-fire"></a>
## `_slime_pool_fire`

```
--- melee_base: Poça Pegajosa ----------------------------------------
Acerta o inimigo mais próximo, causa o dano da régua e aplica "corroido" por
3s. Enquanto corroído, o inimigo recebe 20% a mais de dano. Acertos repetidos
renovam o prazo; não acumulam stacks. Escudo e armadura continuam funcionando.

UMA CABEÇA POR ARREMESSO (2026-09-17, bug reportado: "torre porrada slime
atirando múltiplos projéteis ao mesmo tempo"). Desde a arte do Pote
(2026-09-16) o projétil É a cabeça dele, e ela saía uma vez pra CADA
inimigo no alcance — várias cabeças de um pote só. Agora o tapa vai só
no inimigo mais perto do Tiro1 (_slime_pool_nearest_index), o mesmo que
já decidia pra onde o Pote vira. Cada impacto aplica corrosão.
```

<a id="bloco-12"></a>
## `bloco-12`

```
2026-09-29: a Poça agora também bate — pancada da régua da base
(TowerBaselineTuning, core._apply_tower_hit). Em 2026-10-01 o slow foi
substituído por corrosão simples: +20% de dano recebido por 3s. O tapa de
gosma (Projectile_Slime_Poca.tscn) segue sendo o que diz ao jogador que ela
funcionou.
```

<a id="slime-acid-fire"></a>
## `_slime_acid_fire`

```
--- melee_especial: Cuspidor Ácido -----------------------------------
Cospe no inimigo mais perto: causa dano e, se ele sobreviver, aplica
"corroido" por 3s. Enquanto durar, recebe 20% a mais de dano. Escudo e
armadura continuam funcionando.

Não arma mais nenhum aliado — isso era herança direta da elite melee do
Orc (_apply_weapon_buff), removida a pedido do usuário 2026-08-28 ("a
elite tá aplicando dano [no aliado]"). O golpe desta torre é só o dano +
corrosão no inimigo.
```

<a id="slime-catapult-fire"></a>
## `_slime_catapult_fire`

**2026-09-26 (pedido do usuário: "tá muito rápida, é pra deixar padrão"):** a 2ª bola (Tiro2, agendada a `shot_cooldown*0.5`, fora do divisor do ritmo) SAIU. Agora é 1 bola por recarga da régua (1.4/1.2/1.1s) com o dano da régua (8/12/16), igual aos outros heróis. `SLIME_CATAPULT_STATS` segue valendo só pro raio e a gosma. Pra reverter: restaurar `_slime_catapult_second_shot` e o dano de `level_stats`.

No mesmo dia a bola passou a sair no quadro 6 do "attack" (`CATAPULT_RELEASE_FRAME`, ~0.5s a 12 fps), quando a gosma se solta da cabeça na arte. Antes saía no quadro 0 e a bola desenhada subia depois, e o usuário via "duas bolas juntas".

```
--- alcance: Catapulta de Gosma --------------------------------------
A Sentinela genérica atira uma vez no grupo com mais HP; esta mira o mesmo
alvo (é a leitura do arquétipo, "a ameaça real") mas a bola ESTOURA: todo
inimigo dentro de "radius" grids do ponto de queda leva o dano.
2026-09-12: a gosma SAIU do estouro (o `goo_duration` de
SLIME_CATAPULT_STATS não é mais lido). Esta torre só ESMAGA; grudar é
verbo exclusivo da Poça, senão três das quatro torres do herói faziam a
mesma coisa e nenhuma se lia. Contra pelotão espalhado ela rende pouco; contra a onda inteira
marchando junta, ela é a melhor torre do herói.
2026-09-01 (pedido do usuário, depois de corrigir uma tentativa anterior
que tinha dobrado a cadência inteira e disparado os dois juntos — "não é
isso"): a cadência do Tiro1 continua a de sempre (shot_cooldown normal, ver
game.SLIME_CATAPULT_STATS). O que muda é um disparo A MAIS, do Tiro2, bem
no MEIO do intervalo entre uma rajada do Tiro1 e a próxima — ver
_slime_catapult_second_shot. Cada bola resolve o próprio alvo (o de mais
HP no alcance NAQUELE instante) e o próprio `_apply_catapult_blast`.
```

<a id="slime-catapult-second-shot"></a>
## `_slime_catapult_second_shot`

**REMOVIDA 2026-09-26** — ver slime-catapult-fire. Histórico abaixo.

```
Disparo extra do Tiro2, agendado por _slime_catapult_fire pra estourar
exatamente na metade do intervalo do Tiro1. Revalida a torre (pode ter
caído/trocado de dono no meio-tempo, mesmo cuidado do sopro do Diabrete,
ver InfernalTower._infernal_imp_land) antes de atirar de novo.
```

<a id="slime-core-fire"></a>
## `_slime_core_fire`

```
--- especial: a RAINHA --------------------------------------------------
REESCRITA EM 2026-09-12. Um verbo só: ela PARE, e nada mais.

O QUE SAIU, e por quê
Ela fazia três coisas ao mesmo tempo — grudava, estilhaçava e cuspia tropa
— e por isso não se lia em campo. A queixa do usuário foi por comparação:
a Entrada da Caverna do Orc SEQUESTRA, o Núcleo de Runas do Zarak CONVERTE,
o Olho do Beholder da Velara VARRE. As três mexem no tabuleiro; esta só
somava uma unidade no meio de ruído verde ("essa ainda tá muito fraca").

Foram embora com a bomba de fragmentação: `_apply_core_stick`,
`_slime_core_fragment`, `_nearest_indices_to`, `_nearest_index` e as
constantes SLIME_CORE_FRAGMENT_DELAY/COUNT — o arquivo caiu de 246 pra 196
linhas. A torre não dispara projétil nenhum, então
Torre_Slime_Especial.tscn também perdeu os campos `level_*_projectile_scene`
(um PackedScene a menos carregado). `Projectile_Slime_Nucleo.tscn` ficou
órfão no disco de propósito: é arte, não lixo de código.

O QUE FICOU
Lê `spawn` do nível e chama _spawn_reviving_troop essa quantidade de vezes
(mesma porta do Chamado dos Mortos do vampiro: a tropa nasce em cima da
torre e caminha até a lane em vez de aparecer pronta). Nenhum dano, nenhuma
gosma. `damage` e `goo_duration` continuam em SLIME_CORE_STATS sem ninguém
ler — se forem removidos de lá, conferir que a régua
(tower_baseline_tuning) não reclama do slot.

O som: como nenhum projétil sai, core._fire_tower_projectile nunca toca
nada, então a rajada chama _play_shot na mão — sempre, não só no caso
vazio de antes.

(2026-09-28: a ninhada virou POR VIRADA, 1 cria/s — ver #queen-births.
 O texto abaixo é o teto de 09-21, que continua valendo como teto de VIVAS.)

QUEM ELA PARE (2026-09-21, pedido do usuário: "pare de spawnar infinitamente")
A ninhada máxima é igual ao nível da torre: 1 no nível 1, 2 no nível 2 e
3 no nível 3. As tropas nascem sempre no nível 2 (SLIME_CORE_TROOP_LEVEL),
e o tipo vem do nível da torre ("troop" em SLIME_CORE_STATS): n1
slime_padrao, n2 slime_ranged, n3 slime_melee_elite. Cada uma recebe
"queen_cell" = célula da torre; enquanto a ninhada viva alcançar o teto,
a rajada passa em branco (_slime_core_living_child_count). Quando falta uma,
o próximo cooldown só repõe a vaga faltante. As metades de um split_on_death
NÃO herdam a marca (nascem por outra porta). Antes disso ela cuspia
`slime_cria` ("spawn" corpos por rajada, sem teto) — a cria continua no
registry, sem ninguém parindo.

O QUE NÃO FOI FEITO
"Vida curta" na cria. O jogo não tem prazo de validade pra tropa (só status
expira, ver TroopStatus._prune_expired_status) e seria sistema novo. Se um
dia for: campo no troop_registry + checagem no tick.
```

<a id="queen-births"></a>
## `queen_wave` / `queen_tick` (ninhada POR VIRADA)

```
2026-09-28, pedido do usuário: "a torre está spawnando tropas SEM PARAR!!
é pra ser apenas 1 slime no nível 1, 2 no nível 2 e 3 no nível 3... no
nível 2 e 3 as slimes devem ser spawnadas uma a cada 1 segundo".

O BUG: o teto de 09-21 (1/2/3 VIVAS) funcionava, mas a Rainha ainda
disparava pelo relógio genérico de tiro (shot_cooldown 3.6/3.1/2.7) e
REPUNHA toda cria que morria ou pontuava no núcleo. No SÓ COMBATE a virada
só fecha com o campo limpo — com a Rainha sempre repondo, o campo nunca
limpava e as crias escorriam pro núcleo inimigo a luta inteira.

AGORA: ela saiu do relógio de tiro (TowerCombat._update_tower_attacks pula
a especial do Slime, e o despacho de _tower_fire_once não pare nada). A
ninhada é da LEVA: TowerReinforcements._spawn_tower_reinforcements chama
queen_wave(cell) junto do resto da virada (também na obra que fecha no meio
da luta e no CHAMADO), e queen_tick (relógio de JOGO, dentro de
_update_tower_attacks) solta uma cria agora e as outras a cada
`queen_birth_gap` (tower_pulse_tuning.tres, 1.0 s). Nível 1 = 1 cria, 2 = 2,
3 = 3. O teto de VIVAS continua: se a cria da virada passada ainda está de
pé, a ninhada nova não passa do nível.

Continua igual: a leva normal da especial (o Slime Chefe, especial_batch)
segue saindo 1 por virada — é outra tropa, não é parto da Rainha.
Backup: ../backups/fix-especial-rainha-abertura-2026-09-28/
```
