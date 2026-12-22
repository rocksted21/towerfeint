# Notas de `scripts/ui/lobby/new_player_prompt.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
new_player_prompt.gd — o aviso "NOVO JOGADOR" do lobby, 2026-09-03.

QUEM VÊ. Só o VETERANO, e só quando o outro lado da sala ainda não terminou
o aprendizado (nunca venceu — ver Progression.events_unlocked). O novato
NÃO vê nada disto e não decide nada: ele nem sabe que existe um evento pra
faltar. Pedido do usuário, palavra por palavra: "quem tem que ter opção de
aceitar jogador novato sem evento seria o player antigo".

QUANDO ELE APARECE. SEMPRE que um novato está na sala e eu não sou um —
independente do botão JOGAR COM NOVATO do rodapé. O botão é a preferência
que vai valer na futura fila de PROCURAR SALA (lá não há a quem perguntar);
aqui, com a sala montada, a decisão é tomada olhando pra ela. Foi ordem
direta do usuário depois de eu ter feito o botão calar o aviso: "agora você
escondeu o aviso! deixa aquela mesma janela de aviso que tava antes".

O QUE ELE ESTÁ ACEITANDO. As duas coisas que a partida simplificada corta
(ver MatchConfig.simplified_run): o evento da abertura e a escolha de
variante de torre. Estão escritas no corpo do aviso porque é a única vez que
alguém vai ler isso.

VALE NOS DOIS PAPÉIS. O veterano pode ser o host (o novato entrou na sala
dele) ou o convidado (ele entrou na sala do novato) — nos dois casos é a
MESMA tela; quem descobre e avisa é o host, ver lobby_screen.
```

<a id="bloco-2"></a>
## `bloco-2`

```
TEXTO DE CELULAR (2026-09-03, o usuário vendo o 1º print: "tem que ser 4x
menos texto e a fonte maior"). A versão anterior tinha 55 palavras em
corpo 14 — parágrafo de manual numa tela de 5 polegadas, que ninguém lê e
que faz o botão de baixo ser apertado no escuro.

Sobrou o essencial em três linhas: quem é o outro, o que a partida perde,
e o que EU pago. O resto (que isto vale só pra esta partida, que a
preferência mora no rodapé) não cabe e não muda a decisão — quem quiser
saber tem o botão JOGAR COM NOVATO com tooltip ali fora.
```
