# Notas de `scripts/events/blackout_shield.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
blackout_shield.gd — O GERADOR: a interação do APAGÃO TOTAL (2026-09-03).

O PROBLEMA QUE ELE RESOLVE (fala do usuário): "o player deve interagir com o
evento pra se defender do apagão... pra não ficar passivo o jogo todo". Até
aqui o apagão era o único evento de mapa SEM verbo nenhum: o contador
corria, o mundo congelava três vezes e o jogador assistia todas as torres
apagarem. As torres religam sozinhas 1 turno depois, então não havia nem o
que "tomar" — o que faltava era poder ESCAPAR dele.

A REGRA, e por que ela é essa: "algo padrão... olha pro evento de WAVE
DUPLA: quando eu clico lá, no turno seguinte eu tenho wave reforçada". O
apagão não ganhou mecânica nova nenhuma — ganhou a MESMA gramática dos
outros eventos de mapa:

  1. clicou na célula      -> o herói recebe a ordem de ir lá;
  2. só você mandou        -> AS SUAS TORRES NÃO APAGAM (só as do rival);
  3. os dois mandaram      -> abre o LEILÃO SECRETO de sempre, e quem vence
                              é quem fica com as torres acesas;
  4. ninguém foi           -> apaga os DOIS, exatamente como era antes.
(2026-09-05: o item 2/3 não espera mais o herói CHEGAR lá — resolve pela
ORDEM, ver MapEventSystem.on_orders_committed. O herói ainda anda até o
gerador na tela, é só flavor; o jogo já sabe o resultado antes disso.)

O item 4 é o que dá peso à célula (pedido explícito do usuário): ignorar o
evento tem preço, e a pergunta da rodada vira "vale a virada do herói pra
manter minhas torres acesas?". O freio é o mesmo da relíquia — o custo de
oportunidade das batidas gastas andando até o centro.

POR QUE ESTE ARQUIVO É TÃO PEQUENO. Ele NÃO reimplementa clique, disputa,
leilão, arco elétrico, retrato online nem IA: o evento vive no MESMO slot
`game.map_event` da relíquia/célula de atributo, com um prêmio de tipo novo
("blackout_shield"), então todo esse encanamento (order_planning,
ritual_system._begin_order/stand_cell, MapEventSystem.on_orders_committed/
_open_contest, NetMatch.build_snapshot, AIBrain._add_event_options) já
funciona sem saber que este prêmio existe. O que mora aqui é só o que é
PRÓPRIO do gerador: o texto, o som e o efeito.

AGENDA (2026-09-05, reescrita duas vezes no mesmo dia — ver game.
BLACKOUT_WARNING_TURNS pro primeiro bug ("meu herói fica ali castando por 1
turno enquanto o apagão já rolou") e a decisão 2 em map_event_system.gd pro
segundo ("não quero cortar o cast, quero tirar o tempo que ele fica parado
lá no turno seguinte" — pedido que valeu pra TODOS os eventos de mapa, não
só o gerador)):
  -1  marcador acende + modal/congelamento -> `spawn()`: a célula fica
      clicável. Essa MESMA virada é de graça pra reagir e é a ÚNICA em que
      dá pra mandar o herói (_is_target_window_open fecha o clique depois
      dela — regra geral dos eventos de mapa).
   0  logo que blue_active/red_active desta virada ficam prontos (ANTES de
      o herói dar o primeiro passo visual), MapEventSystem.
      on_orders_committed já decide quem escapa — pela ORDEM dada, não pela
      chegada. TowerSystem._deploy_blackout_if_due (chamada na sequência,
      ainda dentro da mesma game._start_beat) solta o apagão sabendo o
      resultado na hora, quase sempre — só espera mais uma virada quando os
      DOIS mandaram (leilão aberto, resolve_contest só roda no COMEÇO da
      virada seguinte, ver game._start_beat). O herói ainda pode estar
      andando até lá na tela; isso não atrasa mais nada.
```

<a id="spawn"></a>
## `spawn`

```
Acende a célula. Chamado por TowerSystem._tick_blackout na virada em que o
marcador do apagão nasce — sem anúncio nem congelamento PRÓPRIOS: o apagão
já para o mundo e já fala nessa mesma virada, e duas pausas brigando pelo
Engine.time_scale é justamente o bug que a intro da célula de atributo
documenta em MapEventSystem._announce_prize.

Também não instancia marcador: quem desenha a célula é o nó do apagão
(game.blackout_node, com a contagem regressiva em cima) — ver
MapEventSystem._show_marker, que devolve sem criar nada pra este prêmio.
```
