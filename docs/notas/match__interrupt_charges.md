# Notas de `scripts/match/interrupt_charges.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
interrupt_charges.gd — o estoque de CARGAS DE INTERROMPER de cada time, a
recarga por virada e o prêmio do blefe mordido.

O PORQUÊ da mudança inteira (interromper deixou de custar ouro porque torre é
juros e cancelamento é consumo) está escrito em interrupt_charge_tuning.gd —
aqui mora só a mecânica. Peça separada, e não mais um punhado de linhas no
arcane_feint_match.gd, pela regra do projeto ([[feedback_modular_code]]): o
arquivo da partida já é o maior do repositório.

─── O CONTRATO COM O RESTO DO JOGO ───
Três perguntas e três verbos, e nada mais:
    can_spend(team)        -> dá pra cancelar agora?
    charges(team)          -> quantas na mão (o número que a placa desenha)
    cooldown_left(team)    -> viradas até a próxima (0 = nenhuma a caminho)
    gold_cost(team)        -> quanto de OURO este cancelamento custa
    spend(team)            -> gasta (chamado no instante em que cancela)
    on_feint_bitten(...)   -> alguém mordeu um blefe: paga o blefador
    on_beat_start(beat)    -> anda o relógio da recarga

`gold_cost` existir mesmo com o ouro fora do jogo NÃO é sobra: o caminho do
INTERROMPER carrega um `cost` de ponta a ponta (ordem -> pending -> cobrança
em _try_resolve_interrupt -> reserva da IA em _ai_spendable_gold), e devolver
0 por ali é o que apaga o ouro sem arrancar o encanamento — que é o mesmo
encanamento que a válvula de ouro (overcharge) vai reusar quando ligar.

─── ONLINE ───
O estado vive no HOST. O cliente NÃO roda on_beat_start nem spend: ele recebe
`charges`/`cooldown_left` prontos no retrato (ver NetMatch.build_snapshot ->
apply_snapshot -> load_net_state). Duas contas rodando dos dois lados
divergiriam no primeiro pacote perdido, e carga é informação de decisão — o
jogador não pode ver 2 e o host cobrar 1.
```

<a id="bloco-2"></a>
## `bloco-2`

```
Começa com a quantidade definida em `starting_charges` e, se ainda não estiver
no teto, pode mostrar PIPs de recarga já preenchidos (`starting_recharge_pips`).
O relógio só avança na primeira virada, junto com a renda — nunca no meio do
carregamento da cena. No padrão, começa com 0 cargas e 3/5 PIPs; a primeira
carga fica pronta depois de duas viradas.
```

<a id="can-spend"></a>
## `can_spend`

```
"Dá pra cancelar agora?" — a ÚNICA pergunta que os pontos de decisão devem
fazer (dock, menu da torre, order_planning, IA). Com o tuning desligado
devolve true sempre e o jogo volta a ser gateado só por ouro, que é o
comportamento de antes.
```

<a id="gold-cost"></a>
## `gold_cost`

```
Quanto de OURO este cancelamento custa AGORA. Com carga na mão: zero — é o
ponto inteiro da mudança. Sem carga e com a válvula ligada: o preço de furar
a fila, proporcional ao que falta da recarga (3 viradas restantes custam o
triplo de 1). Com o tuning desligado, o preço de tabela de sempre.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Sem carga e sem válvula não existe cancelamento — quem chamar isto
aqui está perguntando fora de hora (can_spend já disse não). Devolve o
preço cheio em vez de 0 pra um esquecimento virar "caro demais" e não
"cancelamento infinito de graça".
```

<a id="spend"></a>
## `spend`

```
Gasta a carga do cancelamento que ACABOU de acontecer. Chamado de dentro de
RitualSystem._try_resolve_interrupt, no mesmo lugar em que o ouro era
debitado — nunca no clique: o herói pode passar viradas montando guarda ao
lado de uma obra que ainda não começou (ver _flush_pending_interrupts), e
cobrar na intenção deixaria o jogador sem carga por um cancelamento que não
aconteceu.
```

<a id="on-feint-bitten"></a>
## `on_feint_bitten`

```
BLEFE MORDIDO: `feinter` blefou, `interrupter` cancelou o blefe e descobriu
tarde demais que não havia nada ali. Chamado de _try_resolve_interrupt, que
já sabe distinguir feint de ritual real pelo tipo do projeto cancelado.

É a peça que faz o core do jogo aparecer (ver o cabeçalho do tuning): sem
ela, blefar bem só faz o outro perder recurso — uma punição invisível dois
turnos depois. Com ela, blefar bem ARMA o blefador.
```

<a id="on-beat-start"></a>
## `on_beat_start`

```
Anda o relógio da recarga UMA virada. Chamado do BeatCycle.start_beat, junto
do depósito da renda e pelo mesmo motivo: carga é economia, e economia mexe
na virada — nunca no meio dela, senão o jogador ganha uma resposta no meio da
batalha que ele já tinha decidido não ter.
```

<a id="rearm"></a>
## `_rearm`

```
Liga o relógio quando falta carga e ele está parado; desliga no teto. Um
lugar só decide isso, chamado por todo mundo que mexe no estoque — senão a
primeira mão que esquecer de rearmar deixa o time sem recarga a partida
inteira.
```

<a id="net-state"></a>
## `net_state`

```
─────────────────────────── ONLINE ───────────────────────────
Ver o bloco ONLINE no cabeçalho: o host manda, o cliente só lê.

Quatro ints SOLTOS no retrato, e não um sub-dicionário — de propósito. O
delta compara valor a valor com `!=` (ver net_snapshot_delta.build_packet), e
em GDScript dois Dictionary com o mesmo conteúdo NÃO são iguais por `!=`:
um sub-dicionário montado na hora viajaria em todo pacote, mesmo parado. Int
compara por valor e some do delta enquanto ninguém gasta carga.
```

<a id="feint-lock"></a>
## `feint-lock`

```
OU BLEFA, OU INTERROMPE (2026-09-22): can_spend responde NÃO enquanto houver um
blefe seu de pé, antes até do teste de `tuning.enabled` — a trava é regra de
design, não economia de carga. O porquê inteiro (os dois cenários que ela
conserta) está em docs/notas/rituals__feint_lock.md#cabecalho.
```
