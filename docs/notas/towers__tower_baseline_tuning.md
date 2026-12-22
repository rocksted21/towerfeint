# Notas de `scripts/towers/tower_baseline_tuning.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
A RÉGUA das torres, criada em 2026-09-11 — o outro metade do mesmo pedido
que criou tower_range_shape.gd ("vamos ter que refazer todas as torres
iguais, dano e range, pra depois começar a aplicar diferenças entre torres
de heróis").

O PROBLEMA
Cada herói tinha crescido a própria tabela de dano ao longo dos meses:
SLIME_ACID_STATS dava 9/18/30 por golpe, INFERNAL_CAULDRON_STATS dava 2,
ORC_BRUTE_STATS dava 3, o genérico TOWER_LEVEL_STATS dava 4. O mesmo valia
pra cadência (_tower_stats tem uma dúzia de ramos "hero X + slot Y"). Não
existia régua: era impossível dizer se um herói defendia mais que o outro,
e qualquer diferença nova que se colocasse ficava invisível no meio do
ruído.

A REGRA
Duas camadas, nunca misturadas:
- FORMA e FORÇA vêm do ARQUÉTIPO (esta régua + tower_range_shape).
- COR, TEXTURA e VERBO vêm do herói.
Com `enabled` ligado, os números do herói são DESCARTADOS e as tabelas
daqui mandam. As tabelas dos heróis continuam no arquivo (duração de
gosma, chance de maldição, quantos zumbis nascem) — só o dano e a cadência
saíram das mãos delas.

ONDE ENTRA (dois funis, um de cada)
- DANO: TowerDamage._tower_damage — TODO golpe de torre passa por lá, seja
  qual for o herói. É onde o número do herói é trocado pelo do arquétipo,
  ANTES do painel de porcentagem (tower_damage_tuning.tres), que continua
  valendo por cima.
- CADÊNCIA: TowerState._tower_stats — o ramo da régua fica logo depois do
  caso da torre capturada e ANTES de todos os ramos por herói, que só
  voltam a valer com a régua desligada.

QUEM FICA DE FORA
Torre neutra (Altar/Forja), torre capturada e golpe sem dono (a carga de
tropa em troop_movement, que chega com cell -1). Nenhuma delas é torre de
arquétipo de herói.

OS NÚMEROS DE PARTIDA (nível 1/2/3/4)
  base     4/6/8/10   recarga 1.0   a régua: rápido e fraco
  elite    5/8/11/14  recarga 1.4   mesmo DPS, entregue de uma vez
  alcance  8/12/16/20 recarga 2.0   tiro raro e forte
  especial 3/4/5/8    recarga 2.4   é efeito; cobre 6 células, 3x as outras
Nível 4 só o Altar/Forja alcança (ver TOWER_LEVEL_STATS).

O LEQUE (`elite_hits_all`, fechado no mesmo dia)
A elite acerta TODOS os inimigos da janela dela de uma vez — sem isso ela é
só uma base com menos alcance, que foi exatamente a queixa. Quem decide é
TowerDamage._elite_targets, e os quatro caminhos de elite passam por lá:
- genérico (buff de aliado): TOWER_ARCHETYPE_STATS.melee_especial virou
  target_mode "all" — antes vestia UM aliado por rajada;
- Brutamontes (orc): soco em todos, não no mais perto;
- Cuspidor (slime): uma cusparada por inimigo da janela;
- Fornalha (infernal): uma borbulha por inimigo, em vez do número fixo
  por nível;
- Névoa (vampiro): já pegava todo mundo do retângulo, não mudou.

O HIT STOP (`alcance_hit_stop_seconds`, 2026-09-11)
A AGULHA ganhou assinatura própria: quem ela acerta CONGELA no lugar por 0.2s,
na pose de dor. Pedido do usuário pra torre de alcance "mostrar que ela é
realmente forte" — e ele frisou que não é time stop, o jogo não para, só o
alvo. `hit_stop_seconds(slot)` devolve 0 pros outros três arquétipos, então é o
único lugar onde um arquétipo faz algo que os outros não fazem sem que o número
de dano mude. Mecânica em docs/notas/troops__troop_hit_stop.md.

A FATIA (`share` em TowerDamage._tower_damage, 2026-09-11, mesma leva)
Golpe que bate em N TIQUES precisa entregar 1/N da pancada em cada um, senão
cada tique cobra a pancada inteira — o funil descarta o número de quem chamou,
então a divisão que o chamador já tinha feito ia pro lixo. Era um bug de
verdade, não teoria: o feixe do Beholder de nível 3 (9 tiques) batia ~6x o de
nível 1 (3 tiques). Quem passa `share` hoje:
  - Olho do Beholder: 1 / nº de tiques do feixe;
  - poça da Fornalha: 1 / nº de tiques da vida da poça.
Com a régua DESLIGADA a fatia não é aplicada: o número do herói já vem
fatiado de casa.

O QUE ENTROU NA RÉGUA DEPOIS (2026-09-11, auditoria das 16)
- Caixão Arremessado (vampire, alcance): batia por tique, cru, sem passar
  pelo funil. Virou pancada única na QUEDA, e os tiques viraram só efeito.
- Poça da Fornalha (infernal, elite): 1 de dano fixo sem escalar com nível.
  Agora é a pancada da elite repartida nos tiques (desligável em
  `pool_damage_from_ruler`).
- Diabrete (infernal, alcance): calculava metade do dano e o funil jogava
  fora. A metade existia pra compensar um cooldown baixíssimo que a régua já
  tinha aposentado — saiu do código, o dano vem inteiro do arquétipo.

O QUE AINDA NÃO É IGUAL (próximo passo)
A FAIXA (especial) ainda dá dano cru em vez de ser só efeito.
O sopro do Diabrete acerta VÁRIOS num cone com a pancada cheia de "agulha",
enquanto Golem e Catapulta batem em 1-2 alvos com a mesma pancada — se o leque
for pra ser exclusividade da elite, é aqui que cobra.
```

<a id="elite-max-targets"></a>
## `elite_max_targets` — O SABOR DE NÍVEL DA ELITE (2026-09-18)

```
Pedido dele: parar de inventar sabor por herói e deixar as 4 elites IGUAIS no
nível 2 e 3, pra enfeitar depois. O eixo escolhido foi o NÚMERO DE PROJÉTEIS,
não a recarga ("não queria fazer attack speed") — projétil dá pra contar na
tela, recarga não.

A REGRA
- elite_max_targets 3 / 6 / 9 (nível 4 = 9, só a Forja capturada chega lá).
- elite_damage achatado: era 5 / 8 / 11 / 14, virou 5 / 6 / 7 / 8.

### Teste de balanceamento (2026-10-01)

O teto da salva foi reduzido para 2 / 4 / 6 projéteis nos níveis 1 / 2 / 3;
nível 4 segue o nível 3 (6 projéteis). Os quatro valores ficam no mesmo
`elite_max_targets_*` e valem para todas as elites de área.

POR QUE ACHATAR O DANO
Os dois eixos MULTIPLICAM. Com a tabela velha a salva ia 15 / 48 / 99 (6,6x do
nv1 pro nv3, contra 2x da base). Achatado fica 15 / 36 / 63. Um eixo cresce
forte, o outro não. Se a elite ficar fraca, o knob é o DANO, não o teto — o
teto é o que dá a leitura na tela.

O QUE SEGURA ISSO NA PRÁTICA
O teto só paga se as tropas estiverem mesmo lá. Em leva pequena a elite nv3 é
uma nv1 com dano um pouco maior; ela só brilha na leva grande, que é o papel
dela. Auto-limitado.

CUIDADO AO MEXER
Dois lugares cortam a lista, e os dois precisam do NÍVEL da torre:
TowerDamage._elite_targets (o caminho normal) e VampireTower._vampire_mist_fire
(o Caixão não passa pelo primeiro). Antes de 09-18 era uma propriedade solta e
bastava ler `BASELINE.elite_max_targets`; hoje é uma função que recebe o nível.
```

<a id="recarga-por-nivel"></a>
## Recarga por nível da RAPIDA e da DISTANCIA (2026-09-25)

```
O multiplicador 1.7x/2.5x abaixo SAIU. Com ele a DISTANCIA nv3 atacava a
cada 0.57s na tela — mais rápido que a RAPIDA (0.71s fixo) e com o dobro do
dano. Ele fechou uma tabela redonda do que o jogador VÊ:
  RAPIDA     0.7s / 0.6s / 0.5s
  DISTANCIA  1.4s / 1.2s / 1.1s
Os campos (base_cooldown*, alcance_cooldown*) guardam o número CRU; o ritmo
da partida (match_pace_tuning.tower_attack_speed_mult = 1.4) divide por cima
em TowerState._tower_stats. Mexeu no ritmo, a tabela da tela muda junto.
Nível 4 (Forja capturada) segue o 3.
```

<a id="alcance-attack-speed"></a>
<!-- HISTÓRICO: substituído por #recarga-por-nivel em 2026-09-25 -->
## `alcance_attack_speed_mult_l2` / `_l3` (2026-09-18)

```
Pedido dele: a agulha só engordava dano por nível — nível 2 e 3 batiam com o
MESMO cooldown do nível 1 (alcance_cooldown fixo em BASELINE.cooldown). Como
é single-target e o eixo de dano já existe, ele decidiu que o eixo que faltava
era attack speed mesmo (diferente da elite, onde ele preferiu NÃO mexer em
cooldown — ver elite_max_targets acima): nível 2 = +70% de velocidade de
ataque, nível 3 = +150%, IGUAL pros 4 heróis.

A REGRA
cooldown = alcance_cooldown / mult, mult = 1.0 / 1.7 / 2.5 (nível 4 segue o 3).

CUIDADO AO MEXER
`BASELINE.cooldown` passou a receber `level` (era só `slot`) — hoje só quem
chama é TowerState._tower_stats_raw, mas qualquer chamador novo precisa passar
o nível ou cai sempre no multiplicador 1.0.
```
