# Notas de `scripts/match/beat_cycle.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
O CICLO DA VIRADA — extraído de arcane_feint_match.gd em 2026-09-06 (ver
REFACTOR_NOTES.md). Só mudou de arquivo: começar a virada, revelar/selar as
ordens dos dois lados, avançar projetos e depositar renda. `arcane_feint_
match.gd` guarda repasses de 1 linha (`_start_beat` etc.) porque os testes e
os comentários do projeto inteiro apontam pra `game._start_beat`.

`_deposit_turn_income` e a const `AI_INCOME_BONUS` FICARAM no match de
propósito: `ai_brain.gd` lê `game.AI_INCOME_BONUS` e o teste chama
`game._deposit_turn_income()` direto.
```

<a id="bloco-2"></a>
## `bloco-2`

```
ORDEM PRÉ-MARCADA (pedido do usuário 2026-08-31): sem ouro suficiente
AGORA, a ordem continua selada/tracejada e tenta de novo na próxima
chamada (mesma virada ou a seguinte) — ver comentário original desta
regra, preservado de quando este bloco vivia solto em _start_beat.
Mesma pergunta que o ramo vermelho faz logo abaixo, no mesmo cofre único
(ver scripts/match/gold_ledger.gd): ninguém começa uma ordem que não
consegue pagar inteira agora.
```

<a id="bloco-3"></a>
## `bloco-3`

```
O ANÚNCIO da virada não é disparado daqui: quem o vê é a MatchBeatFlight,
olhando a borda de `game.beat` com relógio de parede próprio. É o que faz
o cartaz aparecer também no cliente online (o `beat` dele vem no retrato)
e sobreviver ao congelamento dramático que começa logo abaixo.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Leilão só é ABERTO dentro de ritual_system._advance_projects, bem mais
abaixo — nunca aqui na chegada do herói (ver comentário lá: pedido do
usuário 2026-08-24 pra só decidir quando a barra estiver quase cheia).
Aqui só resolve um leilão que JÁ estava aberto desde a batida anterior.
```

<a id="bloco-5"></a>
## `bloco-5`

```
ver arcane_feint_match_notes.md → nota-143-n-o-conseguiu-come-ar-a-revela-o
CHEGADA DE EVENTO (2026-09-08, relato do usuário: "eu cliquei pra
construir, e depois que meu herói já estava construindo, apareceu o
evento"): o EventStage não usa freeze_until_ms nem dual_confirm_kind nas
fases de cartaz (number/fly/word) — ele segura o mundo pelo Engine.
time_scale/portão do MatchLoop. Sem esta terceira condição a janela de
decisão abria POR BAIXO do cartaz, o jogador decidia e só DEPOIS a janela
do evento aparecia — decisão tomada antes de saber que havia evento.
Agora a virada fica pendente e a decisão só abre quando a chegada acabar
(MatchLoop já retenta pelo mesmo holding_time()).
```

<a id="bloco-6"></a>
## `bloco-6`

```
O CAIXA DO VERMELHO, conferido AQUI e não só lá na escolha (2026-09-07,
ver scripts/match/gold_ledger.gd pro relato e a causa raiz). Entre a IA
escolher o lance e este débito cabe a fase de COMBATE inteira — e é nela
que ela morde blefe e mergulha no negativo pela aposta espelhada. Sem
esta linha o débito entrava por cima da dívida e a punição por morder
blefe virava crédito: ela construía e evoluía devendo, coisa que o
jogador nunca pôde fazer (o gate dele é o `can_pay` do azul aí em cima).
Ordem cara demais pro cofre de agora simplesmente NÃO ACONTECE: a IA
passa a vez e junta ouro, igualzinho ao jogador esperando a ordem
pré-marcada.
```

<a id="bloco-7"></a>
## `bloco-7`

```
RECARGA DAS CARGAS DE INTERROMPER, colada na renda de propósito: as duas
são economia, as duas têm que entrar UMA vez por virada, e é aqui que a
virada deposita. Amarrar a carga no mesmo ponto da renda é o que garante
que ela nunca chegue no meio de uma batalha que o jogador já decidiu
assistir desarmado. Ver scripts/match/interrupt_charges.gd.
```

<a id="spawn-beat-wave"></a>
## `spawn_beat_wave` — A LEVA NASCE DEPOIS DA JANELA (2026-09-14)

```
ONDE ELA NASCIA
Dentro de conclude_beat(), que roda no meio de start_beat() — ou seja, a
virada começava, as torres cuspiam, e SÓ ENTÃO a janela de decisão abria:

  vira o turno -> TORRES CUSPEM -> abre a janela -> jogador decide -> combate

QUAL ERA O PROBLEMA
O usuário achou pelo JUNTAR (ver docs/notas/match__wave_hold.md): "clico em
JUNTAR e a wave spawna normal, só junta na próxima... deveria ser a wave do
momento né?". E estava certo — mas o sintoma é maior que o JUNTAR: NENHUMA
decisão da janela podia afetar a leva daquele turno, porque ela já tinha
saído antes de a janela abrir. A decisão sempre chegava um turno atrasada.

ONDE ELA NASCE AGORA
Primeira coisa de commit_orders(), que é exatamente o instante em que a
janela fecha (ver MatchLoop: `reveal_until_ms = 0; commit_orders()`):

  vira o turno -> abre a janela -> jogador decide -> TORRES CUSPEM -> combate

EM TEMPO DE JOGO QUASE NADA MUDOU, e é por isso que a mudança é segura: o
mundo fica CONGELADO durante a janela, então os dois pontos são o mesmo
instante do relógio da partida. O que muda é a ordem em relação à DECISÃO.

O QUE FICOU PRA TRÁS, DE PROPÓSITO
- `_advance_projects` (a torre que ficou pronta) continua em conclude_beat,
  ANTES da janela: a torre nova aparece pro jogador decidir em cima dela, e
  ainda cospe na mesma virada, porque conclude roda antes de commit.
- A RENDA também fica antes: quem decide precisa do ouro desta virada na mão.

O CARIMBO
commit_orders tem dois caminhos de entrada (start_beat quando não há
revelação, e match_loop quando a revelação fecha). `_spawned_beat` garante
UMA leva por virada mesmo que um dia apareça um terceiro caminho.

ABERTURA INSTANTÂNEA
Se a primeira torre de um lado é concluída pelo atalho do Turno Zero (ou pelo
mesmo atalho em uma partida sem Turno Zero), ela pode entrar depois de
`spawn_beat_wave`. O commit pede então a leva somente da célula recém-concluída
e drena a fila na hora. Assim os dois lados recebem a primeira tropa na mesma
virada, sem repetir as torres que já haviam despejado.

O atalho remove apenas o cast: antes de concluir a torre, ele calcula a célula
adjacente normal e deixa o herói caminhar até ela. Isso conserva o movimento de
abertura sem reintroduzir projeto, barra ou interrupção.
```
