# Notas de `scripts/rituals/ritual_contest.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ritual_contest.gd — pedaço de ritual_system.gd (quebra de 2026-09-08): a
disputa de captura (2 heróis mirando o mesmo alvo), o lance secreto e a
resolução no estilo Rising Sun (vencedor paga o próprio lance, que vai
inteiro pro perdedor).
```

<a id="start-capture-contest-if-needed"></a>
## `_start_capture_contest_if_needed`

```
Só quem chama isto decide QUANDO um leilão pode abrir — hoje é só
ritual_progress._advance_projects, no instante em que um dos dois rituais
em disputa está a 1 batida de completar. Não chame direto na chegada do
herói: a barra tem que estar quase a 100% antes de decidir.
```

<a id="is-capture-contest"></a>
## `_is_capture_contest`

```
Vale pra QUALQUER par de rituais mirando a MESMA célula (evoluir x
profanar, capturar x construir, o que for) — o alvo não precisa ser
neutro; upgrade/profanar sempre miram torre já construída. Também exige
started_beat igual: os dois rituais precisam ter começado a canalizar NA
MESMA batida, senão quem já estava com a barra em andamento disparava o
leilão contra um rival que decidiu entrar bem depois.
```

<a id="resolve-capture-contest"></a>
## `_resolve_capture_contest`

```
Quem ganhar já concretiza o que estava fazendo no cast, na mesma hora que
vence (ver _finalize_contest_winner) — antes a barra terminava na batida
seguinte, dando à IA uma virada inteira pra transformar a vantagem num
INTERROMPER contra o próprio ritual que acabara de vencer o leilão.
```

<a id="finalize-contest-winner"></a>
## `_finalize_contest_winner`

```
Um FEINT vencedor é a única exceção que não conclui na hora: não tem nada
de verdade pra concretizar, então continua disfarçado de captura
(contest_winner o protege do próprio INTERROMPER da IA) até a hora normal
de se revelar sozinho.
```

<a id="show-floating-alert"></a>
## `_show_floating_alert`

```
blink_tail: pisca a ÚLTIMA palavra do texto (ex.: o número em "Forja Nível
2"). y_shift: desloca o aviso em Y (POSITIVO = pra BAIXO). expire_with_freeze:
o aviso morre junto com o fim do congelamento dramático em vez de esperar
o próprio `age`. boxless: sem a caixa escura atrás do texto — só a palavra
com contorno. Ver world_alert_overlay._draw_alerts.
```
