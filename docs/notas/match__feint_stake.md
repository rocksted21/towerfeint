# Notas de `scripts/match/feint_stake.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
feint_stake.gd — QUANTO CUSTA UM BLEFE (2026-09-07).

─────────────────── O PROBLEMA QUE ISTO RESOLVE ───────────────────
O usuário, jogando com o atordoamento já no jogo: "a minha punição é sempre
o VALOR DA TORRE que eu estou fazendo. Se eu construo uma de 50 e sou
cancelado, perdi 50. Mas o preço de eu ser mordido por um feint é de apenas
um turno. Está muito mais fácil eu ficar spamando interromper do que ficar
pensando em quando dar feint."

A conta dele fecha. Com a renda em 20/virada:
  • INTERROMPER CERTO: a vítima perde o PREÇO DA TORRE (até 2,5 viradas de
    renda) mais a virada canalizando.
  • INTERROMPER ERRADO: quem mordeu perdia UMA virada. Só.
Quem constrói escolhia o risco dos dois: quanto mais ambicioso o lance, mais
cara a punição dele — e o risco de quem cancela era FIXO, custasse o alvo 20
ou 50.

A primeira correção tentada foi devolver o ouro do ritual cancelado, e ele
recusou na hora, com razão: "se eu for receber o gold de volta toda vez que
for cancelado, perde a emoção, perde a adrenalina de construir ou não — vira
algo banal". O medo de perder a torre cara É o jogo.

─────────────────── A APOSTA ESPELHADA ───────────────────
Então a mesma conta, ao contrário: o BLEFE passa a custar o preço da ação
que ele finge ser, e não mais 10 fixo (EconomyTuning.feint_cost).

  • Blefar uma porrada de 20 congela 20. Uma especial de 50 congela 50.
  • NÃO MORDIDO: você PERDE a aposta inteira. Blefou, ninguém comprou,
    acabou.
  • MORDIDO: quem mordeu paga aquele mesmo preço — podendo ficar NEGATIVO no
    banco — e você recebe a sua aposta de volta, mais o atordoamento.

A caução chegou a voltar (menos uma taxa) quando ninguém mordia, e o usuário
cortou isso na primeira partida: "eu não quero que se o feint falhar seja
recuperado o gold. Se eu apostei no feint e perdi, então eu perdi. O risco é
igual pra mim que faço feint e para o outro player que arrisca dar
interromper — já que ele perde se morder o feint, então eu tenho que perder
também se falhar meu feint. Isso é o justo."

Ele está certo, e é a versão simétrica de verdade. Com o troco, blefar era
quase de graça (o pedágio) e a aposta só existia de um lado da mesa. Sem ele
a mesma ficha está em risco pros dois, e a frase fica limpa:

    OS DOIS APOSTAM A MESMA FICHA. QUEM ERRA A LEITURA PAGA.

─────────────────── O BÔNUS QUE NINGUÉM PEDIU ───────────────────
Some um vazamento de informação que existia desde sempre: o adversário lia o
SEU OURO e sabia se você tinha como pagar a torre de 50. Um blefe de especial
com 30 no banco era mentira transparente. Agora a caução tira o dinheiro na
hora, exatamente como uma construção de verdade tiraria — o número na sua
plaquinha mente junto com você.

─────────────────── POR QUE NÃO UM VALOR SOLTO ───────────────────
O usuário chegou a propor escolher a aposta na mão ("10, 20 ou 30"). O
problema é que o número descolaria da mentira: apostar 30 fingindo uma
porrada de 20 é um lance que a tela não consegue contar. Amarrando a aposta
na TORRE FINGIDA, escolher quanto arriscar continua sendo decisão dele
(porrada 20, elite 30, especial 50) — só que expressa numa coisa que o
tabuleiro já mostra. Se um dia faltar o gostinho de "subir a aposta", o
aumento entra por cima disto, e ESCONDIDO: uma aposta visível de 30 é um
letreiro dizendo "isto é um feint".
TUDO sai do economy_tuning.tres, e nada é copiado pra cá — pedido explícito
do usuário ao aprovar o desenho: "faça com que todo esse sistema se comunique
com os valores do economy_tuning.tres, porque eu vou regular melhor os
valores das torres agora, vou deixar as torres mais baratas". Barateou a
torre no Inspector, barateou o blefe daquela torre e a mordida dela junto,
sem ninguém tocar em código. Por isso este arquivo LÊ preço (via
tower_system, que também lê do mesmo .tres) em vez de guardar tabela
própria.
```

<a id="of"></a>
## `of`

```
A APOSTA de um blefe: o preço da ação de verdade que ele imita.

`kind` é o tipo da ordem já resolvido pelo chamador ("feint" = construção com
`slot`, "feint_upgrade", "feint_capture", "feint_profane") — este arquivo não
adivinha o que a célula é, porque quem clicou já decidiu isso (ver
OrderPlanning._plan_at, que tem a árvore inteira de casos).

Com o sistema desligado devolve o preço de tabela de sempre, e o jogo volta
ao blefe de 10 sem nenhum outro ajuste.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Upgrade: o preço do PRÓXIMO nível daquela torre, igual ao real.
Numa torre que ainda está NASCENDO (blefe de upgrade em cima da
própria obra, ver OrderPlanning) o alvo nem está em game.towers
— _tower_upgrade_cost devolve o preço do nível 2, que é o que um
upgrade de verdade ali custaria assim que ela nascesse.
```

<a id="floor-stake"></a>
## `floor_stake`

```
O PISO da aposta: nenhum blefe vale menos que isto, pra um blefe de ação
baratíssima nunca sair de graça. É o antigo preço fixo do feint
(EconomyTuning.feint_cost), que sobrou só nesse papel.

Não existe mais "quanto volta": blefe ignorado perde tudo (ver o bloco da
APOSTA ESPELHADA lá em cima). A função de troco que morava aqui foi apagada
de propósito, e não esquecida.
```
