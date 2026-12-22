# Notas de `scripts/towers/feint_affordability.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
feint_affordability.gd — QUEM PODE BLEFAR O QUÊ (2026-09-07).

Pedido do usuário, na mesma conversa em que as punições de OURO saíram dos
dois lados da mesa: "deixe o sistema de só poder usar o feint de acordo com
o gold que tiver — se tiver 30 de gold, os feints de alcance e especial
ficam apagados".

─── POR QUE UM REQUISITO, E NÃO UM PREÇO ───
O blefe não debita mais nada (ver EconomyTuning.feint_charges_stake): o
castigo de blefar em falso virou o ATORDOAMENTO, não o bolso. Mas a APOSTA
calculada em scripts/match/feint_stake.gd não virou enfeite — ela virou a
régua do que a sua mentira consegue sustentar:

    VOCÊ SÓ FINGE O QUE VOCÊ PODERIA ESTAR FAZENDO DE VERDADE.

É a regra que mantém o blefe crível, e ela é a mesma coisa que o adversário
já faz de cabeça: ele lê o seu ouro. Fingir uma especial de 50 com 30 no
banco não engana ninguém — é uma mentira que o próprio tabuleiro desmente.

─── UM LUGAR SÓ ───
Este arquivo existe pra essa pergunta ter UMA resposta, e não uma cópia por
tela. Quem pergunta hoje:
  • TowerBuildIconRow — apaga o ícone do arquétipo caro (o caso do pedido);
  • TowerContextMenu — apaga os botões de blefe de evoluir/capturar/profanar;
  • GoldLedger.can_pay — a MESMA conta no commit da virada, que é quem de
    fato recusa a ordem se o cofre secou entre o clique e a virada.
```

<a id="foe-can-bite"></a>
## `foe_can_bite`

```
2026-09-10, pedido do usuário: "deixe os botões de mentir desligados quando
um player/pc cair no mentir, pra não dar misclick".

Quem MORDE um blefe sai atordoado (HeroStun) e TurnPhase.can_interrupt()
devolve false pra ele na(s) virada(s) do castigo. Ou seja: enquanto o
inimigo está atordoado NÃO EXISTE mordida possível — um MENTIR ali não
engana ninguém, só queima a virada de quem clicou. Era misclique puro, e o
preço dele é uma virada inteira.

Então o MENTIR desliga junto com a mordida, nos quatro lugares onde ele
aparece: as duas fileiras do menu de célula vazia (TowerBuildIconRow), a
dupla EVOLUIR+MENTIR (TowerUpgradeIconRow), o par de ação de torre
neutra/inimiga (TowerActionPairRow) e o BOTÃO DO DOCK (match_ui_hud, que
gateia direto por esta função — lá não passa por can_bluff).

can_bluff() virou a pergunta inteira ("dá pra blefar isto agora?") = ouro
sustenta E tem alguém em pé pra morder, pra ninguém precisar lembrar de
fazer as duas.

A IA NÃO foi tocada: ela ainda pode escolher blefar contra um herói
atordoado. É desperdício dela, não misclique de ninguém.
```

<a id="block-reason"></a>
## `block_reason`

```
O motivo do MENTIR apagado, em texto curto de tooltip: antes cada tela
escrevia "ouro insuficiente" na mão, e com o atordoamento essa frase
passaria a MENTIR pro jogador (o ouro está lá, o que falta é o alvo).
Devolve "" quando não há bloqueio. Os menus de contexto levam a string
pronta no dicionário (`feint_reason`), TowerBuildIconRow chama direto.
```

<a id="opening-rush"></a>
## `opening_rush` (2026-09-22)

```
MENTIR APAGADO NO TURNO ZERO.

Pedido do usuário: "como a primeira torre é na velocidade da luz, vamos
deixar apagado o botão de mentir no primeiro turno, porque ele é inútil".
Procede: na fase "prep" do Turno Zero a primeira torre é resolvida no
INSTANTE em que o alvo é selado (TurnZeroSystem._complete_blue_prep_tower)
— não existe ritual subindo, ninguém vê nada, ninguém interrompe. Um blefe
ali não tem o que ser mordido; é uma carga jogada fora e um misclick caro.

MORA DENTRO DE foe_can_bite de propósito: a pergunta é literalmente "o
adversário consegue morder um blefe agora?", e na abertura a resposta é
não, pelo mesmo motivo que é não quando ele está atordoado. Assim a regra
chega de graça nos três lugares que já perguntavam — o botão do dock
(match_ui_hud), os cartões dos menus de torre e a fileira do MENTIR.

A IA não precisou de nada: durante "prep" o mundo está segurado
(TurnZeroSystem.holding_time), então o laço da partida — e o ai_brain com
ele — nem roda.
```
