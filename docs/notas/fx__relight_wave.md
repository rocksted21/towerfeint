# Notas de `scripts/fx/relight_wave.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
relight_wave.gd — o RELÓGIO ÚNICO do religamento em cascata (2026-09-06).

Quando a fase de COMBATE acaba e o jogador volta a poder agir, duas coisas
acendem: os botões da dock (ver scripts/ui/dock_relight_layer.gd) e as
células onde ele pode construir (ver
scripts/rendering/build_zone_relight_layer.gd). São dois desenhos em dois
canvas diferentes, mas UMA onda só — então o tempo dela mora aqui, e os
dois lados só perguntam "quanto já chegou no meu atraso X?".

─── POR QUE RELÓGIO DE PAREDE ───
Time.get_ticks_msec(), e não `delta` acumulado: a fase de decisão nasce de
um CONGELAMENTO dramático (ritual_system._begin_dramatic_freeze), e lá
Engine.time_scale é 0 — `delta` chega ZERO em todo _process. Uma animação
por delta ficaria parada exatamente na única fase em que ela precisa rodar.
Mesma decisão do cancel_scene.gd e do hero_nameplate_layer._stage_hide.

─── QUEM DISPARA ───
Ninguém precisa avisar. `tick()` inicia a onda quando `game.beat` muda; isso
cobre o modo padrão de combate contínuo, que não abre planning/reveal. No modo
configurável com janela, a borda de `TurnPhase.planning_open()` também inicia a
onda se ainda não começou naquele beat. No cliente, `game.beat` chega pelo
retrato do host e cada aparelho anima a própria zona localmente — sem campo ou
RPC visual novo.

Nasce em match_bootstrap (game.relight_wave) e é lido pelas duas camadas.
```

<a id="front-top"></a>
## `_front_top`

```
A FRENTE: a linha que desce a tela acendendo o que encontra. `_front_top` e
`_front_bottom` são alturas de TELA (o centro do primeiro e do último
degrau de botões) e `_front_span`, o tempo que ela leva pra ir de uma à
outra. Quem preenche é a camada da dock, que é dona dos degraus; quem lê é
o chão, que só quer saber "quando a frente chega na minha altura?".

Mora aqui, e não em cada camada, porque é justamente o que as duas têm que
ter EM COMUM — duas réguas separadas dariam duas ondas parecidas, que é o
que se lê como bug.
```

<a id="last-frame"></a>
## `_last_frame`

```
Guarda de reentrância: as duas camadas chamam tick() no mesmo quadro (e a
ordem entre elas depende da árvore de nós). Sem isto, a segunda chamada
leria `_was_open` já atualizado pela primeira e a borda passaria batido em
metade dos quadros.
```

<a id="active"></a>
## `active`

```
Ainda há alguma coisa se mexendo? `longest_delay` é o atraso do último
elemento de quem está perguntando — cada camada tem o seu (a dock acaba bem
antes do chão, que é mais largo). Serve pra sair cedo do _draw e não pagar
desenho nenhum no resto da fase.
```
