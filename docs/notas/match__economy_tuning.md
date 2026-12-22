# Notas de `scripts/match/economy_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
economy_tuning.gd — TODOS os números da economia da partida num Resource só,
editável pelo Inspector sem mexer em código (regra do projeto: valor de
tuning vira .tres, não const espalhada pelo script). Instância padrão em
res://tuning/economy_tuning.tres.

2026-09-06 (fim do dia): a antiga PriceTuning (res://tuning/price_tuning.tres)
foi DISSOLVIDA aqui a pedido do usuário. O split durou umas horas e a razão
de desfazer é a mesma que motivou juntá-lo antes: preço de torre, preço de
ação, renda e ouro inicial só querem dizer alguma coisa LIDOS LADO A LADO.
Com dois arquivos, mexer num número era mexer às cegas. Agora o Inspector
mostra a tabela inteira de uma vez.

─────────────────── COMO LER OS NÚMEROS ───────────────────
A unidade que o jogador sente não é o ouro, é a VIRADA DE RENDA. Com renda 20
e um ritual fechando em uma virada só:
    ouro inicial 40 .... 2 viradas   (2 torres base, ou 1 elite + troco,
                                       ou guardar pro alcance — é a 1ª leitura)
    torre base 20 ...... 1 virada
    torre elite 30 ..... 1,5 virada
    upgrade nv3 45 ..... ~2,3 viradas
    INTERROMPER 50 ..... 2,5 viradas
    BLEFE 20 ........... 1 virada

─────────── O INTERROMPER SAIU DESTA TABELA (2026-09-06) ───────────
A escada abaixo continua escrita porque ela ainda vale quando o sistema de
CARGAS está desligado (InterruptChargeTuning.enabled = false) — mas no jogo
de hoje ela NÃO roda. Interromper deixou de custar ouro e passou a custar
CARGA, porque torre é juros (20 que cospe tropa toda virada) e cancelar é
consumo (50 que não deixa nada em pé): enquanto os dois saíam da mesma
carteira, guardar ouro pra cancelar era matematicamente pior, e por isso o
usuário nunca via o FEINT e o INTERROMPER na própria partida. Ver
scripts/match/interrupt_charge_tuning.gd — é lá que os números do
cancelamento moram agora. `interrupt_cost` aqui embaixo é o fallback.

─────────────────── A ESCADA DO INTERROMPER ───────────────────
É o número mais delicado da tabela e o motivo de ele NÃO acompanhar o preço
do alvo: interromper é sempre o mesmo preço, o ritual do outro é que varia.
Isso transforma cancelar numa LEITURA em vez de um reflexo:
    cancelar um blefe de 20 .............. você perde 30
    cancelar uma torre nova de 20 ........ você perde 30
    cancelar um upgrade nv3 de 45 ........ você lucra ~5
Só o topo da escada se paga. Se o INTERROMPER voltar a parecer barato, o
teste é: ele ainda custa mais que a torre base? ainda perde contra o blefe?

NADA DISTO FOI JOGADO — são os números da conta (ver feedback_no_game_
testing). O Inspector existe pra ajustar depois de sentir.
```

<a id="starting-gold"></a>
## `starting_gold`

```
─────────────────────────── OURO INICIAL ───────────────────────────
Com quanto cada herói entra na partida. Era const STARTING_GOLD = 35 dentro
do arcane_feint_match.gd (o maior arquivo do repo); virou @export aqui pra
caber na mesma tela que os preços que ele compra.

2026-09-06, decisão do usuário: **40**, não 30. Com a torre base a 20, 30 de
ouro é quase um movimento forçado (compra a base, sobra 10, nada mais cabe).
40 abre a abertura num leque de verdade — 2 torres base, ou 1 elite e troco,
ou segurar pro alcance a 40, ou base + blefe. É a 1ª mão de mindgame da
partida, e o custo de errar pra generoso é baixo quando dá pra baixar aqui.
```

<a id="income-early"></a>
## `income_early`

```
─────────────────────────── RENDA ───────────────────────────
Ouro por virada antes e depois do degrau. Só entra quando uma nova batida
começa (ver arcane_feint_match._deposit_turn_income) — é isso que cria as
janelas de escassez: gastar agora é abrir mão de resposta até o depósito.
2026-09-06: 10 -> 20 nos dois. A fase de decisão (ver turn_phase.gd) fez cada
virada custar ~14s de relógio em vez de ~9s, então uma partida de 7min caiu
de ~47 viradas pra ~30. Pra EMPATAR os ~470 de ouro de antes bastaria 16
(470/30); 20 é de propósito um pouco acima, porque o gargalo agora é o OURO
e não o tempo. Se a partida ficar rica demais, 16 é o empate exato.
```

<a id="first-income-beat"></a>
## `first_income_beat`

```
PRIMEIRA virada que paga renda (2026-09-06, pedido do usuário: "no turno 1
nós estamos ganhando o dinheiro da receita... eu começo 40, gasto 20 na
torre base, mas no começo do turno eu ganhei 10 e acabo ficando com 30 —
tira esse 10 inicial").

A renda entra na CONCLUSÃO da virada (ver BeatCycle.conclude_beat), então o
depósito da virada 1 caía em cima da abertura e devolvia parte do que o
jogador tinha acabado de gastar. Isso apaga a escolha que o starting_gold
de 40 existe pra criar: se o troco volta na mesma virada, gastar tudo não
custa nada, e a 1ª mão deixa de ser mindgame.

2 = a primeira renda cai na conclusão da virada 2 (gastável na 3). 1
devolve o comportamento antigo (renda desde a abertura); 0 é o mesmo que 1.
```

<a id="project-ticks"></a>
## `project_ticks`

```
Quantas VIRADAS um ritual leva pra fechar (construir, evoluir, capturar,
profanar). Era a const PROJECT_TICKS = 2 no arcane_feint_match.

2026-09-06, decisão do usuário: **1**. Com 1 tick o INTERROMPER NÃO CABE MAIS
na janela de decisão — o que se escolhe na virada N só executa na N+1, e a
torre do outro já ficou pronta. Ou o cancelar acontece durante a batalha, ou
ele não existe. Isso dá ao turno a forma que o jogo procurava: janela parada
= você COMPROMETE (onde o blefe mora), batalha = você CHAMA (onde a leitura
mora). Um verbo por fase. Já foi 3 (lento) e já foi rejeitado em 1 porque "o
herói não dava tempo de andar" — não vale mais: o herói ficou 3x mais rápido
e o INTERROMPER virou investida com time stop (ver interrupt_dash.gd).
```

<a id="tower-melee-base"></a>
## `tower_melee_base`

```
─────────────────────── CONSTRUIR TORRE ───────────────────────
Um preço por slot. A base é o piso e o fallback de qualquer slot que o mapa
não conheça; as outras custam mais pra não serem sempre a primeira compra.
Ficam DE PROPÓSITO baratas perto das ações: é a escada de torre que faz a
lane andar (só do nível 2 pra cima a torre JUNTA corpos e despeja 2-3 de uma
vez, ver TowerSystem.tower_pulse), e "não consigo avançar as lanes" se
resolve deixando a escada barata, não encarecendo ela.

2026-09-18: a elite estava no .tres valendo 20, o MESMO que a base, sobra de
quando ela era uma base pior (alcançava 1 fileira de marcha). Depois que ela
virou coluna que avança, foi pra 25 — 5 a mais que a base. A conta que
justifica: por ALVO a elite é mais fraca (5/1,4s = 3,6/s contra 4/1,0s = 4/s);
o que se paga são os alvos por salva (elite_max_targets, 2/4/6 no teste atual) e a
profundidade que cresce no upgrade.
```

<a id="interrupt-cost"></a>
## `interrupt_cost`

```
─────────────────────────── AÇÕES ───────────────────────────
INTERROMPER apaga o ritual inteiro do outro (ver feedback_interromper_apaga).
50 = 2,5 viradas de renda, e mais caro que qualquer torre — ver "A ESCADA DO
INTERROMPER" lá em cima antes de mexer.

SÓ VALE COM AS CARGAS DESLIGADAS (2026-09-06). Com InterruptChargeTuning
ligado, quem responde "quanto custa cancelar" é InterruptCharges.gold_cost, e
a resposta é 0 enquanto houver carga na mão.
```

<a id="feint-cost"></a>
## `feint_cost`

```
─────────────────── O BLEFE E A APOSTA ESPELHADA ───────────────────
(2026-09-07 — a conta inteira está em scripts/match/feint_stake.gd.)

`feint_cost` MUDOU DE PAPEL. Ele era o preço fixo do blefe; agora o blefe
custa o PREÇO DA AÇÃO QUE ELE FINGE SER (uma porrada de 20 congela 20, uma
especial de 50 congela 50), e este número passou a ser duas coisas menores:

  • a TAXA que fica retida quando o blefe termina sem ninguém morder — o
    pedágio de ter mentido. Sem ela, blefar seria de graça e a jogada certa
    passaria a ser blefar toda virada em que não se constrói;
  • o PISO da aposta, pra um blefe de ação baratíssima nunca valer zero.

Por que a mudança: o usuário mostrou que a punição de quem é cancelado é
sempre o preço da torre, enquanto o risco de quem cancela era fixo numa
virada — "está muito mais fácil ficar spamando interromper do que pensar em
quando dar feint". Agora quem morde o blefe paga essa mesma ficha.
```

<a id="bloco-9"></a>
## `bloco-9`

```
─────────── A APOSTA DEIXOU DE SER COBRADA (2026-09-07, noite) ───────────
O usuário, depois de jogar a aposta espelhada: "não teremos mais punição de
gold para o player que usar interromper — o stun já é suficiente. Não
teremos mais punição de gold ao usar feint e não ser mordido."

Os dois interruptores abaixo são exatamente essas duas frases, e nada mais
foi apagado: a conta da aposta (FeintStake) continua inteira, porque ela
ficou sendo o TAMANHO do blefe — o que decide se você PODE blefar aquela
ação, mesmo sem pagar por ela. Blefar uma especial de 50 com 30 no banco
continua impossível; blefar a porrada de 20 continua valendo.

Por que trocar dinheiro por atordoamento nos dois lados: o castigo em ouro
era invisível no instante em que acontecia e chegava de novo, sem aviso,
duas ou três viradas depois — e sempre em cima de quem já estava pobre. O
atordoamento é a MESMA punição, do tamanho de uma virada, e todo mundo vê
na tela. Ver scripts/match/hero_stun.gd.
```

<a id="feint-bite-pays-stake"></a>
## `feint_bite_pays_stake`

```
Quem MORDE o blefe paga a aposta que estava na mesa (e o blefador recebe a
caução inteira de volta). Desligado desde 2026-09-07 (ver o bloco acima): a
punição de quem morde é o ATORDOAMENTO, uma virada parada, e nada além
disso. O código da transferência continua aqui, ligável no Inspector.
```

<a id="gold-can-go-negative"></a>
## `gold_can_go_negative`

```
O ouro pode ficar NEGATIVO quando a mordida custa mais do que se tem?

Sim, e sem teto (ideia do usuário: "ele fica negativo no banco"). A
alternativa — parar em zero — daria desconto justamente a quem está pobre,
e o jogador que acabou de gastar tudo é EXATAMENTE quem mais precisa pensar
antes de cancelar. A dívida não trava nada por si: negativo simplesmente não
compra nada (a checagem de ouro de toda ordem já cuida disso), e a renda vai
pagando sozinha até voltar ao azul.
```

<a id="income-through-beat"></a>
## `income_through_beat`

```
Quanto de renda um jogador teria acumulado da virada 1 até `beat`. Usado pela
entrada em partida adiantada do modo de teste (ver
arcane_feint_match._skip_to_beat), que precisa da SOMA e não do valor de uma
virada — com renda em degrau não dá mais pra multiplicar.
```

<a id="tower-cost-by-slot"></a>
## `tower_cost_by_slot`

```
─── LEITURA POR CHAVE ───
O resto do jogo fala em slot ("melee_base", "alcance"…), não em nome de
campo. Estas duas montam os dicionários no formato que TowerSystem e
arcane_feint_match já esperam, pra ninguém precisar aprender nomes novos.
```

<a id="renda-2026-09-16"></a>
## Renda dobrada pra partida de 20 viradas (2026-09-16)

```
income_early 10 -> 20, income_late 15 -> 30, income_step_beat 20 -> 10.

A CONTA: a partida deixou de ter ~40 viradas em 7 min e passou a ter 20
(CombatPhaseTuning.match_turn_limit), com a virada durando 15-25s (combate
até a última tropa). A renda era POR VIRADA, então o ouro da partida inteira
caiu pela metade (230 contra ~430) — "muitos turnos fiquei sem dinheiro pra
construir torres, isso não era problema antes porque eram 7 segundos de
espera, agora é cerca de 15, fica chato". Pior: o degrau em 20 nunca chegava
numa partida de 20 viradas — a renda "late" era letra morta.

Agora: 30 + 9x20 + 10x30 = ~510 na partida, degrau no meio (virada 10), que é
a mesma altura em que o degrau antigo (virada 20 de ~40) fez a "fase boa"
chegar aos 4 min. Torre n3 (20+25+30 = 75) = ~3 viradas de renda cedo, 2,5
tarde. Custo em múltiplos de 5, como sempre.
```

<a id="schedule-without-gold"></a>
## `schedule_without_gold`

```
SEM OURO (2026-10-01). false (padrão): CONSTRUIR e EVOLUIR sem ouro APAGAM no
anel (preço vermelho) e o toque treme o painel de ouro com "FALTAM N" — o
mesmo "não" da mana. true: volta a ORDEM AGENDADA de 2026-08-31 (o fantasma
fica na célula com a ampulheta e o X, e a obra começa sozinha quando o ouro
chega). Quem lê é MatchConfig.can_schedule_without_gold; tudo que já
perguntava pra ela (anel, barra, carimbo, X, online) segue a chave.

Motivo: o amigo tocou na especial (35) com 30 no Turno Zero, a ordem ficou
agendada e ele achou que o jogo travou. Ver docs/notas/ui__gold_flow_fx.md#sem-ouro.
```
