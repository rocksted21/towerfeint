# Notas de `scripts/troops/slime_boss_suction.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
slime_boss_suction.gd — a SUCÇÃO do Slime Chefe, a segunda (e última) skill
dele. Pedido do usuário 2026-09-05, transcrito em
slime_boss_suction_tuning.gd junto de todos os números.

O GESTO: o Chefe para, abre a boca (a animação de ataque congela alternando
entre dois quadros — ver TroopVisuals._slime_suction_frame) e o ar é chupado
pra dentro dela (SlimeSuctionBreath.tscn — um sopro de dragão com o sentido
invertido). Os corpos em volta deslizam pra dentro dele e somem. Um instante
depois ele CUSPE, em arco, uma SLIMEZINHA por corpo engolido:
  - o que voa é PROJÉTIL, sempre com skin de slime, e machuca quem acertar
    (spit_damage) — ver _spit_one;
  - se o corpo engolido era uma SLIME ALIADA, ela VOLTA VIVA onde o projétil
    caiu e continua lutando: é reciclagem, não canibalismo;
  - se era um INIMIGO, ele não volta: pra ele, ser cuspido é o fim.

POR QUE PUXA DOS DOIS TIMES: é o que faz a skill ser uma DECISÃO e não só
dano. Sugar o inimigo o tira da linha e o devolve como projétil; sugar o
próprio filhote é reposicionamento — tira uma slime de um canto morto e a
arremessa pra dentro da briga, ainda viva. O mesmo gesto faz as duas coisas,
e é o jogador que escolhe onde plantar o Chefe.

MECÂNICA DE ESTADO — três lugares, cada um com um dono:
  - `slime_suck_until` no Dictionary do CHEFE: enquanto for maior que o
    animation_clock, ele não anda (TroopMovement), não bate (TroopCombat) e
    desenha boca+vórtice (TroopVisuals). Como qualquer campo de tropa, viaja
    no retrato pro cliente — então o cliente vê a boca e o vórtice sem rodar
    uma linha de simulação (ver o checklist de online no CLAUDE.md).
  - `outro = "slime_sucked"` nas VÍTIMAS: mesmo mecanismo da Entrada da
    Caverna do Orc ("entering_cave") — elas deslizam até a boca sem brigar
    nem avançar, e a interpolação mora em TroopMovement, junto das outras.
  - a sessão (quem engoliu o quê) mora AQUI e só no host: o cliente não
    precisa saber o que está dentro da barriga, ele vê o corpo entrando, o
    Chefe inchando e o corpo saindo.

`game` é a partida (Node2D); `ts` é a fachada TroopSystem.
```

<a id="is-sucking"></a>
## `is_sucking`

```
Um Chefe está sugando agora? `static` de propósito: movimento, combate e
visual perguntam direto (SlimeBossSuction.is_sucking) sem precisar de uma
instância nem conhecer o nome do campo. O `clock` entra por parâmetro em vez
de ser lido de `game` justamente porque os três chamadores já têm o relógio
de animação em mãos no ponto em que perguntam.
```

<a id="pick-victims"></a>
## `_pick_victims`

```
Os corpos que esta sucção vai puxar: os mais próximos do Chefe dentro do
raio, DOS DOIS TIMES, até o teto do nível. Filtra quem já está em outra
viagem ("outro" preenchido — caverna do Orc, captura de runa, outra sucção)
e o próprio Chefe.
```

<a id="spawnling-scene"></a>
## `SPAWNLING_SCENE`

```
--- Cuspir ------------------------------------------------------------
O que sai da boca é um PROJÉTIL — a mesma slimezinha da Ninhada
(Projectile_Slime_Filhote.tscn), com a skin do nível do Chefe. Correção de
2026-09-05, pedido do usuário: "você tá fazendo ele cuspir tropas... não é
isso!! ele tem que cuspir PROJÉTEIS, crie um projétil e apenas use a skin
(tiles) de um slime pra causar dano, não é uma tropa de verdade".

A versão anterior arremessava a CENA DE CORPO da tropa engolida (o sprite
dela girando no ar). Além de não ser um projétil de verdade, ela nascia com
a máquina de animação inteira de uma tropa pendurada — corpo de tropa é feito
pra ser dirigido por TroopVisuals todo frame, não pra viajar sozinho num
tween.

Sempre slime, inclusive quando o engolido era um inimigo: ele foi DIGERIDO.
O que muda conforme quem foi engolido é só o que acontece na CHEGADA (ver
_land_spit): slime aliada volta viva, o resto é só a paulada.
```

<a id="level"></a>
## `level`

```
Sai pela porta de projétil de tropa de sempre: ela já cuida do arco (a
cena do filhote traz travel_arc_height na metadata), da luz que viaja
junto, do splat de chegada e — o que importa pro online — do
record_projectile, que faz o cuspe existir no cliente (caso 4 do
checklist do CLAUDE.md). O nível do CHEFE escolhe a skin da slime cuspida.
```

<a id="lane"></a>
## `lane`

```
A slime aliada volta VIVA onde caiu (pedido do usuário: "elas voltarem com
vida ainda batendo nos inimigos"). Mesmo caminho da Divisão (ver
TroopAbilities._resolve_slime_split): grupo novo de 1 corpo, appendado
direto em game.troops, com o visual atualizado no mesmo frame. Isto é o
ÚNICO ponto em que uma tropa de verdade entra na história — o que voou foi
projétil.
```

<a id="spit-target"></a>
## `_spit_target`

```
Em quem o corpo é arremessado: o inimigo do CHEFE mais próximo dele dentro
de spit_target_reach. {} quando não tem ninguém — aí o corpo cai num ponto à
frente (ver _forward_landing), porque a slime aliada precisa aterrissar em
algum lugar de qualquer jeito.
```
