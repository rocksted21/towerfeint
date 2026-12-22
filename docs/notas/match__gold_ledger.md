# Notas de `scripts/match/gold_ledger.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
gold_ledger.gd — A REGRA DE CAIXA, uma só, valendo pros DOIS lados da mesa
(2026-09-07).

─────────────────── O BUG QUE ISTO FECHA ───────────────────
Relato do usuário: "nós colocamos punição pra quem morde o feint — perde
ouro, podendo ficar até negativo. Com isso a IA está roubando: ela vê que
pode ficar negativa e fica fazendo construção, upgrade, tudo, ficando
negativa sempre. O player não consegue ficar devendo, apenas o bot."

Ele está certo, e o buraco era estrutural, não de balanceamento. O OURO SÓ
ERA CONFERIDO NA HORA DE DECIDIR, e cada lado decide num momento diferente:

  • JOGADOR: a ordem fica SELADA e só é paga em beat_cycle.
    consume_blue_queued_order, que reconfere o cofre no instante do
    pagamento ("ORDEM PRÉ-MARCADA (aguardando ouro X/Y)"). Entre selar e
    pagar ele pode ter ficado pobre — e aí a ordem espera. Ele NUNCA fica
    devendo.
  • IA: escolhia com o cofre conferido (ritual_system._ai_spendable_gold /
    AIBrain._read_board) e o ramo vermelho de commit_orders debitava DIRETO,
    sem reconferir nada. Só que entre a escolha e o débito cabe uma partida
    inteira de coisa: a fase de COMBATE roda no meio, e é nela que a IA
    morde blefe (AIInterruptWatch -> _try_resolve_interrupt), leva a
    punição da aposta espelhada e MERGULHA no negativo (ver
    scripts/match/feint_stake.gd). O débito seguinte entrava por cima da
    dívida, e a próxima escolha vinha de um cofre que já estava furado.

Ou seja: a dívida existia pros dois, mas só um dos dois era proibido de
GASTAR enquanto devia. A punição por morder blefe virou linha de crédito da
IA.

─────────────────── A REGRA ───────────────────
    NINGUÉM COMEÇA UMA ORDEM QUE NÃO CONSEGUE PAGAR INTEIRA, AGORA.

Negativo não trava nada por decreto: ele simplesmente não compra, e a renda
da virada paga a dívida até o cofre voltar ao azul — que é exatamente o que
o cabeçalho de feint_stake.gd já prometia ("a dívida não trava nada
sozinha: negativo simplesmente não compra"). Esta é a peça que faltava pra
essa frase ser verdade também do lado vermelho.

INTERROMPER é a exceção dos dois lados, e sempre foi: ele não é pago aqui.
O preço dele sai no instante em que o cancelamento acontece
(ritual_system._try_resolve_interrupt), e hoje a moeda dele é CARGA, não
ouro (ver interrupt_charge_tuning.gd) — cobrar no commit cobraria duas
vezes.
```

<a id="is-billed-now"></a>
## `is_billed_now`

```
Esta ordem é paga no commit?

Duas exceções, e elas são diferentes uma da outra:
  • INTERROMPER nunca foi pago aqui (ver o cabeçalho) — a moeda dele é
    CARGA, e o que sobrar em ouro sai no instante do cancelamento.
  • BLEFE, desde 2026-09-07, não é pago em lugar NENHUM: o usuário tirou a
    punição em ouro do feint que ninguém morde ("se eu apostei no feint e
    falhei, o castigo é o atordoamento, não o bolso"). A aposta continua
    sendo calculada porque virou o REQUISITO DE CAIXA — ver can_pay logo
    abaixo e EconomyTuning.feint_charges_stake.
```

<a id="can-pay"></a>
## `can_pay`

```
`team` consegue pagar `order` inteira AGORA? É a pergunta única que os dois
ramos de beat_cycle.commit_orders fazem antes de debitar.

O BLEFE PASSA POR AQUI MESMO SEM SER COBRADO, e é de propósito — é a regra
que o usuário pediu em palavras dele: "deixe o sistema de só poder usar o
feint de acordo com o gold que tiver; se tiver 30 de gold, os feints de
alcance e especial ficam apagados". Fingir uma especial de 50 com 30 no
banco seria uma mentira que o próprio tabuleiro desmente: o adversário lê o
seu ouro. O ouro não sai do cofre, mas precisa estar lá.
```

<a id="reserved-display"></a>
## `reserved_display`

```
OURO QUE A PÍLULA DA PLACA DEVE ESCONDER pro time `team` (ver
hero_nameplate_layer._draw_status_pip). A ORDEM SELADA só existe pro
_local_build_team() — `queued_order` é sempre a ordem local. O blefe em pé
vale pros dois times (ver o bug de 2026-09-23 abaixo).

─── O BUG (2026-09-08) ───
"o dinheiro é descontado durante a fase de construção de torre, porém quando
a fase de combate inicia o dinheiro já é estornado pra plaquinha do herói —
isso entrega que é feint. Deve ser retornado só DEPOIS que o feint termina."

A pílula mostra o ouro JÁ menos o custo da ação em andamento, pra uma obra
não parecer de graça quando a renda da virada bate igual ao preço. O var
real (blue_gold) só cai no commit e SÓ pra ação de verdade — um FEINT nunca
debita (is_billed_now). Enquanto a ordem fica SELADA as duas — real e blefe
— mostram o desconto. No instante do commit a ordem selada é consumida
(`queued_order` some, vira blue_active/blue_project): a obra real mantém o
número baixo porque blue_gold caiu de fato; o BLEFE pulava de volta pro
cheio, e o pulo entregava a mentira.

Agora a reserva de um blefe segue valendo enquanto o ritual fingido existe
(o herói a caminho carrega em blue_active; plantado castando, em
blue_project), e só solta quando ele termina (ritual_system._complete_
project) ou é mordido — quando esconder já não importa. Ordem real:
reservada só na fase de decisão, senão contaria o custo duas vezes.
Interromper nunca entra: a moeda dele é carga.

─── O BUG DO LADO DE LÁ (2026-09-23) ───
A correção de 09-08 só valia pra SUA placa: a função começava com
`if team != _local_build_team(): return 0`. Resultado: na placa do
ADVERSÁRIO, obra real descontava o ouro (rolo vermelho) e blefe não
descontava nada — quem olhasse o número lia 100% dos blefes da IA e do
online. Achado conversando sobre "leituras concretas".

Agora só a ORDEM SELADA é local (`queued_order` é sempre a minha — a do
adversário é segredo até a virada). A reserva do blefe em pé (active/
project) vale pros DOIS times. O cliente online enxerga o tipo do ritual
do host porque blue_active/red_active/_project já vão no retrato
(NetMatch.build_snapshot), então a conta fecha nos dois lados da rede.

Efeito colateral esperado: na MORDIDA (FeintHardening.charge_and_convert)
o ouro do blefador cai de verdade e a reserva solta no mesmo frame — o
número na placa não mexe, igual já acontecia na sua própria placa. O
desconto aparece uma vez só, no commit, idêntico ao de uma obra real.
```
