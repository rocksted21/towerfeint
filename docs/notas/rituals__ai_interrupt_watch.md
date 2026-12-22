# Notas de `scripts/rituals/ai_interrupt_watch.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ai_interrupt_watch.gd — o INTERROMPER da IA dentro do COMBATE (2026-09-06).

─── POR QUE ELE PRECISOU NASCER ───
Desde que o compromisso mudou de lugar (ver arcane_feint_match._commit_orders),
a IA escolhe a ordem dela no FECHAMENTO da janela de decisão — no mesmo
instante que o jogador, sem ver a escolha dele, que é o que um jogo de blefe
pede. Só que o INTERROMPER não é uma ordem como as outras: pra escolhê-lo é
preciso ter o que cancelar, e com o ritual de 1 virada (EconomyTuning.
project_ticks) o ritual do jogador só existe alguns segundos DEPOIS daquele
instante — ele nasce em game.blue_project quando o herói azul chega no alvo,
já com o combate rolando.

Resultado: `AIBrain._add_interrupt_options` lia um `blue_view` sempre vazio.
A IA não quebrou, ela ficou AUSENTE — parou de cancelar, e o blefe do jogador
virou lucro garantido.

─── A FORMA DA CORREÇÃO ───
Não adiantar informação pra ela (ver a ordem do jogador antes de comprometer
a dela seria trapaça), e sim dar à IA O MESMO VERBO que o jogador tem: na
janela você COMPROMETE, na batalha você CHAMA (ver TurnPhase.can_interrupt).
Os dois passam a olhar o mesmo tabuleiro, com o mesmo relógio correndo e a
mesma dúvida — "isso é verdade ou é blefe?".

E a simetria é literal, não só de espírito: este arquivo executa pelo MESMO
caminho do botão do jogador (ver OrderPlanning._interrupt_now / o ramo
"interrupt" de _plan_at) — herói sai na hora, sem esperar a virada, e só sai
se estiver livre. Nada de atalho de IA.

─── O QUE ELE NÃO FAZ ───
Não julga nada. "Vale a pena?" é pergunta de cérebro e mora em
AIBrain.reactive_interrupt_option, que já cobra o pedágio de largar o próprio
ritual, o ouro e o espaço pra encostar. Aqui só existe QUANDO: uma vez por
virada, depois de um tempo de reação sorteado.

Nasce em arcane_feint_match._ready (mesmo padrão dos outros delegates) e é
tickado no bloco de simulação de _process — ou seja, nunca durante a janela
de decisão, nem numa pausa dramática, nem no cliente online.
```

<a id="bloco-2"></a>
## `bloco-2`

```
O relógio de reação só anda quando há ritual aceso pra ler — antes disso
não há nada a reagir, e começar a contar no topo do combate gastaria a
leitura inteira em cima de um tabuleiro vazio.
Atordoada pela própria mordida: nem começa a pensar (ver
scripts/match/hero_stun.gd). Sem isto ela gastaria a leitura da virada
inteira num cancelamento que _try_resolve_interrupt vai recusar.
```

<a id="bloco-3"></a>
## `bloco-3`

```
DECIDIU SIM, mas o herói dela ainda está a caminho de cumprir a ordem
desta virada. Igual ao jogador, que nesse caso só consegue ENFILEIRAR
(ver o ramo "interrupt" de OrderPlanning._plan_at) — e enfileirar aqui
seria repetir o bug que este arquivo existe pra corrigir: chegaria uma
virada tarde, com o ritual já concluído. Espera o herói chegar e tenta de
novo, ainda dentro desta virada.
```

<a id="reta-final"></a>
## RETA FINAL (2026-09-23)

```
"Fecha pros dois": a IA também não morde quando as tropas que seguram a
virada ficam a até 2 grids da chegada (InterruptFinalStretch.closed()). Só sai do tick — não marca
`_decided`, porque a virada acaba logo em seguida e a próxima sorteia tudo de
novo. A mordida OBRIGATÓRIA da aula do MENTIR passa por cima: ela não é
decisão da IA, é a lição, e travar ali poderia prender a guia.
```

## Tarefas na casa — 2026-10-02

Fora da aula forçada, o observador respeita a trava do +MANA: não interrompe
um ritual para escapar da exposição. No +OURO, só cancela a mineração após
`_begin_order` conseguir iniciar INTERROMPER, antes do próximo tick do ganho.
Isso evita receber ouro no frame de abandonar a tarefa; recusa conserva o cast.
