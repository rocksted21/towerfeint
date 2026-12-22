# Notas de `scripts/towers/tower_damage.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_damage.gd — pedaço de tower_system.gd (quebra de 2026-09-09): quem
está no alcance, o que o tiro acerta e quanto tira. Lista de inimigos na
caixa da torre, resolução do impacto do projétil, o painel de 3 andares de
porcentagem (global/herói/torre) e a aplicação do dano + tranco na tropa.

Separado do tower_combat.gd de propósito: lá é QUANDO e EM QUEM atirar,
aqui é o que acontece quando acerta.
```

<a id="apply-tower-stagger"></a>
## `_apply_tower_stagger`

```
Pré-pivô de suporte (2026-08-20), sem chamador hoje: melee_especial era o
único arquétipo com "stagger" e agora nasce direto em _tower_support_fire,
nunca passando pelo dano de _tower_fire_once. Mantido de propósito — se um
arquétipo futuro precisar empurrar/atrasar um alvo, a mecânica já existe.
```

<a id="bloco-3"></a>
## `bloco-3`

```
SOMBRA (variante da elite, 2026-09-02): quando a tropa entra no alcance
de uma torre, ela fica fora da lista de alvos por 2 segundos. Este é o
teste do caminho genérico de mira; as torres especiais que montam listas
próprias reaproveitam a mesma checagem. Tropa inimiga continua vendo e
batendo nela pelo caminho normal.
```

<a id="resolve-projectile-hit"></a>
## `_resolve_projectile_hit`

```
Tira da lista os grupos que zeraram — as torres do infernal repetem esta
faxina depois de cada golpe (era um bloco copiado em cada uma delas).
Resolve um golpe que não teve projétil pra esperar (torre sem nó, sem cena
configurada, ou cena que falhou ao instanciar). Sem isto, "dano só na
colisão" viraria "dano nenhum" pra qualquer torre com o Inspector vazio.
```

<a id="damage-tuning"></a>
## `DAMAGE_TUNING`

```
PAINEL DE DANO DAS TORRES (2026-09-06). A antiga const TOWER_DAMAGE_MULT
= 0.5 virou um Resource de TRÊS andares de porcentagem (global / por herói
/ por torre) — ver scripts/towers/tower_damage_tuning.gd e
res://tuning/tower_damage_tuning.tres, editável no Inspector.
O motivo de trocar: com um número só dava pra abaixar o jogo inteiro, mas
não pra dizer "é o Slime" ou "é a ESPECIAL de todo mundo". O andar global
sozinho, em 50%, reproduz exatamente o comportamento antigo.
Sem tipo declarado de propósito (mesmo motivo de ARCHETYPE_ICON_SET em
tower_stats.gd): TowerDamageTuning é class_name NOVO, e classe nova só
entra no cache global depois de uma varredura do editor — tipar aqui
quebraria a compilação no primeiro carregamento.
```

<a id="tower-damage"></a>
## `_tower_damage`

```
Todo dano que sai de uma torre e entra numa tropa passa por aqui.
`cell` é a torre que atirou: é dela que saem o herói e o arquétipo dos dois
andares finos do painel. Célula inválida (ou omitida) = torre sem dono
identificável, e aí só o andar global pesa.

`share` (2026-09-11) é a FATIA da pancada do arquétipo que ESTE golpe entrega.
Existe porque o funil DESCARTA o número de quem chamou quando a régua está
ligada: quem batia em N tiques já dividia o total antes de chamar, e essa
divisão ia pro lixo — cada tique cobrava a pancada inteira. Passe 1.0/N e o
total do golpe fecha a régua de novo. Hoje usam: o feixe do Beholder e a poça
da Fornalha. Com a régua desligada o `share` não é aplicado — o número do
herói já vem fatiado de casa.
```

<a id="apply-hit-stop"></a>
## `_apply_hit_stop`

```
O HIT STOP da AGULHA (2026-09-11): todo inimigo atingido por uma torre de
ALCANCE congela um instante no lugar, na pose de dor. Pedido do usuário, pra
torre de alcance "mostrar que ela é realmente forte" — e ele frisou que NÃO é
time stop: o jogo não para, só o alvo atingido.

O gate é o slot: TowerBaselineTuning.hit_stop_seconds devolve
alcance_hit_stop_seconds pro "alcance" e 0.0 pros outros três, então todo
golpe de torre pode chamar esta função à vontade — quem não é agulha não
congela ninguém. Célula inválida (-1) e torre CAPTURADA saem fora: a capturada
dispara como Altar do Demônio, não é torre de arquétipo de herói.

Quem chama, e por quê são quatro lugares e não um: _apply_tower_hit é o
caminho padrão (pega o Golem do orc), mas o sopro do Diabrete, o caixão do
vampiro e a catapulta do slime batem por fora dele, chamando _damage_group
direto — esses três pedem o congelamento na mão logo depois do dano, e só se o
grupo sobreviveu.

A mecânica em si mora em TroopHitStop (scripts/troops/troop_hit_stop.gd) —
ver docs/notas/troops__troop_hit_stop.md#cabecalho.
```

<a id="damage-hero-of"></a>
## `_damage_hero_of`

```
Herói dono da torre pro painel de dano. A torre NEUTRA do meio do mapa
(Altar/Forja) devolve "" de propósito mesmo depois de capturada: ela nunca
vira torre do herói de quem capturou (ver _tower_fire_once), então cai no
andar neutro do painel.
```

<a id="apply-tower-hit"></a>
## `_apply_tower_hit`

```
O golpe padrão de torre, na chegada do projétil (ver `on_hit` em
_fire_tower_projectile). Revalida o alvo: entre o disparo e a colisão o
grupo pode ter morrido de outra fonte, e bater em pelotão vazio faria o
flash de dano piscar num alvo que já saiu do tabuleiro.
`cell` = a torre que disparou, pro painel de dano (ver _tower_damage).
Fica opcional porque nem toda fonte de golpe de torre tem célula (ex.: a
investida do esqueleto, em troop_movement) — sem ela, só o andar global.
```
