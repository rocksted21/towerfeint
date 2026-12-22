# Notas de `scripts/troops/troop_numbers.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_numbers.gd — a CONTA da tropa (quebra de troop_combat.gd, 2026-09-09).
Vida do pelotão, vida do membro mais fraco, stats por tipo e por nível,
buff do herói, bônus da torre central, ataque final, multiplicador, a
rolagem de dano e a defesa que come parte dele.

É onde se mexe quando a queixa é de EQUILÍBRIO — nenhuma dessas funções
desenha ou muta nó de cena.
```

<a id="troop-attack-recovery"></a>
## `_troop_attack_recovery`

```
Segundos parada em idle DEPOIS de a animação de ataque terminar (ver
game.TROOP_ATTACK_RECOVERY). Um "attack_recovery" em game.TROOP_TYPES vence
a tabela por slot — ninguém usa hoje, é a saída pra uma tropa que precise
de ritmo próprio sem mexer no slot inteiro dos 6 heróis.
```

<a id="weakest-member-hp"></a>
## `_weakest_member_hp`

```
Vida máxima de UM membro já com o nível do reforço aplicado (ver
TROOP_LEVEL_STATS em troop_registry.gd). Todo lugar que precisa saber
"quanto vale um membro cheio" passa por aqui — nascer (ts._make_troop),
barra de vida (_group_max_hp), cura da suga-vida (_apply_lifesteal).
HP do membro mais FERIDO do grupo — o mesmo que _damage_group escolhe pra
terminar primeiro. Hoje so o CARRASCO le isto (ver TowerVariantEffects.
execute_overkill); 0 pro grupo ja vazio.
```

<a id="variant-scale"></a>
## `variant_scale`

```
x DAMAGE_SCALE: a vida sobe junto com o dano, entao nada de balanceamento
muda — o que muda e caber percentual na conta (ver DAMAGE_SCALE).
x variant_hp_scale: variante A/B de torre (ESCUDO grosso / CORRIDA frágil,
ver TowerStats.TOWER_VARIANTS). 1.0 pra toda tropa que não veio de uma
torre com variante — o mesmo fator é aplicado nos membros ao nascer
(TroopMovement._apply_variant_mods), então a barra nasce cheia.
```

<a id="hero-buff-value"></a>
## `_hero_buff_value`

```
Células de atributo carregadas pelo herói (game.hero_buff, GAME_DESIGN.md
§9.2.1, redesenhado 2026-08-28 pra até 3 simultâneas — uma por atributo,
nunca duas do mesmo). Devolve o valor de "forca"/"defesa" se o time
estiver carregando aquela célula agora, 0 caso contrário. Lido direto de
game.hero_buff em vez de empilhado em troop.buffs/sources (o mecanismo que
as torres de suporte usam, ver tower_support._apply_weapon_buff) de
propósito — o buff da célula é do EXÉRCITO inteiro, não de uma tropa
específica perto de uma torre, e não precisa de limpeza quando o buff é
perdido/roubado: cada golpe já lê o estado atual de game.hero_buff na
hora, nunca fica bônus "grudado" numa tropa depois que o herói perdeu a
célula.
```

<a id="hero-velocity-scale"></a>
## `_hero_velocity_scale`

```
Célula de VELOCIDADE (2026-08-28, redesenhada no mesmo dia: afeta a
marcha das tropas, não o passo do herói — pedido do usuário, "as células
são pra afetar as tropas apenas"). Devolve o multiplicador direto de
TROOP_SPEED (1.6 = tropas 60% mais rápidas — subiu de 1.25 em 2026-08-28,
pedido do usuário: 25% era sutil demais pra notar de relance no
tabuleiro); 1.0 (neutro) se o time
não carrega essa célula. Usado em troop_movement._move_troops.
```

<a id="central-tower-bonus-team"></a>
## `_central_tower_bonus_team`

> **REMOVIDO 2026-09-26** — o bônus de marcha/ataque de quem segura a Forja
> saiu do jogo (pedido dele: torre ficando complexa demais). Texto abaixo é histórico.

```
Quem controla a TORRE NEUTRA DO MEIO (game.neutral_tower_cell, o Altar
central) — "blue" / "red" / "" enquanto ninguém capturou. Quem segura ganha,
na lane inteira, um bônus de ataque (ver _troop_attack) e de marcha (ver
TroopMovement._move_troops) que ESCALA com o nível que o Altar atingiu
evoluindo sozinho. Pedido do usuário 2026-08-29: vantagem de verdade, mas
reforço — não juiz (nada de dano de núcleo).
```

<a id="attack"></a>
## `attack`

```
Bônus fixo da torre de arma (melee_especial, ver game._apply_weapon_buff) soma
direto no ataque base — cada membro do grupo bate mais forte, igual à
própria torre de arma nunca ter existido pra dano base.
O bônus de NÍVEL (ver TROOP_LEVEL_STATS em troop_registry.gd) entra do
mesmo jeito: um reforço nível 3 bate mais forte que o nível 1 do mesmo
tipo, não só parece maior.
Os buffs SAIRAM daqui em 2026-08-29 (ver _troop_attack_multiplier). Eram
somados fixo — e com ataque base 1, o +6 da Celula de Forca virava +600%.
Aqui ficou so o que a tropa e por si: tipo, nivel e a penalidade de geracao
do filhote de slime logo abaixo.
```

<a id="generation"></a>
## `generation`

```
Filhote da Divisão do Slime (ver "slime_generation" em
TroopAbilities._resolve_slime_split): bate mais fraco na mesma razão
que perde vida (split_hp_ratio, elevada à geração — ver o comentário
dela em troop_registry.gd), senão a cascata de nível 3 (8 corpos)
manteria o ataque TOTAL do pelotão e só a vida cairia — o exército
viraria uma parede de dano barata em vez de repartir os dois lados.
```

<a id="troop-attack-multiplier"></a>
## `_troop_attack_multiplier`

```
Bonus de ataque em PORCENTAGEM (2026-08-29, pedido do usuario junto com a
defesa). Guardado como INTEIRO base 100 igual a defesa: 60 = +60%. A soma
por torre continua existindo (weapon.sources, ver
TowerSupport._apply_weapon_buff) — duas torres de arma somam os percentuais
delas, o que faz o buff de ataque acumular enquanto o de defesa pega o maior.
```

<a id="bloco-11"></a>
## `bloco-11`

```
Fúria MULTIPLICA por fora do teto (ver FURY_ATTACK_PER_STACK): ela é o
que a tropa orc é por si, o clampf acima é o teto do que as TORRES
podem emprestar. Somar os dois faria a marca do exército desaparecer
justamente no jogador que montou torre.
```

<a id="bloco-12"></a>
## `bloco-12`

```
Carrasco do Diabrete (ver "burn_bonus_mult"/"burn_refresh" em
troop_registry.gd, pedido do usuário 2026-08-25): contra quem JÁ está
queimando, o dano é multiplicado e o fogo ainda ganha sobrevida. É a
jogada de time do exército Infernal — o Demônio acende, o Diabrete
executa. Fica aqui, no rolo de dano genérico, e não no disparo dele:
assim qualquer outra fonte de fogo (torre, tropa futura) já serve de
preparação, sem o Diabrete saber de quem veio a chama.
Corrosão (2026-10-01) saiu deste rolo de dano de ataque. Seu efeito agora
é aplicado no funil de dano recebido: o alvo corroído recebe 20% a mais
por 3s, sem stacks.
```

<a id="bloco-13"></a>
## `bloco-13`

```
Torre elite do Orc: o bônus percentual da espada persistente entra no
multiplicador do ataque normal. A espada não é consumida e não há rolagem de
críticos; o visual do golpe é acionado pelo resolvedor junto da aplicação do
dano, não por esta função de cálculo.
```
