# Notas de `scripts/rituals/ritual_orders.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ritual_orders.gd — pedaço de ritual_system.gd (quebra de 2026-09-08): dar
início a uma ordem (mover/construir/interromper/...), o passo a passo do
herói andando, e o que acontece quando ele chega (começar/retomar/
empurrar pra pausa o ritual atual).
```

<a id="maybe-abandon-departed-project"></a>
## `maybe_abandon_departed_project`

```
Larga o ritual PRÓPRIO na hora em que MOVER ou o ULTIMATE vai tirar o
herói de perto dele — sem isso a barra ficava "viva" pra sempre, decaindo
em silêncio mas desenhada como se ainda progredisse.
Só MOVE e hero_ultimate passam por aqui incondicionalmente. INTERROMPER
saiu desta lista (2026-09-08): é uma AUSÊNCIA CURTA e o herói volta
sozinho (ver _heading_to_interrupt em ritual_progress.advance_projects) —
abandonar aqui fazia a própria torre nunca fechar quando o clique
acontecia a 1 tick do fim. Uma ordem de OUTRO ritual num alvo diferente
também não entra aqui: ela já empurra o ritual atual pra pausa sozinha
(ver execute_arrived_order), que é recuperável de propósito.
```

<a id="move-target"></a>
## `move_target`

```
RELÍQUIA: os dois heróis clicam na MESMA célula do evento.
Manda cada um pra uma face diferente dela pra não brigarem pelo
mesmo quadrado no multiplayer. order.target continua sendo a
célula da relíquia — MapEventSystem.on_orders_committed lê esse
target pra decidir quem foi buscar.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Avisa o tutorial no INSTANTE do clique: a ordem nasce e morre
dentro do mesmo quadro (a investida tem time stop), então
ninguém mais chegava a "ver" a ordem passar por
TutorialSystem._blue_has_order_of_type.
```

<a id="send-hero-back-to-paused-ritual"></a>
## `send_hero_back_to_paused_ritual`

```
Volta automática ao ritual em pausa: quando o herói acaba o que largou o
ritual pra fazer e não há NADA a fazer, ele anda de volta sozinho e
retoma. Vale pra qualquer pausa, congelada ou punida — `_frozen_pause` só
decide QUANTO progresso sobrou, não SE o herói volta. Sem punição extra na
volta: o custo já é o tempo gasto.
```

<a id="send-hero-back-to-active-project"></a>
## `send_hero_back_to_active_project`

```
Volta automática pro RITUAL PRÓPRIO ainda ATIVO, depois de um INTERROMPER:
diferente da função acima, aqui o ritual NUNCA saiu da vaga ativa (ver
_heading_to_interrupt, que só congela o progresso enquanto o herói está
longe) — então não há ordem nenhuma pra reabrir, só falta o herói andar de
volta pro `stand_cell`.
```

<a id="hero-is-idle"></a>
## `hero_is_idle`

```
Herói ocioso = sem ordem ativa, sem caminho pendente, sem ritual (vivo ou
pausado) e sem tentativa de interromper em andamento. Sem guarda de
"ordem selada esperando": ficar parado é um TELL, e o herói tem que voltar
pro cantinho e esperar lá mesmo com uma ordem pré-marcada (sem ouro)
engatilhada.
```

<a id="send-idle-hero-home"></a>
## `send_idle_hero_home`

```
Depois de terminar qualquer ação, o herói ocioso volta andando pro
cantinho dele na fileira 7. Não mexe durante congelamento dramático,
leilão de captura, nem enquanto o herói guarda uma relíquia.
`ignore_freeze` é a porta que HeroHomecoming usa: na FASE DE DECISÃO o
mundo está parado, mas o herói sem mais nada a fazer volta pro cantinho
mesmo assim.
```

<a id="bloco-9"></a>
## `bloco-9`

```
Relíquia de evento de mapa: se o herói já está do lado dela, precisa
ficar parado até o contador zerar, senão ela se perde. `not
has("won_by")`: assim que o LEILÃO resolve a relíquia já tem dono, não
há mais nada a perder ficando parado — o perdedor não trava mais aqui.
```

<a id="bloco-10"></a>
## `bloco-10`

```
Sem punição de abandono SÓ quando a próxima ação é
construir/evoluir torre: a pausa fica congelada (`_frozen_pause`)
e volta 100% por "VOLTAR AO RITUAL". Feint/captura/profanar/roubo
derretem a pausa normalmente.
```

<a id="project"></a>
## `project`

```
`stand_cell` = a célula em que o herói está PLANTADO enquanto casta
este ritual — guardada aqui (a chegada é o único instante indiscutível)
pra ele VOLTAR EXATAMENTE PRA CÁ quando o ritual é pausado e retomado.
Sem isto a volta recalculava por _find_free_adjacent_cell, cujo
desempate é distância: ele voltava do INTERROMPER por outro lado e
parava numa fileira diferente da que tinha saído.
```

<a id="bloco-12"></a>
## `bloco-12`

```
Captura da FORJA central: o aviso "Capturando" é desenhado por
MatchRenderer._draw_forge_capture_hint enquanto a barra enche.
O som de "castando" começa sozinho no próximo frame, puxado por
_sync_cast_loop_audio olhando pra game.blue_project/red_project.
Se o rival já está do lado esperando com um INTERROMPER na mão, o
ritual morre no mesmo instante em que nasce.
```
# Faixa interna do ULT da IA — 2026-10-01

O ramo `hero_ultimate` passa `order.get("band", -1.0)` ao motor. A estratégia
pode escolher automaticamente a frente de defesa/ataque. Ordens sem a chave
conservam o comportamento automático anterior. Ver `rituals__hero_ai.md`.
