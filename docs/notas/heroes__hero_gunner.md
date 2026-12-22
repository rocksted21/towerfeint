# Notas de `scripts/heroes/hero_gunner.gd`

<a id="cabecalho"></a>
## `cabecalho`

O ATIRADOR é o segundo item de SKINS > ULTIMATE e nasceu de uma ideia do
usuário (2026-09-21): *"fazer uma versão de alcance suporte em vez de melee"*.

Ele veio de uma ideia minha que ele corrigiu. Eu tinha proposto "O TROCO" (o
herói se planta e devolve o dano que leva) e a resposta foi: *"não precisa ter
isso que devolve tudo, ele já é forte por natureza batendo... ele pode ficar lá
no meio, só engajando batalhas, e não vai pro núcleo, só dá suporte nos
combates"*. A ideia dele diz **como** ele apoia, que era o que faltava: de
longe, atirando.

### A troca

| ganha | paga |
| --- | --- |
| apoia a virada inteira de longe, sem entrar na fila de briga | **não pontua no núcleo** — o ganho normal do ultimate é a chegada, e ele abre mão dela |
| bate em quem está brigando com a linha dele, não em um só | é de vidro (`hp_mult` 0,8): quem alcançar ele leva a melhor |

Não há **nenhuma regra de combate nova** neste arquivo. Ver
[`#tipo`](#tipo) — é aí que o item inteiro acontece.

<a id="tipo"></a>
## `troop_type`

O ultimate normal monta o herói como `HERO_TROOP_ROSTER[team].melee_base` no
nível 4. O ATIRADOR troca por `alcance` — o Caçador do Orc, o Diabrete do
Infernal, a Catapulta do Slime, o Vampiro do Vampiro — e com isso herda de
graça tudo que o jogo já sabe sobre atirador: mira (`TroopTargeting`),
distância de parada, ficar atrás da linha (`TroopEscort`), o disparo
(`TroopRangedFire`) e o projétil do tipo.

É uma linha, e é de propósito: qualquer regra de tiro escrita aqui seria uma
segunda implementação de atirador pra manter em pé.

<a id="apply"></a>
## `apply`

Chamado por `HeroLaneUnit.deploy` com a tropa **já montada** (a vida dela já
saiu do tipo ALCANCE nível 4). Faz quatro coisas: carimba `hero_gunner`,
multiplica a vida, ajusta o passo e — se o `.tres` apontar um — troca o
projétil.

<a id="projetil"></a>
## `projectile_path`

Vazio, ele atira o projétil do atirador do exército dele, que é o que o jogo
já desenha. Apontando um `.tscn` de `scenes/Projectiles`, ele passa a ter tiro
próprio pelo mesmo canal que o Diabrete e o Slime já usam
(`troop["ranged_projectile_override"]`, ver
`TroopRangedFire._resolve_pending_ranged_fires`).

PENDENTE: o usuário quer o projétil **do interromper** do herói aqui. Eu não
achei esse disparo no código (o interromper de hoje é investida + cena de
cancelamento, `rituals/interrupt_dash.gd` e `rituals/cancel_scene.gd`, sem
projétil próprio). Quando ele disser qual `.tscn` é, é só escrever o caminho
neste campo — nada de código.

<a id="tuning"></a>
## `tuning`

`res://tuning/hero_gunner_tuning.tres`. Carregado na primeira leitura em vez
de `preload`, pelo mesmo motivo do MAESTRO (ver
`heroes__hero_maestro.md#tuning`).

`scores_on_core` existe ligado a falso: ligar devolve a pontuação e o item
vira buff puro. Está lá pra medir, não pra usar.

<a id="escolta"></a>
## `uses_escort`

Primeiro playtest (2026-09-21): *"os inimigos parecem estar ignorando ele"*.
Não era mira quebrada — era a **escolta**. `TroopEscort` vale pra todo mundo
do slot `alcance`: o atirador anda atrás da linha e espera o melee. O herói
herdou isso junto com o slot, ficou protegido atrás de tudo, e o inimigo que
já tinha a própria briga passava de lado (a vaga é 1 por inimigo — ver
`troops__troop_pairing.md`).

Com a escolta desligada ele para na própria distância de tiro, dentro da
briga: atira de longe, mas está ao alcance de quem quiser ir nele — que é o
preço do item. A chave fica no `.tres` pra dar pra comparar os dois.
