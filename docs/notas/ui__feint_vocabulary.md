# Notas de `scripts/ui/feint_vocabulary.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
feint_vocabulary.gd — A PALAVRA do blefe, num lugar só.

Criado 2026-09-06 depois de três playtests presenciais: "testei com 3
amigos já, todos eu tenho que explicar o que é FEINT". FEINT é vocabulário
de esgrima/boxe — ninguém chega sabendo, e um botão que precisa de nota de
rodapé não é botão, é enigma.

MENTIR (e não FINGIR/BLEFAR): "fingir" é mais preciso mecanicamente mas é
morno; "blefar" pede pôquer; MENTIR diz na cara o que o jogador está
fazendo COM O OPONENTE, e é o único que ninguém precisa traduzir. Casa com
o loop do jogo, onde a mentira mordida devolve carga de INTERROMPER (ver
scripts/match/interrupt_charge_tuning.gd).

─── POR QUE UM ARQUIVO SÓ ───
O nome do JOGO continua Tower Feint, e a versão em INGLÊS vai usar FEINT no
botão. Então a palavra é uma variável de idioma, não uma decisão espalhada
por seis arquivos: trocar VERB aqui (e a linha do botão em
scenes/ui/MatchHUD.tscn, que é cena e não código) devolve o jogo inteiro
pro inglês. Os identificadores internos — game.selected_action == "feint",
os tipos de ordem "feint_capture"/"feint_upgrade"/"feint_profane", os ids
"feint_build:<slot>" — NÃO mudam: eles viajam na rede (ver
scripts/net/net_match.gd) e renomeá-los quebraria a compatibilidade entre
builds sem ganhar nada, já que o jogador nunca os lê.
```
