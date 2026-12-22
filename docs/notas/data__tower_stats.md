# Notas de `scripts/data/tower_stats.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_stats.gd — terceiro pedaço tirado do arcane_feint_match.gd
(2026-08-21, continuação do refactor pra desinchar o arquivo gigante).
Só DADO puro aqui — stats de torre por nível/arquétipo, e as 3
habilidades especiais (Vampiro x4, Orc Caverna) — nenhuma lógica de
combate mora aqui, isso continua todo em arcane_feint_match.gd
(_tower_stats, _tower_fire_once, _tower_support_fire,
_vampire_grave_fire, _vampire_mist_fire, _vampire_ranged_fire,
_infernal_special_fire, _orc_cave_fire). O arquivo grande só referencia
isto com o MESMO nome de sempre (ex.:
`const TOWER_LEVEL_STATS := TowerStats.TOWER_LEVEL_STATS`).

CELL aqui é uma CÓPIA do valor de arcane_feint_match.gd (32.0, tamanho
da célula do tabuleiro em pixels) — só existe pra montar as tabelas
abaixo; se um dia o tamanho da célula mudar lá, muda aqui também (é
raríssimo, é geometria do tabuleiro inteiro, não por-torre).
```

<a id="tower-level-stats"></a>
## `TOWER_LEVEL_STATS`

```
Cada nível define dano, cadência e quantidade de tiros da torre. O nível 3
usa uma rajada curta: os dois tiros ficam separados para não ocorrerem no
mesmo frame.
Balanceamento 2026-08-21: dano dobrado (era 2/3/3) — partidas estavam
acabando rápido demais pelo exército crescer (spawn de torre/núcleo/wave)
sem a torre conseguir abater tropa no mesmo ritmo; só metade das torres
(alcance/especial) causa dano, ver comentário abaixo.
Nerf leve do nível 3 (2026-08-29, "tá fortíssima"): dano da rajada de 2 tiros
caiu de 6 pra 5 (12 -> 10 por recarga, ~17% menos DPS), sem mexer na recarga
nem nos níveis 1 e 2. Reverter pra 6 se ficar fraca demais.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Nível 4 (2026-09-01): SÓ o Altar/Forja central chega aqui, na virada 100
(ver game.NEUTRAL_TOWER_EVOLVE_BEATS / NEUTRAL_TOWER_MAX_LEVEL). Nenhuma
torre de jogador passa de 3 — o teto delas continua em
TowerSystem._tower_level. A linha existe pra que qualquer lookup por nível
encontre algo em vez de cair no fallback do nível 1.
```

<a id="tower-support-stats"></a>
## `TOWER_SUPPORT_STATS`

```
Pivô 2026-08-20: melee_base/melee_especial deixaram de causar dano — viram
torres de suporte que "vestem" (armadura) ou "armam" (arma) a tropa aliada
que passa no alcance delas, escrevendo em troop.buffs (ver
_tower_support_fire/_apply_armor_buff/_apply_weapon_buff). A cadência de
recarga é a mesma de TOWER_LEVEL_STATS (mesmo cooldown/rajada que uma torre
de dano usaria); só o que a rajada FAZ muda.

melee_base (armadura): "shield_stacks" veste um escudo consumível a cada
disparo (cada carga absorve 1 golpe inteiro, ver _damage_group) — reforça
até o teto do disparo (balanceamento 2026-08-21, ver _apply_armor_buff),
não soma mais disparo em cima de disparo; duas tropas diferentes que se
juntam em grupo ainda somam os escudos que cada uma já tinha (ver
_merge_troop_buffs); "reduction" (nível 2+) é redução de dano permanente,
sempre ativa. "ricochet_damage" (2026-08-21, ver _ricochet_shield_at_enemy)
é o dano do MESMO escudo ricocheteando pro inimigo mais perto depois de
vestir o aliado — contrapeso por essa torre já bufar de graça, por isso
mais fraco que TOWER_LEVEL_STATS no mesmo nível (4/6/6), nunca igual.
melee_especial (arma): "damage_bonus" é bônus percentual permanente no
ataque normal; "execute_bonus" soma dano extra contra alvo já ferido.
Críticos foram removidos do sistema.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Balanceamento 2026-08-24 (pedido do usuário: "o upgrade não vale a
pena"): levar uma torre do nível 1 ao 3 custa 125 de ouro, o mesmo que
TRÊS torres novas — então o nível 3 precisa fazer pelo menos 3x o que o
nível 1 faz, e estas duas faziam 2x. O escudo do Bastião passou a subir
um por nível (1/2/3, era 1/1/2).
```

<a id="bloco-6"></a>
## `bloco-6`

```
Histórico: o nível 2 já concedeu "15% de chance de crítico 1.5x". A mecânica
de críticos foi removida em 2026-09-15 para facilitar o balanceamento; os
níveis agora usam apenas bônus de dano explícitos e previsíveis.
```

<a id="tower-range-cells"></a>
## `TOWER_RANGE_CELLS`

```
Identidade de combate de cada arquétipo (ver GAME_DESIGN.md §6, "Identidade
dos 4 arquétipos") — igual pros dois heróis, a assimetria Orc/Vampire vive
na tropa, não na defesa.
- Bastião (melee_base): torre de suporte, alcance curto — "veste" 1 tropa
  aliada por rajada, a mais próxima (target_mode "nearest" reaproveitado;
  balanceamento 2026-08-21 — antes era "all" e vestia todo mundo no
  alcance de uma vez). Não ataca o inimigo.
- Brutamontes (melee_especial): torre de suporte, "arma" só a tropa
  aliada mais próxima (target_mode "nearest" reaproveitado). Não ataca o
  inimigo; TOWER_STAGGER_PUSHBACK/_DELAY e _apply_tower_stagger ficaram
  sem uso (mecânica antiga, pré-pivô de suporte).
- Sentinela (alcance): maior alcance, sempre mira o grupo com mais HP
  restante no alcance, não o primeiro que aparece.
- Arcano (especial): dispara raro (cooldown multiplicado), mas acerta
  TODOS os grupos no alcance de uma vez — artilharia, não sustain.
PADRONIZAÇÃO DE ALCANCE (2026-08-30, pedido do usuário). Antes cada
arquétipo (e várias torres específicas de herói) tinha um raio próprio em
PIXEL, medido em círculo a partir da célula-âncora — que é a fileira de
CIMA da zona de construção, enquanto o pé/arte da torre fica embaixo. Dava
dois problemas: o círculo não parecia sair da torre, e a zona NORTE
alcançava mais campo que a SUL, então o jogador só construía ao norte.

Agora TODA torre (exceção: a torre neutra do meio, ver NEUTRAL_TOWER_RANGE)
usa um alcance QUADRADO em GRIDS, medido a partir do FOOTPRINT inteiro da
torre (as 2 fileiras da zona, iguais nos dois lados) — ver
TowerSystem._tower_range_rect/_tower_reaches, que é a fonte única lida
tanto pelo tiro quanto pelo tapete laranja do hover.
```

<a id="bloco-8"></a>
## `bloco-8`

```
"especial" caiu de 4 pra 3 grids em 2026-08-30, no mesmo dia da
padronização (usuário, testando: "a torre especial ficou longo o alcance
dela, não dá"). Com footprint de 3x2 ela já é a torre mais larga do jogo,
então 4 grids em volta cobriam praticamente o campo inteiro a partir de
qualquer zona — o alcance dela sozinho decidia a lane.
2ª passada 2026-08-31 (usuário: "diminua 1 grid do range da torre
especial", testado e confirmado em jogo): 3 -> 2. Vale pro arquétipo
"especial" inteiro (Orc/Vampire/Infernal/Natureza/Slime) — usuário
decidiu manter global em vez de criar override só pro Orc.
```

<a id="tower-archetype-stats"></a>
## `TOWER_ARCHETYPE_STATS`

```
"range" aqui é só o valor em PIXEL do mesmo alcance de TOWER_RANGE_CELLS
(N * CELL — repetido à mão porque const não indexa outro const em Godot),
pra quem precisa de um raio numérico: hoje só o tamanho da área de gosma
do Núcleo Gelatinoso. Quem decide se um alvo está DENTRO do alcance não
usa mais este número: usa o quadrado (TowerSystem._tower_reaches). Os dois
têm que andar juntos — mexeu em TOWER_RANGE_CELLS, mexe aqui.
```

<a id="archetype-icon-set"></a>
## `ARCHETYPE_ICON_SET`

```
ÍCONE + frase de cada ARQUÉTIPO de torre (os 4 botões do dock esquerdo,
ver MatchHUD LeftDock / MatchUI._apply_archetype_icon). Estes valores são
o FALLBACK: o ícone de verdade vem da pasta do herói escolhido
(ui/icones/botoes_ui/<herói>/, ver hero_button_icon abaixo). Se a pasta do
herói não tiver o arquivo, cai no pacote bárbaro daqui.
EDITÁVEL NO INSPECTOR (2026-09-05): quem manda hoje é
res://tuning/tower_archetype_icons.tres — abrir, arrastar um PNG pro campo
e pronto, troca no dock, no selo da torre no mapa e no cartão do loadout de
uma vez. Ver tower_archetype_icons.gd. A tabela abaixo virou a RESERVA:
campo vazio no .tres cai aqui.
Sem tipo declarado de propósito: TowerArchetypeIcons é class_name NOVO, e
classe nova só entra no cache global depois de uma varredura do editor —
tipar aqui quebrava a compilação inteira no primeiro carregamento (este
arquivo é dependência de quase tudo). Mesmo motivo dos preloads sem
class_name espalhados pelo projeto.
```

<a id="hero-button-dir"></a>
## `HERO_BUTTON_DIR`

```
Ícones de botão POR HERÓI (orc/vampire/slime/infernal — mesmos ids de
MatchConfig.player_hero / HERO_TERRAIN_SCENES). Uma pasta por herói, com
base/elite/distancia/especial + _arq1/_arq2 pras variantes. Ver
arcane_feint_match._hero_button_icon (repassa pra cá com o herói do time
"blue") e hero_button_icon() logo abaixo.
```

<a id="hero-button-icon"></a>
## `hero_button_icon`

```
Resolve o PNG do botão pro herói. `stem` = base/elite/distancia/especial;
`arq` = "" (arquétipo base), "_arq1" ou "_arq2" (variante, na ordem de
TOWER_VARIANTS[slot].keys()). Os arquivos NÃO são 100% padronizados entre
as pastas, então tenta uma cadeia de candidatos e cai no `fallback`:
  - vampire: base1.png em vez de base.png
  - infernal: especial_arq1.png.png (extensão dobrada)
  - slime: sem base_arq1/_arq2 -> usa base.png
```

<a id="action-icons"></a>
## `ACTION_ICONS`

```
Ícones dos 4 botões de AÇÃO do dock direito (feint/capturar/profanar/
interromper). Hero-agnósticos — arquivo solto em ui/icones/botoes_ui/.
Chaves = as mesmas de MatchUI.action_nodes / game._select_action.
2026-09-05 (pedido do usuário: "os ícones não dão a entender o que eles
realmente são"): os quatro antigos (feint/capturar/profanar/interromper.png)
eram quatro PINTURAS na mesma moldura roxa — a 70px, num celular em
movimento, empatavam em cor e em silhueta e só o detalhe distinguia, que é
justo o que some nesse tamanho. Os novos foram escolhidos por SILHUETA
ÚNICA, cada um de um pack diferente de ui/icones/classes|diversos:
  feint     -> máscara (druida 33)      — máscara = blefe, universal
  capture   -> seta subindo (buff 46)   — o mais fraco dos quatro, ver nota
  profane   -> caveira (necromante 1)
  interrupt -> espadas cruzadas (undead 15)
Os arquivos antigos continuam na pasta, sem uso, pra comparação.

O ícone sozinho não resolve: quem separa os quatro de relance é o ANEL DE
COR + o selo de forma no canto, ver scripts/ui/action_button_accent.gd.
```

<a id="bloco-14"></a>
## `bloco-14`

```
2026-09-08: acao_sabotar.png (novo, feito no PixelLab) substitui a caveira
acao_profanar.png — o verbo do botão já é SABOTAR (ver
arcane_feint_match.gd RITUAL_LABELS) e o par do menu de contexto
(tower_action_pair_row.gd) já usava o novo.
```

<a id="tower-variants"></a>
## `TOWER_VARIANTS`

```
VARIANTES DE TORRE (2026-08-31) — pedido do usuário: dar builds diferentes
sem mexer no ritmo de feint/interrupt. Cada variante é um SIDEGRADE: muda a
ameaça, não o poder — a "vazão" total delas bate.

ONDE SE ESCOLHE (mudou em 2026-09-04): no LOADOUT, antes da partida — uma
variante por arquétipo, e ela vale a partida inteira. Antes disso a escolha
era feita DENTRO da partida, em construir e evoluir; os dois pontos saíram
(o flyout do dock e o "virar variante" do upgrade). O motivo é identidade:
comprometer a build antes é o que faz "glass cannon" e "tank" serem
escolhas de verdade, e o que deixa o oponente ler você pelo que você
constrói. Ver MatchConfig.player_tower_variants.

Uma torre sem entrada aqui simplesmente não tem variante — o reforço nasce
cru, como antes do sistema existir (é o caso da IA e do evento de mapa).

Campos por variante (todos opcionais — quem não aparecer não muda nada):
 - "label"/"icon": texto curto e emoji do selo na base da torre.
 - "icon_path"/"desc": PNG e frase da variante no cartão do loadout e do
   codex (ver ProgressionCatalog.variant_icon_path/variant_desc). Mesmo
   pacote de ARCHETYPE_ICONS. Sem "icon_path" o cartão herda o ícone do
   arquétipo.
 - "hp_scale": multiplica a vida do reforço que a torre cospe por beat
   (ver TowerSystem._spawn_tower_reinforcements -> troop["variant_hp_scale"],
   aplicado em TroopCombat._troop_max_hp).
 - "move_speed_scale": multiplica a velocidade de marcha do reforço
   (TroopMovement já lê troop["move_speed_scale"], só passamos o valor).
 - "behavior": string guardada em troop["variant_behavior"] pra um
   segundo passo ligar o pathing (MURALHA fica na frente dos aliados,
   PÓLVORA desvia de briga). HOJE não muda pathing — só fica registrado.
 - "death_blast_damage"/"death_blast_radius": reaproveitam o sistema de
   estouro do Diabrete (ver TroopAbilities._explode_dying_troop). Gravados
   por-instância em troop["death_blast_*"]; dano é FLAT (não escala com
   nível), raio em grids. "polvora_burst" troca o VFX pro PolvoraBurst.

Atualização 2026-09-24: a MURALHA do `melee_base` agora tem `hp_scale 1.5`
(vida +50%), no lugar de 2.0 (vida dobrada). A descrição do cartão de BUILDS
e do CODEX também informa o bônus de 50%.
```

<a id="bloco-16"></a>
## `bloco-16`

```
PÓLVORA — o nome já diz: explode. Corpo frágil e rápido, mas quando
morre estoura em área e machuca quem matou. Chaff que pune.

Rebalanceada em 2026-09-02 e novamente em 2026-09-30. Mantém metade da
vida e marcha a 2×; sua função é correr para dentro da formação inimiga e
trocar a própria vida por dano em área. O dano agora escala por nível da
torre em 20/30/40/50 (2026-10-01; antes 20/35/50/65, que entrava 10x maior por cair no DAMAGE_SCALE) (valor efetivo de HP; veja `DAMAGE_SCALE`), e o raio é
2,25 células. Cada inimigo dentro do raio recebe o dano completo, não só
quem deu o golpe final. Não aplica queimadura nem empurrão. O anel da
explosão acompanha esse mesmo raio. Números flutuantes de dano são uma
opção separada (`DANO TROPAS`) e começam desligados.
```

<a id="bloco-17"></a>
## `bloco-17`

```
ENTULHO (2026-09-02) — 3a variante do Bastiao. O corpo nao some
limpo: fica atravancando a lane por poucos segundos (ver
TowerVariantEffects.drop_debris / debris_blocks). O usuario aprovou
COM a ressalva de que a duracao tem que ser CURTA — bloqueio longo
engasga a marcha do jogo inteiro, que foi o motivo de PROVOCADOR e
CARREGADOR terem sido descartados na mesma conversa. 2s atrasa uma
leva; nao fecha a lane.
```

<a id="bloco-18"></a>
## `bloco-18`

```
GEMEOS (2026-09-18) — a 4a variante do PORRADA. A vaga era da
FALANGE, que o usuario mandou pro slot ESPECIAL: "existe a muralha e
falange... elas sao quase uma redundancia". As duas eram "o corpo que
aguenta"; com a FALANGE fora, a vaga virou o unico eixo de
QUANTIDADE do jogo.

A leva inteira sai em DOBRO, cada corpo com metade da vida
(hp_scale 0.5). Quem duplica e TowerReinforcements, repetindo a lista
de niveis da batida — do mesmo jeito que o JUNTAR (WaveHold) faz com
a leva segurada. Repetir a lista, em vez de mexer no
TOWER_PULSE_BATCH, mantem o desencosto dos irmaos pelo sibling_index:
o gemeo nasce AO LADO, nunca em cima.

Mesma vida total da tropa comum, espalhada em dois corpos: ganha
vaga de briga e pressao de numero, perde pra dano em area e pra
qualquer coisa que execute (GUME) ou pontue por corpo.
```

<a id="bloco-19"></a>
## `bloco-19`

```
ELITE (melee_especial). O FLANQUEAMENTO da tropa elite NÃO é mexido por
nenhuma das duas — ele é automático pelo tipo da tropa (ver
TroopMovement._start_flank_maneuver, gatilho por slot "melee_especial").
As variantes só mudam o corpo: uma suga vida, a outra bate mais forte.
Ordem ESCOLTA -> GUME (2026-09-02): igual aos outros 3 arquétipos, a
primeira variante é a de aguentar e a segunda a de matar.
```

<a id="bloco-20"></a>
## `bloco-20`

```
ESCOLTA — rebalanceada 2026-09-02 (pedido do usuário: "pra que dois
tanks? se eu quiser tank eu faço MURALHA" — hp_scale 1.7 era só uma
Muralha mais fraca, sem identidade própria). Trocou tank por
VAMPIRISMO: cura em cima do próprio dano que causa (ver
"variant_lifesteal" em TroopCombat._lifesteal_heal_amount) — ela não
aguenta apanhar parada, ela se sustenta flanqueando e batendo. Soma
com o lifesteal de tipo se o herói já tiver um (ex.: Ghost do
Vampiro), então essa combinação vira a mais "vampírica" do jogo.
```

<a id="bloco-21"></a>
## `bloco-21`

```
SOMBRA (2026-09-02) — ao entrar no alcance da torre inimiga, a elite
fica 2 segundos sem ser mirada e aparece com 50% de alpha. Furtividade
contra ARTILHARIA, nao invencibilidade: tropa inimiga ve e bate nela
normalmente. Casa com o flanqueamento automatico do slot — ela chega na
lateral inteira. Também anda/ataca 30% mais rápido, mas nasce com 15% menos
vida.
```

<a id="bloco-22"></a>
## `bloco-22`

```
CARRASCO (2026-09-02) — executa quem ja esta muito ferido em vez de
gastar mais um ciclo de ataque no fiapo de vida (ver
TowerVariantEffects.execute_overkill). NAO usa "decapitate_level" do
registry: aquilo e a cabeca do Vampiro sobrevivendo ao golpe letal,
mecanica oposta a esta.
```

<a id="bloco-23"></a>
## `bloco-23`

```
Sniper de verdade: mira a MAIOR ameaça no alcance — tropa
"especial" primeiro, depois nível 3 > 2 > 1, e vida como
desempate. Sobrepõe o "highest_hp" do arquétipo alcance (ver
TowerSystem._tower_fire_once, case "threat").
```

<a id="bloco-24"></a>
## `bloco-24`

```
COBERTURA (2026-09-18) — a defensiva do slot DISTANCIA, na vaga da
ATOLEIRO. Duas coisas aconteceram no mesmo pedido do usuario: "esse
range que estava no ATOLEIRO eu quero padrao pra tropa Alcance, ou
seja tamo mudando a raiz da tropa" + "no lugar dele vamos colocar uma
variante defensiva".

Com o alcance virando raiz (ver TroopReach.RANGED_SLOT_RANGE), a
variante nao pode mais valer por distancia — todo mundo do slot
atira de longe agora. Entao ela vale pelo ALVO: INTERCALA os
disparos. Um tiro no inimigo, o seguinte no aliado mais a frente da
propria faixa, que ganha uma carga de escudo (o mesmo "shield" do
Escudo de Pedra: engole um golpe INTEIRO, ver
TroopCombatDamage._apply_armor_defense).

Metade do DPS em troca de blindar a linha de frente. A vez do aliado
so e gasta quando existe alguem na frente pra blindar: sem ninguem,
o tiro segue no inimigo e a vez fica guardada — a variante nunca
"perde turno" atirando no vazio. Teto de 2 cargas
(TroopRangedFire.COVER_SHIELD_MAX_STACKS): ela renova protecao, nao
empilha vidas extras.

E a terceira perna da build tank que o usuario desenhou: PORRADA
muralha + ESPECIAL falange + ALCANCE cobertura.
```

<a id="bloco-25"></a>
## `bloco-25`

```
HISTORICO — a ATOLEIRO (2026-09-02 a 2026-09-18). Era um sniper com
gosma: range_mult 2.0, dano 0.2, cadencia 2x lenta, poca de
"goo_duration" e target_mode "farthest" (mirava o inimigo mais FUNDO
do alcance, ao contrario de toda tropa comum). Saiu inteira em
2026-09-18: o alcance dela virou o alcance PADRAO do slot e a vaga
virou a COBERTURA. O encaixe generico de "target_mode" na variante
continua vivo em TroopTargeting, sem dono no catalogo.
```

<a id="bloco-26"></a>
## `bloco-26`

```
Rebalanceada 2026-09-02 (pedido do usuário: "do que adianta andar
rápido e morrer pra torre... AVANÇO tem que combinar com AVANÇO —
se eu combinar Pólvora e Avanço eu consigo botar pressão... seria
dar mais dano, bater mais rápido"). Antes só tinha cadência
(attack_interval_mult) e dano de núcleo — nenhum bônus no dano do
GOLPE, então ela nunca doía mais que a Fortaleza, só morria mais
rápido pra tentar. "attack_mult" entrou pra valer a pena de verdade:
1.5x dano x cadência 0.7 (dispara a cada 70% do tempo) dá ~2.1x o
DPS bruto da Fortaleza. HP baixo continua de propósito (glass
cannon, combina com a variante PÓLVORA do Bastião pra pressão
combinada) — o consolo se ela morrer no meio do caminho subiu de
+2 pra +3 no dano de núcleo.
```

<a id="bloco-27"></a>
## `bloco-27`

```
CISAO (2026-09-02) — o bloqueador morre e vira dois corpos menores:
o inimigo precisa mata-lo duas vezes pra destravar a lane. Reusa
"split_on_death"/"split_hp_ratio" do Slime (o teto por geracao de
_split_dying_troop continua valendo, entao nao vira bola de neve).
```

<a id="bloco-28"></a>
## `bloco-28`

```
FALANGE na ESPECIAL (2026-09-18) — veio do PORRADA, onde o usuario
apontou a redundancia com a MURALHA. No bloqueador ela muda de
regra: nao vale mais so pro proprio corpo, e a AMARRA da lane.
Enquanto esta especial esta viva, ela ENGOLE
"phalanx_damage_share" (30%) de todo golpe que os aliados DAQUELA
LANE levam, onde quer que estejam (ver troop_phalanx_aura.gd). Uma
aura com raio foi tentada e descartada no mesmo dia: a especial e
lenta e fica atras, nunca estava perto de ninguem.

Por que no ESPECIAL e nao no PORRADA: a especial ja e o bloqueador
unico da lane (1 vivo por lane, HP alto), entao "a peca em volta de
quem a linha se forma" e ela por definicao. E la a redundancia some —
o eixo do slot vira FORTALEZA (vida bruta) / AVANCO (agressivo) /
ECO DE GUERRA (outra lane) / FALANGE (defesa em grupo). E o pool de
vida da lane tem um preco real: matar a falange primeiro derruba a
lane inteira de uma vez.

A varredura NAO roda por golpe nem por frame: 2 Hz em TroopCombat,
guardando o mapa {"time|lane": falange}. O golpe so faz uma busca de
chave. A fatia sai ANTES da defesa da vitima, no mesmo ponto do
desvio do Chefe Slime.

Substituiu o PORTALANTE, apagado no mesmo dia (ver
bloco-28-historico).
```

<a id="bloco-28-historico"></a>
## `bloco-28-historico`

```
HISTORICO — o PORTALANTE (2026-09-02 a 2026-09-18, antes chamado
ESTANDARTE). A especial media a ameaca liquida das faixas e
atravessava de portal pra mais ameacada, com animacao propria
(troop_portalante.gd + effects/portalante_shift.gd) e uma excecao na
trava de faixa (TroopBandLock). Apagado a pedido do usuario pra abrir
a vaga da FALANGE; sairam junto os arquivos, as flags portal_*, o
estado "portal_moving" no visual/render/pareamento. O bonus de
estandarte (TowerVariantEffects.banner_bonus) ja estava MORTO antes
disso: ele procurava variant == "estandarte", nome que sumiu do
catalogo quando a variante virou PORTALANTE — e seguia varrendo
game.troops por torre e por batida sem nunca achar nada. APAGADO em
2026-09-18 (banner_bonus + apply_banner + a chamada em
TowerReinforcements); ver docs/notas/towers__tower_variant_effects.md
#banner-bonus-historico.
```

<a id="tower-variant-default"></a>
## `TOWER_VARIANT_DEFAULT`

```
Variante PRÉ-SELECIONADA no seletor de construção (o jogador ainda alterna
com um 2º clique no arquétipo antes de plantar). NÃO é o valor efetivo de
uma torre sem escolha: IA, tutorial, torre neutra e torre de evento não
escrevem em game.tower_variants, então _tower_variant_key devolve "" pra
elas e o reforço nasce idêntico ao de antes do sistema existir.
```

<a id="polvora-blast-damage-by-level"></a>
## `POLVORA_BLAST_DAMAGE_BY_LEVEL`

```
Dano do estouro da PÓLVORA por nível da torre que envia cada reforço:
20/30/40/50 HP (2026-10-01). Já é vida efetiva: o estouro divide por DAMAGE_SCALE antes do _damage_group. Sobrescreve o valor de fallback da variante antes de aplicar
os modificadores ao reforço (ver TowerSystem._spawn_tower_reinforcements).
O quarto nível existe para o Altar/Forja central.
```

<a id="tower-shooter-pairs"></a>
## `TOWER_SHOOTER_PAIRS`

```
Torres com DOIS atiradores lado a lado — hoje só a Torre_Orc_Alcance
(dois goblins de lança, um em cada grid do pedestal). Cada par liga o
marcador Area2D de onde o projétil sai ao nó do corpo que atira dali, os
dois desenhados pelo usuário dentro de torre1/NivelX na cena da torre.
A torre ALTERNA entre os pares a cada tiro em vez dos dois dispararem
juntos (pedido do usuário, 2026-08-21) — ver _tower_take_shooter.
Torre sem esses nós no nível visível não muda em nada: continua saindo do
centro da célula e sem animação de corpo (ver _tower_fire_once).
2026-08-27: a Torre_Orc_Alcance deixou de ter os 2 OrcHunter alternando —
agora é 1 Golem só (StoneGnoll, ver orc_tower.gd/_orc_boulder_fire), então
sobrou só o par "Golem". Continua sendo uma LISTA (não um par fixo) porque
uma torre futura de 2+ atiradores de verdade ainda pode usar isto.
```

<a id="orc-brute-stats"></a>
## `ORC_BRUTE_STATS`

```
Brutamontes do ORC especificamente (melee_especial, ver _orc_brute_punch
em tower_system.gd), pedido do usuário 2026-08-22: "só Orc e Vampire" —
depois que a elite melee do Vampire (Caveira) passou a causar dano de
verdade, o Brutamontes do Orc era o único arquétipo elite ainda sem
nenhum dano direto. Em vez de copiar a caveira à distância, ele soca o
inimigo mais perto (empurra + atrasa o próximo golpe, ver
TOWER_STAGGER_PUSHBACK/_DELAY/_apply_tower_stagger, que já existiam mas
nunca tinham chamador) — identidade de bruiser/controle, diferente do
projétil do vampiro. O buff de arma no aliado mais próximo continua
igual, isto é um EXTRA, não substitui nada. Natureza/ReinoHumano/Slime
(que compartilham TOWER_SUPPORT_STATS.melee_especial com o Orc)
continuam só com o buff — pedido explícito do usuário pra não mexer
nesses três.

DANO SUBIDO em 2026-08-30 (2/3/4 -> 3/5/7), pedido do usuário junto da
Fúria: "deixe o suporte que já temos que eu gostei, mas adicione um dano
a mais". A ideia dele de torre-que-bufa fica de pé, mas as duas torres de
suporte do Orc estavam entregando MENOS dano direto que as torres de
qualquer outro exército, e ele briga com duas torres contra as quatro dos
outros. A escada também ficou mais íngreme de propósito (+2 por nível em
vez de +1): evoluir a torre elite tem que valer o ouro.
```

<a id="tower-footprints"></a>
## `TOWER_FOOTPRINTS`

```
Espaço reservado no grid por arquétipo (largura, altura em células) —
decidido em 2026-08-20: TODA torre reserva 2 de altura desde a construção
no nível 1, mesmo que o sprite ainda seja pequeno; assim o nível 3 pode
crescer visualmente sem nunca esbarrar em outra torre. Largura é o único
eixo que varia por arquétipo. A altura 2 cabe exatamente numa zona de
construção (TOWER_ROWS = [0,1] ou [4,5], ver _tower_zone_base_row).
```

<a id="tower-single-cell-at-level-1"></a>
## `TOWER_SINGLE_CELL_AT_LEVEL_1`

```
Quanto da reserva a ARTE realmente preenche hoje — diferente do footprint
acima, que é só o espaço bloqueado no grid. As duas melee nascem ocupando
UMA célula e só ficam com duas a partir do nível 2; alcance e especial já
nascem com as duas. É essa diferença que decide em qual das duas linhas da
zona o pé da torre pode parar (ver _tower_foot_cell).
```

<a id="vampire-grave-stats"></a>
## `VAMPIRE_GRAVE_STATS`

```
Torres do Vampiro (2026-08-21): em vez do genérico escudo/arma que todo
outro herói usa (TOWER_SUPPORT_STATS) ou dano puro (TOWER_ARCHETYPE_STATS),
as 4 torres do vampiro ganharam identidade própria depois que a arte
(lápides/caixões/núcleo de runas) ficou pronta — ver _tower_fire_once,
_tower_support_fire e _tower_stats, todos com um branch
`_hero_id_for_team(owner) == "vampire"` antes de cair no fluxo genérico.
Os outros 5 heróis (Orc incluso) não são afetados.

melee_base ("Lápides" -> Chamado dos Mortos, ver _vampire_grave_fire):
NERF 2026-09-08 (pedido do usuário: "1 zumbi por turno, sem cooldown, e do
MESMO nível da torre" — correção do mesmo dia: "estava nascendo 2, é pra
nascer só 1"). A torre deixou de correr num relógio contínuo em segundos e
passou a invocar UMA vez por virada (ver BeatCycle.start_beat ->
TowerCombat._vampire_grave_beat_fire, e o skip dela em TowerCombat.
_update_tower_attacks) — sempre 1 zumbi ("members" não escala mais por
nível), mas nascendo no visual_level da PRÓPRIA torre (ver
_vampire_grave_fire), então uma torre nível 3 sobe 1 zumbi nível 3 aqui +
1 zumbi nível 3 separado no reforço normal de batida (_spawn_tower_
reinforcements, inalterado). Continua também golpeando: "damage" no
inimigo mais perto da torre dentro do alcance padrão, aplicado pela mão
fantasma (Fantasma_Lapide.tscn, ver _vampire_grave_strike) quando a
animação chega no golpe de verdade, não no instante em que a rajada
dispara.
```

<a id="vampire-revive-walk-in-duration"></a>
## `VAMPIRE_REVIVE_WALK_IN_DURATION`

```
O alcance próprio da lápide (VAMPIRE_GRAVE_RANGE, 3 grids) saiu na
padronização de alcance de 2026-08-30: ela usa o quadrado do arquétipo
melee_base como toda torre (ver TOWER_RANGE_CELLS).
Duração fixa da caminhada "walking_in" (ver _move_troops) — precisa somar
com a animação de morte (~0.4-0.9s, varia por tipo) e ficar abaixo do
cooldown mais rápido entre as torres que revivem (núcleo de runas nível 3
= 1.3s). 0.5s deixa uma margem confortável mesmo pro tipo mais lento.
```

<a id="vampire-mist-stats"></a>
## `VAMPIRE_MIST_STATS`

```
melee_especial ("Caixão elite" -> Emboscada, ver _vampire_mist_fire):
pulsa numa névoa de área (2 grids fixos, não usa o range genérico de
melee_especial) só contra inimigo — SEM buff nos aliados (removido
2026-08-27, pedido do usuário: "vamos remover o buff de força dessa
torre, não vai ter"). O cultista reza + caixão abre + névoa verde acende
(telegraph), e só depois disso 1 unidade de cada grupo inimigo capturado
recua e o caixão troca pra vazio no instante em que um esqueleto nasce em
"Tiro1" e corre até o mais perto, "damage" no impacto — ver
_vampire_cultist_ritual/_vampire_unleash_cultist/_vampire_launch_skeleton
em vampire_tower.gd.
O alcance próprio da névoa (VAMPIRE_MIST_RANGE, 3 grids + os recortes
assimétricos de esquerda/direita) saiu na padronização de 2026-08-30: hoje
é o quadrado do arquétipo melee_especial, ver TOWER_RANGE_CELLS e
VampireTower._vampire_mist_trigger_rect.
Dano rebalanceado 2026-08-24 (3/4/6 -> 3/6/10, pelo mesmo motivo do
TOWER_SUPPORT_STATS acima): dobrar de dano custando 3x o preço fazia o
jogador preferir sempre construir outra torre.
```

<a id="vampire-ranged-stats"></a>
## `VAMPIRE_RANGED_STATS`

```
alcance ("Caixão arremessado", ver _vampire_ranged_fire): o caixão escolhe
uma tropa, alterna o pouso entre o grid dela e 2 grids à frente, e aplica
dano e lentidão somente nela. A névoa visual não afeta tropas vizinhas.
As constantes de duração e tiques moram em projectile_caixao_vampire.gd.
"shot_cooldown" (2026-08-21, pedido do usuário) é a cadência da TORRE, não
de cada marcador — nível 3 só dispara UM marcador por rajada (ver
_vampire_ranged_fire), alternando "tiro1"/"tiro2" a cada rajada. Com
cooldown 1.0s, cada marcador individual acaba disparando a cada 2s, os
dois com 1s de diferença entre si — exatamente como pedido.
```

<a id="vampire-special-stats"></a>
## `INFERNAL_SPECIAL_STATS`

```
⚠ DONO: apesar do prefixo VAMPIRE_, o Núcleo de Runas é a torre ESPECIAL
do INFERNAL (Zarak) desde a troca de 2026-08-27 — ver o branch
`hero == "infernal" and slot == "especial"` em tower_combat.gd. A
especial da Velara é o Olho do Beholder (VAMPIRE_BEHOLDER_* em
infernal_tower.gd). As duas trocaram de exército e só os NOMES ficaram
para trás.
especial ("Núcleo de runas", ver _infernal_special_fire): dispara uma
rajada de N caixões (um por Area2D "tiroN" na cena, escalonados a 0.1s,
ver INFERNAL_SPECIAL_SHOT_STAGGER) e, na mesma batida, tenta ressuscitar o
último inimigo morto como aliado (nasce no Area2D "revive", ver
_vampire_try_revive). Os dois eventos correm sempre juntos porque o
usuário pediu o MESMO cooldown pros dois em cada nível.
NERF 2026-08-29: 3/5/7 -> 1/2/3 tiros.

A torre nao foi mexida — o CAMPO encolheu debaixo dela. Cada tiro mira um
inimigo DIFERENTE (regra de 2026-08-22, ver _infernal_special_fire), o que era
a correcao certa quando havia ~20 corpos em campo: 7 tiros acertavam um terco
do exercito. Depois do corte de spawn (ver TOWER_PULSE_BATCH) sobraram 4 a 6
corpos, e "um tiro por inimigo distinto" virou "TODOS os inimigos, toda
rajada, a cada 1.3s". A trava que impedia o abuso passou a garantir o wipe.

O alvo do numero novo e acertar cerca de METADE dos presentes, que e o que ela
fazia antes em proporcao. Se o spawn voltar a crescer, este numero sobe junto.

LICAO PRA PROXIMA: toda habilidade que acerta VARIOS alvos foi calibrada com o
campo cheio. Splash, target_mode "all" e rajadas multi-alvo sao todos suspeitos
do mesmo desequilibrio — o dano nao mudou, a fracao do exercito atingida e que
foi de um pedaco pro total.
```

<a id="orc-cave-pull-duration"></a>
## `ORC_CAVE_PULL_DURATION`

```
especial do orc ("Entrada da Caverna", ver _orc_cave_fire): puxa o grupo
inimigo mais perto da boca da caverna (o ÚLTIMO ponto do Path2D que o
usuário desenhou no avental "terreno", ver orc_cave_path.gd) pra
dentro — sem dano, só desaparece como se tivesse entrado. O alcance NÃO é
um raio a partir da boca: é o próprio footprint da torre (TOWER_FOOTPRINTS
["especial"], 3x2 = 6 células) esticado TOWER_RANGE_CELLS pra fora em TODA
volta (ver _orc_cave_trigger_rect) — pedido do usuário 2026-08-21: "ela
ocupa 6 grids, o range dela é 2 grids depois dela, ao redor dela toda".
Não usa o alcance genérico de 170 do arquétipo "especial" (esse era do
Arcano antigo). Cooldown cai por nível (também pedido do usuário),
aplicado em _tower_stats em vez do cooldown_multiplier genérico de
TOWER_ARCHETYPE_STATS.
A margem própria da caverna (ORC_CAVE_MARGIN) saiu na padronização de
2026-08-30 — ela já era "footprint esticado", que virou a regra de toda
torre; hoje o retângulo dela é TOWER_RANGE_CELLS["especial"] direto (ver
OrcTower._orc_cave_trigger_rect).
Fallback só pra quando outro_duration não foi calculada (não deveria
acontecer — _orc_cave_fire sempre calcula pela distância real, ver
_move_troops). A duração de verdade é distância / TROOP_SPEED, pra andar
na mesma velocidade da marcha normal em vez de um puxão instantâneo.
```

<a id="orc-cave-stats"></a>
## `ORC_CAVE_STATS`

```
Rebalanceada 2026-08-24 (cooldown 6/4.5/3 -> 6/3.5/2): puxar só duas
vezes mais rápido não pagava os 125 de ouro do nível 3.
"pulls" (também 2026-08-24): quantas TROPAS o nível 3 puxa por rajada —
tropas, não grupos (a caverna sempre separou 1 membro do grupo, ver
_split_single_member em _orc_cave_pull_one). As duas NÃO saem juntas:
a segunda vem ORC_CAVE_SECOND_PULL_DELAY depois, senão as duas andam
coladas pra boca e encavalam uma na outra — pedido do usuário.
Nerf 2026-08-31 (pedido do usuário: a caverna estava "engolindo praticamente
o exército inteiro" no nível 3): "pulls" fixo em 1 nos 3 níveis — o nível 3
puxava 2 tropas por rajada (ver ORC_CAVE_SECOND_PULL_DELAY), agora só o
cooldown continua diferenciando os níveis. Cooldown também subiu (2ª
passada do nerf, mesmo pedido: 6.0/3.5/2.0 -> 7.0/6.5/5.0) — a cadência do
nível 3 (a cada 2s) ainda dava a sensação de "puxar vários juntos" mesmo
puxando só 1 por vez.
Reintroduzido 2026-09-18 (pedido do usuário, torre "torta e bugada" — ver
também troops__troop_visuals.md#entering-cave): "pulls" volta a escalar por
nível — 1/2/3 —, mas desta vez ORC_CAVE_SECOND_PULL_DELAY sobe de 0.6s pra
5s (era o culpado do nerf de 2026-08-31: 0.6s fazia os puxões extras saírem
quase colados, "matando tudo"). Cooldown de disparo pedido: 7.0/5.0/5.0
(nível 2 desceu de 6.0 pra 5.0, igualando o 3).

BUG achado no mesmo dia (o motivo real de "puxa um monte mesmo no nível 1,
cooldown rápido"): a RÉGUA (tower_baseline_tuning.gd, ver
towers__tower_state.md#bloco-19b) sobrescrevia stats.cooldown pra um valor
FIXO de 2.4s (especial_cooldown) pra QUALQUER torre especial de herói —
inclusive a Caverna — e o `return stats` dela saía ANTES do bloco
`hero == "orc" and slot == "especial"` deste arquivo sequer rodar. Ou seja,
o nível da torre nunca influenciava o cooldown de verdade: sempre 2.4s,
puxando 3x mais rápido que o nível 1 devia. Corrigido movendo o ramo do orc
pra ANTES do `if BASELINE.applies(hero)`, igual o caso da torre neutra
capturada logo acima.
```

<a id="infernal-curse-damage-mult"></a>
## `INFERNAL_CURSE_DAMAGE_MULT`

```
Torres do Infernal (2026-08-22): tema "maldição", diferente da necromancia
do Vampiro (invocar/reviver) e do puxão do Orc — aqui a identidade é
MARCAR o alvo (status "amaldicoado", ver TroopCombat._damage_group /
_prune_expired_status) pra amplificar TODO dano que ele receber depois,
de qualquer fonte (torre ou tropa), enquanto durar. Recompensa focar fogo
no mesmo alvo em vez de espalhar dano.

melee_base ("Altar do Demônio"): não veste aliado como o Bastião genérico
— mira o INIMIGO mais próximo dentro do alcance de melee_base, aplica a
maldição e desfere um golpe direto nele (ver _infernal_altar_fire).
```

<a id="infernal-altar-stats"></a>
## `INFERNAL_ALTAR_STATS`

```
"cooldown" (2026-08-23, pedido do usuário: "diminuiu o cooldown dela de
tiros, tá lenta demais") — antes o Altar caía no fallback genérico de
melee_base (1.0s fixo, ver tower_system._tower_stats), o mesmo de
qualquer Bastião. Cadência própria, mais rápida, cai por nível.
A maldição SAIU daqui em 2026-08-24 (pedido do usuário: "ela já está
atirando uma fireball"). O Altar virou o que sempre pareceu na tela —
dano direto, rápido, sem marca nenhuma. "curse_duration" ficou porque o
Olho do Beholder (especial) ainda lê este mesmo número, ver
_vampire_beholder_fire.
Recalibrado 2026-08-27 (pedido do usuário: "está muito rápida do jeito
que está") — subiu um pouco em cada nível (0.6/0.5/0.4 -> 0.85/0.7/0.55),
continua mais rápida que o fallback genérico de 1.0s, só não tão
metralhadora quanto ficou depois do ajuste de 2026-08-23.
```

<a id="infernal-imp-stats"></a>
## `INFERNAL_IMP_STATS`

```
alcance ("Diabrete"/Imp): o sopro visual mira um único alvo por disparo,
com chance crescente por nível de amaldiçoá-lo. Alcance PRÓPRIO — não usa o "range" genérico
de game.TOWER_ARCHETYPE_STATS["alcance"] (140px, o mesmo de todo outro
herói) porque um sopro contínuo com esse alcance e sem cooldown seria
bem forte demais; 2 grids (CELL=32) é curto de propósito, cadência baixa
(INFERNAL_IMP_COOLDOWN) compensa em volume de tiro, não em distância.
```

<a id="infernal-imp-cooldown"></a>
## `INFERNAL_IMP_COOLDOWN`

```
O alcance próprio do Diabrete (INFERNAL_IMP_RANGE, 2 grids) saiu na
padronização de 2026-08-30: ele usa o quadrado do arquétipo "alcance"
como todo mundo. O que segura o sopro contínuo agora é só a cadência
(INFERNAL_IMP_COOLDOWN) e o meio-dano de _infernal_imp_fire.
"Sem cooldown" de verdade spawnaria uma cena de partícula nova todo
frame (60/s) — caro à toa e vira ruído visual, não sopro. 0.18s ainda lê
como contínuo (o próximo sopro já nasce antes do anterior sumir de todo,
ver o fade em infernal_dragon_breath.gd) sem reinstanciar a cena a cada
frame.
NERF 2026-09-02 (pedido do usuário: "diminua o atk speed dela 3x"):
0.18 -> 0.54. O sopro visual continua amplo, mas desde 2026-09-16 cada
disparo acerta somente o alvo escolhido; a cadência não mudou.
```

<a id="infernal-cauldron-stats"></a>
## `INFERNAL_CAULDRON_STATS`

```
melee_especial ("Fornalha de Ossos", 2026-08-27 — era a estante de
livros/"Ossos Amaldiçoados" salva de 4 projéteis, reaproveitada pra outro
exército; ver _infernal_cauldron_fire em infernal_tower.gd): virou um
caldeirão fervendo. Continua sem ser torre de suporte (mira INIMIGO,
igual à melee_base do Infernal), mas a identidade agora é ACELERAR
STACK de fogo (ver BURN_MAX_STACKS em troop_combat.gd) — cada borbulha
que acerta já acende o alvo com 2 stacks de uma vez (duas chamadas de
troop_system._apply_burn seguidas, ver _infernal_cauldron_hit), o que
por si só já dispara o pulo pro vizinho que o sistema de stack genérico
faz sozinho a partir do 2º stack. O Demônio acende, a Fornalha acelera,
o Beholder espalha em área, o Diabrete executa quem já tá com stack alto.

"shots": quantas borbulhas por rajada — o que escala por nível é
COBERTURA (mais alvos/mais chances de espalhar), não dano bruto por
borbulha (mesma regra do Olho do Beholder, ver
VAMPIRE_BEHOLDER_MAX_TARGETS_BY_LEVEL em infernal_tower.gd).
"burn_damage"/"burn_duration": MORTAS desde 2026-08-29 (o usuário tirou o
burn desta torre) e continuam mortas — ninguém lê estas duas chaves. Não
apaguei porque a tabela é editada à mão e o resto do arquivo lê outras
chaves dela. A queimadura VOLTOU em 2026-09-05, mas só pela POÇA DE LAVA
no chão e com números próprios, noutro lugar: pool_burn_damage/
pool_burn_duration em res://tuning/infernal_cauldron_pool_tuning.tres.
Mexer aqui não muda nada; mexa lá.
BUFF 2026-09-02 (pedido do usuário: "single target e mto baixo o dano e
devagar... pode duplicar o dano tb"): "damage" dobrou de 1 -> 2 em todo
nível — continua sendo por-borbulha (a rajada inteira escala em "shots",
não aqui). Ver o cooldown /3 em TowerSystem._tower_stats (branch
hero=="infernal" and slot=="melee_especial") pro atk speed triplicado.
NERF 2026-09-05: "damage" MORREU junto com "burn_damage"/"burn_duration" —
ninguém lê mais nenhuma das três. A Fornalha não causa mais dano de impacto
("vamos tirar o dano pontual dela"); o único dano dela hoje é o DOT da poça
no chão, e o número dele mora em pool_dot_damage, em
res://tuning/infernal_cauldron_pool_tuning.tres. Mexer aqui não muda nada.

"shots" é a ÚNICA chave viva desta tabela, e é ela que carrega o nível
inteiro da torre: 1/2/4 borbulhas por rajada = 1/2/4 poças por rajada.
```

<a id="infernal-cauldron-projectile-scene"></a>
## `INFERNAL_CAULDRON_PROJECTILE_SCENE`

```
Borbulha de fogo (ver Projectile_Infernal_Borbulha.tscn/
projectile_infernal_borbulha.gd) — projétil único da Fornalha, os 3
níveis usam a mesma cena (quem muda por nível é a QUANTIDADE de
borbulhas por rajada, ver "shots" acima, não a borbulha em si).
```

<a id="orc-bastion-stats"></a>
## `ORC_BASTION_STATS`

```
Torre elite do Orc ("Furioso", melee_especial): equipa uma espada
persistente em cada aliado. WeaponBuffEffect1/2/3 representam os níveis da
torre e concedem +60/+80/+100% de dano no golpe normal. A espada não some
quando o grupo ataca ou sai do alcance; seu golpe visual e o dano real
acontecem juntos. Ao melhorar a torre, as espadas que ela já entregou
também sobem de nível, mesmo em tropas fora do alcance.

"charges" define quantos aliados novos recebem a espada por ativação:
1/2/3 nos níveis 1/2/3. A espada não altera o alcance nem a escolha do
alvo da tropa.
Bastião do Orc (melee_base, ver OrcTower._orc_bastion_fire) — pedido do
usuário 2026-08-26: "se eu não tenho tropa nenhuma, a torre fica
obsoleta". Ela parou de ser só suporte e passou a fazer dois atos NA MESMA
rajada (2026-09-02: eram alternados por fase, "mudança de planos" do
usuário tirou a alternância):
  - ESCUDO (1x nível 1/2, 2x nível 3): sai do node "Shield" (e "Shield2"
    no nível 3) da cena, mira o inimigo mais perto e ricocheteia entre
    vizinhos — "ricochets" saltos por nível (1/2/3), igual antes. Cada
    salto só alcança um inimigo a ORC_BASTION_RICOCHET_RANGE (1 célula) do
    alvo anterior e o próximo é SORTEADO entre os que estão nesse raio
    (pode voltar pra trás, não é "sempre o mais perto") — pedido explícito
    do usuário.
  - ARMOR (1x, todo nível): sai do node "Armor" da cena
    (support_projectile_scene, ver tower.gd), mira UM aliado, não
    ricocheteia, e veste o escudo de sempre (TOWER_SUPPORT_STATS.melee_base).
O dano de cada acerto (o primeiro inclusive) continua sendo
"ricochet_damage" de TOWER_SUPPORT_STATS.melee_base: é de propósito mais
fraco que TOWER_LEVEL_STATS, porque esta torre ainda bufa de graça na
outra metade do relógio (mesmo contrapeso de 2026-08-21).

"ricochet_damage" ENTROU AQUI em 2026-08-30 (mesmo pedido de "adicione um
dano a mais"). O número saía de TOWER_SUPPORT_STATS.melee_base (1/2/3),
que é COMPARTILHADO com Natureza e Reino Humano — e o usuário já pediu
explicitamente pra não mexer nesses. Como este dicionário é lido só pelo
Bastião do Orc (ver OrcTower._orc_bastion_attack), o valor daqui vence o
genérico e os outros heróis continuam exatamente como estavam.
```

<a id="bloco-49"></a>
## `bloco-49`

```
--- Torres do Slime (2026-08-26) --------------------------------------
Mesmo padrão das do Vampiro/Infernal: as 4 saem do fluxo genérico (ver o
despacho por `hero == "slime"` em TowerSystem._tower_fire_once/
_tower_support_fire/_tower_stats) e a lógica delas mora em
scripts/towers/slime_tower.gd. A identidade é a mesma das tropas —
dividir, corroer, grudar — só que vinda da defesa:

- melee_base "Poça Pegajosa": bate no inimigo mais próximo e aplica
  "corroido" por 3s (2026-10-01, substituiu o slow). Corroído recebe 20% a
  mais de dano; novos acertos renovam o tempo, sem stacks. Escudo e armadura
  continuam funcionando.
- melee_especial "Cuspidor Ácido": cospe no inimigo mais perto — dano +
  "corroido" por 3s (+20% dano recebido, sem stacks; escudo e armadura
  continuam funcionando).
  Não arma mais o aliado por cima disso (2026-08-28, mesmo motivo — era
  herança da elite melee do Orc): a identidade do Slime é tirar do
  inimigo, não dar ao aliado.
- alcance "Catapulta de Gosma": em vez do tiro único no alvo de mais HP,
  a bola estoura numa área — dano em todo mundo dentro do raio e poça no
  chão.
- especial "Núcleo Gelatinoso": artilharia que se REPRODUZ — acerta todos
  no alcance, gruda todos, e cospe slimes aliados novos a cada rajada
  (mesma porta do Chamado dos Mortos do vampiro, ver
  game.troop_system._spawn_reviving_troop).
```

<a id="slime-pool-stats"></a>
## `SLIME_POOL_STATS`

```
Poça Pegajosa (melee_base). O slow foi substituído em 2026-10-01 por
corrosão fixa: +20% de dano recebido por 3s, renovada a cada acerto. Não
há escala de duração ou stacks.

"shot_cooldown" (2026-08-30, nerf pedido pelo usuário): ela é a única
torre do Slime que acerta TODO MUNDO no alcance por rajada, mas disparava
na cadência genérica de 1.5s (a mesma de uma torre single-target) — ver
TowerSystem._tower_stats. Agora fica mais lenta que a cadência padrão,
e cai por nível como o resto (mesma direção da Catapulta/Núcleo).

Corrosão usa a duração fixa do status; cooldown continua escalando por nível.
```

<a id="slime-acid-stats"></a>
## `SLIME_ACID_STATS`

```
Cuspidor Ácido (melee_especial). Dano na mesma escada da névoa do
vampiro (3/6/10, ver VAMPIRE_MIST_STATS) pelo mesmo motivo dela: o nível
3 custa 3 torres novas, então precisa fazer ~3x o nível 1.

Buff 2026-09-01 (pedido do usuário: "esta injogável, dano baixíssimo"):
dano 3x (era 3/6/10) e cadência 2x mais rápida via "shot_cooldown" — sem
isso ela herdava o cooldown genérico de TOWER_LEVEL_STATS (1.5/1.0/1.0s,
ver TowerSystem._tower_stats, gate "hero == slime and slot ==
melee_especial").
```

<a id="slime-catapult-stats"></a>
## `SLIME_CATAPULT_STATS`

```
Catapulta de Gosma (alcance). "radius" em CÉLULAS (é medido por
TroopCombat._combat_distance, que trabalha em grid, não em pixel) —
diferente de "range", que é pixel. "shot_cooldown" substitui o cooldown
genérico da torre: ela bate em área, então dispara mais devagar.

Buff 2026-09-01 (pedido do usuário, "precisa ser um pouco melhor que a
base"): "goo_duration" dobrado (era 1.5/2.0/2.5). "shot_cooldown" voltou
pro valor original (chegou a ir pra metade, mas o usuário corrigiu: "não
é isso" — a cadência do TIRO1 continua a mesma de sempre; o disparo a
MAIS sai do Tiro2, na metade do intervalo, ver
SlimeTower._slime_catapult_fire).
```

<a id="slime-core-stats"></a>
## `SLIME_CORE_STATS`

```
Núcleo Gelatinoso (especial). "troop" é QUAL slime nasce naquele nível da
torre (n1 melee, n2 alcance, n3 elite). A Rainha mantém 1/2/3 slimes vivos
nos níveis 1/2/3 — ver SLIME_CORE_TROOP_LEVEL e SlimeTower._slime_core_fire. O cooldown fica na casa do triplo do normal,
igual ao cooldown_multiplier 3.0 do arquétipo especial genérico — ela
acerta o campo inteiro, não pode ser rápida.
```

<a id="slime-core-troop-type"></a>
## `SLIME_CORE_TROOP_LEVEL`

```
2026-09-21: a Rainha mantém uma ninhada de 1/2/3 tropas vivas nos níveis
1/2/3. Elas são sempre nível 2; o tipo vem de "troop" em SLIME_CORE_STATS.
Quando há baixa, o shot_cooldown vira o prazo até repor somente a vaga que
faltou. Antes: SLIME_CORE_TROOP_TYPE = "slime_cria" com "spawn" corpos por
rajada.
```

<a id="range-shape-by-hero"></a>
## `RANGE_SHAPE_BY_HERO` (2026-09-30)

Pedido do usuário: a especial do Vossan (relicário) não cura mais em área —
"fica vago e ruim de ler". Ela dispara uma POMBA que sai do baú e cura um
aliado, com o alcance da torre RÁPIDA (base). Só o formato do alcance muda:
o footprint 3×2 e o lugar da especial continuam. Lido por
`TowerGeometry._range_shape_slot`; vale pro tiro e pro contorno de alcance.
