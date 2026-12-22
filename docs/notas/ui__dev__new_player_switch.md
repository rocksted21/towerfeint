# Notas de `scripts/ui/dev/new_player_switch.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
new_player_switch.gd — o interruptor de TESTE "MODO NOVATO", 2026-09-03.

PRA QUE SERVE. A partida simplificada (sem evento, sem escolha de variante,
veterano com menos ouro — ver MatchConfig.simplified_run) só aparece pra
quem nunca venceu. Quem já tem vitórias no save não consegue ver o próprio
trabalho rodando sem apagar o progresso, e duas instâncias na mesma máquina
dividem o MESMO user://progression.cfg — então nem dá pra pôr veterano de um
lado e novato do outro sem um jeito de mentir.

Este interruptor é esse jeito: enquanto ligado, o Progression responde como
conta nova (0 vitórias). Nada é gravado no disco e o estado morre quando o
jogo fecha — é uma máscara de leitura, não um reset.

SÓ EM BUILD DE DEBUG. No jogo exportado a linha `if OS.is_debug_build()`
abaixo nunca passa e o interruptor não existe — ninguém consegue se declarar
novato pra pegar o handicap de ouro do adversário.

Mora na ESCOLHA DE HERÓI, DENTRO da coluna central, logo acima do JOGAR —
decisão do usuário: é a última tela antes de QUALQUER partida (a IA sai
daqui, o lobby online também), então ligar ali é testar o jogo desde o
primeiro frame, como um jogador novo o veria.

DENTRO DA COLUNA, e não ancorado num canto (1ª tentativa, 2026-09-03): num
canto ele dependia de a tela ter a altura que eu supus e ficava do tamanho do
texto, escuro sobre escuro — o usuário simplesmente não achou ("como eu marco
que sou novato???"). Num container ele não tem como sumir: entra na fila da
coluna, do lado do botão mais clicado da tela.

Entra em CÓDIGO, sem tocar em HeroSelect.tscn — a cena é do usuário (mesma
regra do botão VOLTAR ali do lado).
```
