# Notas de `scripts/towers/tower_support.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_support.gd — o suporte das torres melee_base/melee_especial (escudo com ricochete, buff de armadura/arma, rodízio de alvo), tirado de tower_system.gd no split de 2026-08-24
(o arquivo tinha passado de 2200 linhas, ver REFACTOR_NOTES.md).

`core` é a referência de volta pro TowerSystem (a fachada que junta os 4
módulos + o core, ver tower_system.gd) — usado sempre que este arquivo
precisa chamar algo que mora no core ou em outro módulo (ex.:
core._tower_level, core._fire_tower_projectile, core.support._apply_
weapon_buff). `game` é a referência de volta pro Node2D da partida —
mesmo padrão de sempre (troops, tower_nodes, etc. viram `game.<nome>`,
tropa/combate viram `game.troop_system.<nome>`). Chamadas a funções
deste PRÓPRIO arquivo continuam diretas, sem `core.`.
```

<a id="ricochet-max-grid-range"></a>
## `RICOCHET_MAX_GRID_RANGE`

```
Escudo (Bastião/melee_base, não-vampiro): depois de bufar o aliado (acima),
o MESMO escudo ricocheteia — literalmente o escudo do Capitão América —
atrás do inimigo mais perto ainda dentro do alcance da torre, causando
dano. Contrapeso pedido pelo usuário 2026-08-21: essa torre já bufa (veste
escudo) de graça, então o ricochete usa "ricochet_damage" de
TOWER_SUPPORT_STATS.melee_base — mais fraco que o dano normal de torre
(TOWER_LEVEL_STATS) pro mesmo nível, nunca os dois de graça. Sem inimigo
no alcance, o escudo só veste o aliado e não ricocheteia (sem som/dano).
RICOCHET_MAX_GRID_RANGE: o ricochete parte do ALIADO, não da torre — antes
media a distância a partir de `origin` (a torre) usando o alcance CHEIO
dela (`range_limit`), então o 2º salto do escudo podia ir longe demais,
quase até a borda do alcance da torre inteira. Pedido do usuário
2026-08-21: no máximo 3 grids a partir de onde o escudo pousou no aliado.
```

<a id="ricochet-range"></a>
## `ricochet_range`

```
2026-08-30: era minf(alcance da torre, cap). O alcance da torre deixou de
ser um raio (virou quadrado, ver TowerSystem._tower_reaches), então sobrou
só o cap — que sempre foi a regra de verdade deste 2º salto.
`: float` e não `:=` — `game` é Node2D, então `game.CELL` chega como
Variant e o inferidor não consegue tipar a multiplicação (o projeto
inteiro parava de compilar aqui, 2026-08-30).
```

<a id="pick-round-robin-ally"></a>
## `_pick_round_robin_ally`

```
Escolhe quem a torre de suporte (melee_base/melee_especial) mira: ordena
`indices` por posição (estável entre chamadas, já que `troops` pode
reindexar quando alguém morre) e avança 1 posição no rodízio daquela
torre a cada disparo. Antes, tanto "mais perto entre todos" quanto "mais
perto sem escudo" recaíam sempre no mesmo aliado — o mais perto nunca
muda de lugar, e quem está brigando é sempre "sem escudo" de novo assim
que o escudo é consumido — deixando o resto do grupo pelado enquanto a
torre "decorava" reforçando só a linha de frente. Rodar a lista garante
que cada aliado no alcance receba seu turno, mesmo que um deles já esteja
com o escudo cheio quando chega a vez dele.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Balanceamento 2026-08-21: reforça até o teto do disparo (igual
armor/dano), não soma mais — uma tropa parada na frente da mesma
torre numa luta longa parava de ganhar carga nova (nunca passava
de shield_max), o número (stacks) continua exposto pra UI mostrar
quantos escudos o grupo tem.
```

<a id="armor"></a>
## `armor`

```
STACK POR TORRE (2026-08-29, pedido do usuário: "vamos fazer
estacar sim"): a redução de DEF deixou de ser o MAIOR entre as
torres Bastião e passou a empilhar DENTRO de 100% — a 1ª torre de
15% tira 15% do dano, a 2ª de 15% tira 15% do que SOBROU (de 85%),
etc. Duas torres de 15% = 27,75%, nunca 30%. Cada torre é uma
entrada em "sources" (mesmo padrão do buff de dano, ver
_weapon_buff_total) pra mesma torre reaplicando a cada rajada só
reescrever a própria entrada em vez de inflar. "value" continua
sendo o total já combinado, que é o que _apply_armor_defense lê.
```

<a id="apply-weapon-buff"></a>
## `_apply_weapon_buff`

```
melee_especial: bônus percentual de dano e execução conforme a tabela.
O bônus é permanente e um buff só (ícone "dano", sem stack); não há
rolagem de críticos no jogo.

STACK POR TORRE (2026-08-26, pedido do usuário: "se eu tenho 5 torres de
força e o inimigo tem 5 torres de dano de projétil, as dele empilham e as
minhas não"): o bônus de dano deixou de ser o MAIOR entre as torres e
passou a ser a SOMA de uma contribuição por torre. Por isso "sources"
(cell -> bônus daquela torre) em vez de um número solto: a mesma torre
reaplicando o buff a cada rajada só reescreve a própria entrada — nada
infla com o tempo — mas uma segunda torre soma de verdade. `weapon.value`
continua sendo o total já somado, que é o que _troop_attack lê; nada mudou
do lado de quem consome.
O nível que cada torre já aplicou fica em `source_levels`; isso permite à
Elite do Orc atualizar a espada dos soldados que já avançaram para fora do
alcance. Bônus de várias torres continuam sendo somados por `sources`.
```

<a id="fire-shield-projectile"></a>
## `_fire_shield_projectile`

```
Escudo do Bastião/melee_base (não-vampiro) — mesmo projétil nas duas
pernas do arremesso (torre -> aliado bufado, ver _tower_support_fire; e
aliado -> inimigo no ricochete, ver _ricochet_shield_at_enemy).
Diferente de _fire_tower_projectile (tempo de voo FIXO, usado pelas
outras torres — a distância varia mas o tempo não, então um alvo longe
"acelera" pra chegar junto com um perto), aqui a VELOCIDADE é fixa
(SHIELD_PROJECTILE_SPEED) e o tempo de voo varia com a distância de
verdade; e o escudo gira livre em voo (SHIELD_PROJECTILE_SPIN_TURNS) em
vez de ficar com rotação fixa apontando pro alvo — pedidos do usuário
2026-08-21 (o voo estava "duro" demais pro efeito de escudo
rodopiando). Cada pouso soma uma explosão de partículas
(SHIELD_IMPACT_EFFECT_SCENE) e um som: "disparo" só na primeira perna (o
escudo sai da torre uma vez só, `play_shot_sound`), "impacto" ao pousar
no aliado ou "impacto_ricochete" ao pousar no inimigo — ver
TowerLevelAudioProfile/AudioManager. `on_arrival` roda só depois que o
escudo TERMINA de voar e pousar (fix 2026-08-21: o ricochete disparava
instantâneo porque _tower_support_fire chamava as duas pernas em
sequência sem esperar o tween da primeira perna; agora a 2ª perna é o
próprio `on_arrival` da 1ª).
`scene_override` (2026-08-26): quem chama passa a cena do projétil em vez
de aceitar a do nível — hoje só a perna de DEFESA do Bastião do Orc, que
usa `support_projectile_scene` da cena da torre (ver tower.gd e
OrcTower._orc_bastion_fire). Sem override nada muda: continua saindo o
projétil do nível, como sempre.
```

<a id="bloco-9"></a>
## `bloco-9`

```
Sem escudo pra voar (torre sem nó, sem cena, ou cena que falhou), o
`on_arrival` roda NA HORA em vez de sumir: desde 2026-08-26 ele carrega o
dano do ricochete do Bastião, e engoli-lo aqui zeraria a torre em
silêncio (ver core._resolve_projectile_hit, mesma regra do projétil
comum de torre).
```

<a id="bloco-10"></a>
## `bloco-10`

```
Projétil de skin-por-nível (2026-09-02, ver
Projectiles/projectile_skin_by_level.gd — hoje só o armor do Bastião do
Orc): se a cena expõe set_skin_level, é assim que ela sabe qual tile
desenhar, ANTES do _ready rodar (por isso chamado antes do add_child).
Projétil comum, sem esse método, passa direto sem efeito nenhum.
```

<a id="armor-toss-arc-height"></a>
## `ARMOR_TOSS_ARC_HEIGHT`

```
Altura do arco do arremesso da armadura (pixels) e quantas voltas ela
tumba no ar — bem menos que o giro contínuo do escudo (SHIELD_
PROJECTILE_SPIN_TURNS), porque aqui é uma peça sendo JOGADA pro aliado
vestir, não um disco rodopiando.
```

<a id="fire-armor-toss-projectile"></a>
## `_fire_armor_toss_projectile`

```
Arremesso do armor do Bastião do Orc (2026-09-02, pedido do usuário: "o
projétil da Armor não vai girando, faça um movimento como se tivesse
arremessando a armadura"). Igual a _fire_shield_projectile na estrutura
(mesma cena/skin/som/impacto/on_arrival), só o MOVIMENTO muda: em vez de
reta + giro contínuo, sobe num arco (seno) enquanto avança pro alvo e
tumba uma fração de volta só — leitura de "objeto arremessado", não
"escudo girando".

**2026-09-17 — teleguiado**: a bolha do guarda-costas (orc_bastion_guard.gd)
mirava a posição do aliado no INSTANTE do arremesso; como a tropa segue
marchando durante o voo, a peça chegava errando o alvo (mesma queixa que já
tinha sido resolvida pro escudo contra inimigo, ver _fire_shield_projectile/
TowerProjectileFlight._should_home). Ganhou o parâmetro opcional
`target_troop` — vazio (padrão) mantém o arco de mira fixa de sempre
(_apply_armor_toss_position); preenchido, usa o mesmo
`TowerProjectileFlight._move_projectile_homing_lively` do escudo (com
`rotate_to_heading=false`, porque o tombo continua na tween de rotação
separada) e o efeito de impacto nasce na posição REAL de chegada, não mais
na posição de disparo. `orc_bastion_guard.gd::try_throw` já passa `best`
(a tropa escolhida) nessa chamada.

<a id="apply-armor-toss-position"></a>
## `_apply_armor_toss_position`

```
Posição de uma perna do arremesso no instante "t" (0 a 1): reta entre
origem e alvo, com um deslocamento vertical em seno somado por cima —
sobe até a metade do caminho (ARMOR_TOSS_ARC_HEIGHT) e desce de novo,
igual a jogar um objeto físico. TRANS_SINE ficaria redundante aqui (o
arco já é sin(t*PI)), por isso tween_method percorre "t" linear e quem
calcula a curva é esta função.
```

<a id="bloco-14"></a>
## `bloco-14`

```
Posição ANTES do add_child: o _ready() da cena (que já dispara o burst,
ver shield_impact_effect.gd) roda dentro do próprio add_child — setar a
posição depois deixava o burst sair em (0,0), a posição de nascença do
nó, antes da linha seguinte mover ele pro alvo de verdade.
```

<a id="attach-weapon-effect-node"></a>
## `_attach_weapon_effect_node`

```
Torre elite do Orc ("Furioso"): equipa uma espada persistente por aliado.
O nível da torre escolhe WeaponBuffEffect1/2/3 e concede +60/+80/+100% de
dano. O ataque é o golpe normal da tropa: a preparação acompanha a animação
e o impacto visual é disparado na mesma resolução que aplica o dano. A
espada não é consumida, não altera alcance ou seleção de alvo e continua
com o soldado fora do território da torre.

Ao melhorar a torre, todos os aliados que já receberam sua espada atualizam
de nível na próxima ativação, mesmo longe; aliados novos recebem 1/2/3 por
ativação conforme o nível. Se outras torres de força também contribuírem,
seus bônus continuam separados em `sources`, embora o visual mostre apenas
uma espada, na maior categoria recebida.
```

<a id="bloco-16"></a>
## `bloco-16`

```
O rack é um nó criado por código de TORRE, que só roda no host — o
cliente nunca passa por aqui. Publicar o conteúdo do rack na própria
tropa é o que faz a arma aparecer lá também (ver
troop_weapon_rack_net.gd); sem isto o aliado do cliente ganhava o buff
de dano e continuava de mãos vazias na tela.
```

<a id="pick-weapon-scene"></a>
## `_pick_weapon_scene`

```
Sorteia a cena da arma, mas EVITA repetir uma que o orc já carrega — com
3 armas iguais lado a lado o rack lê como erro de desenho, e as 3 cenas
existem exatamente pra dar variedade (elas valem o mesmo bônus, ver
game.ORC_WEAPON_CHARGE_STATS). Se todas já estiverem no rack, cai no
sorteio simples de sempre.
```

<a id="tower-buff-badges"></a>
## `_tower_buff_badges`

```
--- Iconografia de buff da torre --------------------------------------
Regra geral pedida pelo usuário 2026-08-26: TUDO que a torre sinaliza com
ícone tem que aparecer em dois lugares, com o mesmo ícone e o mesmo
número — na BASE dela no tabuleiro (ver MatchRenderer._draw_tower_buff_
badge) e dentro do menu que abre ao clicar nela (ver TowerSystem.
_open_tower_menu), lá com um rótulo de duas palavras dizendo o que faz.
Esta função é a fonte única dos dois: quem desenha não decide nada, só
desenha o que vem daqui. Torre/herói novo com um buff novo entra aqui e
aparece nos dois lugares de graça.

Cada entrada: {"icon": chave de game.BUFF_ICON_TEXTURES, "value": o texto
curto que vai colado no ícone (ex.: "+3"), "label": as duas palavras do
menu (ex.: "Dano Geral")}.

Sobre PORCENTAGEM: o usuário pediu "+15% Dano Geral" imaginando que o
bônus fosse percentual — não é, e nunca foi. Tanto o bônus de força
(TOWER_SUPPORT_STATS.melee_especial/ORC_WEAPON_CHARGE_STATS/
VAMPIRE_MIST_STATS "damage_bonus", somado em TroopCombat._troop_attack)
quanto a defesa (TOWER_SUPPORT_STATS.melee_base "reduction", descontada em
TroopCombat._apply_armor_defense) são números FIXOS por golpe. Por isso o
texto aqui é "+6"/"+1", não "%": é o que o jogo faz de verdade. O sinal é
sempre POSITIVO, na defesa inclusive — a conta é `dano - reduction`, ou
seja a torre SOMA defesa descontando dano.
Cada selo carrega DOIS números: "value"/"amount" é o que ESTA torre dá, e
"total" é o que o exército inteiro dá. Os dois existem porque o tabuleiro e
o menu mostram coisas diferentes de propósito (decisão do usuário
2026-08-26):
- no TABULEIRO cada torre mostra o próprio número. Mostrar o total em toda
  torre foi tentado e falhou: duas torres dizendo "+6" lado a lado, o olho
  soma antes de ler o rótulo e o jogador lê 12 de dano. Repetir um número
  global em cada instância sempre lê como soma;
- no MENU, que é um lugar só e não repete, aparece o total do exército
  (e uma linha "Desta Torre" acima, quando os dois não batem).

A conta do total é a MESMA regra que o jogo usa na tropa, senão o número
mentiria:
- dano SOMA entre torres (ver "sources" em _apply_weapon_buff) — 2 torres
  elite de nível 1 do Orc = +6;
- escudo e DEF ficam com o MAIOR (ver os `maxi` em _apply_armor_buff) —
  duas torres Bastião não dobram a redução.
```

<a id="bloco-19"></a>
## `bloco-19`

```
Torre neutra conquistada é sempre o Altar do Demônio, não vira torre de
suporte do herói de quem capturou (ver o atalho por captured_towers em
TowerSystem._tower_fire_once) — ela não bufa ninguém, e o slot dela
cairia no melee do herói e anunciaria um buff que não existe.
```

<a id="hero"></a>
## `hero`

```
Mesmas exceções de sempre (antes moravam no renderer): as duas melee do
Infernal (Altar/Ossos) e o túmulo do Vampiro (melee_base) não concedem
nada a aliado nenhum — o selo mentiria lá. A névoa do Vampiro
(melee_especial) É torre de buff de verdade e continua entrando.
```

<a id="bloco-21"></a>
## `bloco-21`

```
Nenhuma das duas melee do Slime dá nada a aliado (removido 2026-08-28,
ver SlimeTower._slime_pool_fire/_slime_acid_fire) — sem esta saída o
selo cairia no fallback genérico de TOWER_SUPPORT_STATS.melee_especial
e anunciaria um bônus de dano que a torre não concede mais.
```

<a id="bloco-22"></a>
## `bloco-22`

```
Célula de atributo (GAME_DESIGN.md §9.2.1, 2026-08-28): soma no
TOTAL, não no "amount" de uma torre específica — "amount"/"value"
continuam sendo só o que ESTA torre concede (linha "Desta Torre" do
menu, ver _tower_buff_menu_rows), a célula não é uma torre. Sem
isso o selo mentia: a tropa já recebia o bônus da célula em
combate (ver troop_combat._apply_armor_defense) mas o menu só
mostrava o das torres.
```

<a id="reduction"></a>
## `reduction`

```
Nível 1 não tem redução nenhuma (ver TOWER_SUPPORT_STATS) — o
"amount" 0 é o que faz o tabuleiro pular este selo numa torre nova,
mesmo com outra torre nível 2 dando total > 0.
"+15%", não "-15%": em TroopCombat._apply_armor_defense a redução
multiplica `dano * (1 - reduction)`, então a torre SOMA defesa
cortando dano. O sinal de menos lia ao contrário, como se ela
tirasse defesa do aliado (pergunta do usuário 2026-08-26).
```

<a id="tower-buff-menu-rows"></a>
## `_tower_buff_menu_rows`

```
As linhas do menu da torre (ver TowerSystem._add_tower_menu_badges): o
total do exército sempre, e uma linha "Desta Torre" ACIMA dele só quando
os dois números não batem — com uma torre de buff só na mesa eles são
iguais e a linha extra seria eco.
```

<a id="buff-towers-of"></a>
## `_buff_towers_of`

```
Todas as torres daquele dono naquele slot — a lista que os selos somam.
Torre selada (profanada) continua contando de propósito: ela parou de
disparar, mas o buff que já concedeu é permanente e continua valendo na
tropa (nada em troop.buffs expira quando a torre para).
```

<a id="armor-buff-stats"></a>
## `_armor_buff_stats`

```
Irmã de _weapon_buff_stats pro lado da defesa. A Poça do Slime não veste
mais aliado nenhum (removido 2026-08-28) — _tower_buff_badges já corta o
herói "slime" antes de chegar aqui, então esta função só existe pro
Bastião genérico mesmo.
```

<a id="weapon-buff-stats"></a>
## `_weapon_buff_stats`

```
De qual tabela sai o bônus de força desta torre elite — cada herói que
saiu do fluxo genérico tem a sua (ver o despacho por herói em
TowerSystem._tower_support_fire). Sem isto a base da torre do Orc
mostraria o número do suporte genérico (1/2/4) em vez do dele (3/4/5).
```

<a id="on-landed-visual"></a>
## `on_landed_visual`

```
Parâmetro opcional de _fire_shield_projectile (2026-09-18, ver STAGGER do
Bastião do Orc em docs/notas/towers__orc_tower.md#orc-bastion-stagger):
quem chama pode pedir pra NÃO sumir o escudo assim que ele chega — em vez
do queue_free imediato de sempre, este Callable recebe o próprio nó do
projétil (via .bind(projectile), aplicado aqui em cima do que o chamador já
tiver amarrado) e vira o dono de liberá-lo.

Vazio (todo chamador de antes desta data — ricochete genérico de
melee_especial em tower_support.gd, arremesso de armor) mantém o
comportamento de sempre, sem mudar nada. Só o Bastião do Orc passa um
Callable válido hoje.
```
