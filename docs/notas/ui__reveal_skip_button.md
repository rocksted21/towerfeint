# Notas de `scripts/ui/reveal_skip_button.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
reveal_skip_button.gd — o botão de PULAR A REVELAÇÃO, morando logo ACIMA da
placa do herói do jogador.

─── POR QUE ELE EXISTE ────────────────────────────────────────────────────
Cortar a fase de revelação era ESPAÇO/ENTER e nada mais (ver
order_planning._unhandled_input). Num jogo que é pra celular deitado (ver
[[project_padrao_layout_telas]]) isso é o mesmo que não existir: não há
teclado. Pedido do usuário 2026-09-07: "quero um botão, e não jogado em
qualquer lugar — algo simétrico e de acordo com o layout".

─── POR QUE ACIMA DA PLACA DO HERÓI, E NÃO NO DOCK ────────────────────────
Foi a escolha dele, e ela fecha melhor que as alternativas que eu tinha
proposto. As duas faixas de 38px no topo dos docks já têm dono e são
simétricas entre si: engrenagem à esquerda, relógio à direita (ver
MatchHUD.tscn). Enfiar um terceiro símbolo ali quebraria justamente a
simetria que aquela faixa existe pra sustentar.

Acima da placa, a simetria é de OUTRO tipo, e é a certa pra este botão: a
placa do herói é a coluna de informação da cabeça — nome, ouro, cargas —, e
o botão vira o degrau de cima dessa mesma coluna, no mesmo eixo, com a mesma
moldura arredondada e a mesma cor de time da plaquinha de ouro
(hero_status_pip._draw_plaque). Some junto com a revelação, então não
disputa espaço com nada no resto do turno.

─── POR QUE Node2D DESENHADO, E NÃO UM Button DE UI ───────────────────────
Porque ele acompanha a CABEÇA de um herói que anda, e o dono dessa
matemática (flutuação, recuo da fileira 7, crescimento do ultimate) é
hero_nameplate_layer._head_top. Um Control precisaria projetar mundo->tela
todo quadro e ainda assim escorregaria durante os zooms de encenação.
Perguntando a posição pra própria placa (plate_top()), os dois nunca
descolam — é a mesma lição do núcleo ancorado no vão da dock
(core_dock_anchor.gd), só que na direção contrária.

─── ELE MORA NA FAIXA DO NOME (2026-09-07, 2ª rodada) ────────────────────
Primeira versão pousou ACIMA da placa inteira e o usuário matou na hora:
"ficou muito pra cima, desça ele, pra ficar no lugar da posição do nome, ali
é um bom local". Ele está certo — aquela faixa já é espaço reservado da
coluna da cabeça (o nome flutua ali a partida toda) e não carrega número
nenhum, então o botão entra sem empurrar nada. O nome se recolhe enquanto
ele está no ar, pelo mecanismo que já existia (hero_nameplate_layer.
skip_button_cover).

Números no Inspector: tuning/reveal_skip_button_tuning.tres.
[[feedback_tunable_via_inspector]]
```

<a id="last-ms"></a>
## `_last_ms`

```
RELÓGIO DE PAREDE (2026-09-07). A revelação passa por congelamentos
dramáticos com Engine.time_scale = 0 (ver arcane_feint_match, freeze
kind="reveal") — e ali o `delta` do _process vira ZERO. O hover e o toque
ficavam LITERALMENTE congelados: o usuário passava o mouse e o botão não
mexia. Medir o tempo pelo relógio do sistema é a mesma correção de
[[feedback_frozen_block_wall_clock]]. Só a VIDA do botão usa isto; a
entrada/saída (_show) continua no delta do jogo, porque ela acompanha a
encenação.
```

<a id="pulse-clock"></a>
## `_pulse_clock`

```
Relógio do PULSO PARADO, em segundos reais acumulados (ver _draw). Anda pelo
mesmo relógio de parede do hover, e pelo mesmo motivo: a revelação passa por
congelamentos com Engine.time_scale = 0, e um botão que para de respirar
exatamente no momento em que o jogador está encarando a tela seria o oposto
do que ele foi feito pra fazer.
```

<a id="tick-hover"></a>
## `_tick_hover`

```
O ponteiro está dentro do retângulo desenhado? Feito por sondagem no
_process, e não por mouse_entered/exited: isto é um Node2D desenhado, não um
Control — não existem esses sinais. E o botão FLUTUA com a cabeça do herói,
então mesmo com o ponteiro parado a resposta pode mudar sozinha de um quadro
pro outro; sondar é o único jeito que não erra essa borda.
```

<a id="eased"></a>
## `eased`

```
NA FAIXA DO NOME: o pé do botão é a linha de base da palavra, e ele cresce
pra cima a partir dali — a mesma âncora que o nome usa (a letra também
nunca cresce pra dentro do herói). `gap_above_plate` é só uma folga fina
de ajuste fino pelo Inspector, não mais o salto que era.

ENTRA DESLIZANDO: nasce um pouco abaixo e sobe. Aparecer estático em cima
de um mundo que acabou de congelar não lê como "isto é novo, é seu".
```

<a id="team-color"></a>
## `team_color`

```
─── AS CORES: A MESMA RECEITA DOS BOTÕES DO MENU E DA SELEÇÃO DE HERÓI ───

O primeiro corte disto tinha HALO (anel largo por trás) aceso o tempo
todo. O usuário matou (2026-09-07): "tira esse efeito de luz; o efeito é
pra ocorrer APENAS quando passar o mouse em cima, e é pra iluminar o
botão DENTRO dele — a borda mais clara e dentro do botão como se
refletisse a luz; veja o exemplo dos botões do menu e da tela de seleção
de personagens, é aquilo que quero".

Ele está certo, e o UIKit já tinha aprendido essa lição na marra (ver o
bloco FILL_* em ui_kit.gd): auréola por trás foi a 2ª tentativa de lá e
também não resolveu — o que acende de verdade é o MIOLO trocando de cor
SÓLIDA. Aqui a receita é a mesma, com os mesmos dois movimentos:
  • a moldura CLAREIA (UIKit.HOVER_TINT_LIFT, "clarear preserva a matiz",
    e por isso a cor de time não é trocada por outra);
  • o fundo escuro vira a cor de time MISTURADA forte (UIKit.
    FILL_HOVER_MIX) — é isso que lê como luz dentro da caixa.
Parado: sem halo, sem pulso, sem nada. O botão só existe.
```

<a id="breath"></a>
## `breath`

```
─── O POP DE ESCALA (2026-09-07) ─────────────────────────────────────────
Relato do usuário: "está sem vida, passa o mouse ou clica e ele fica
sempre estático; veja o exemplo dos botões do menu". Cor sozinha não
resolve — foi exatamente a lição que o UIKit levou em 2026-09-02 ("o JOGAR
acende no hover e os cards ficam estáticos"): o que se NOTA é o botão
CRESCER no hover e ENCOLHER no toque (UIKit.HOVER_SCALE / PRESS_SCALE).
Aqui não há Control nem Tween — a escala entra na própria conta do
retângulo, em volta do CENTRO da caixa, e o _rect do clique cresce junto
(senão a borda quente do desenho não seria clicável).
`pop`, e não `scale`: Node2D JÁ tem uma propriedade `scale`, e uma local
com o mesmo nome sombreia a da classe base (aviso do GDScript).
─── O PULSO PARADO (2026-09-07) ─────────────────────────────────────────
"Deve ficar pulsando de leve pra sinalizar que é um botão e que é
importante, pra não ficar parado lá olhando pra tela." O hover e o toque
só respondem a quem JÁ encontrou o botão; o pulso é o que faz encontrar.

Ele MORRE conforme o botão acende (o `1.0 - lit`): assim que o ponteiro
chega, quem manda no tamanho é o pop do hover, e os dois movimentos não
brigam pelo mesmo pixel. E some junto com a entrada (`eased`), senão o
botão já nasceria tremendo no meio do deslize.
```

<a id="bloco-8"></a>
## `bloco-8`

```
O corpo da letra é INTEIRO (Press Start 2P é pixel de verdade, ver
nameplate_text.gd), então a folga é RECALCULADA a partir da largura
que a palavra passou a ter — multiplicar o padding pela escala
descentralizaria o texto no arredondamento.
```

## canto

2026-09-25: com o anel ligado o PASSAR mudou pro canto de baixo à ESQUERDA — a vaga
do ULTIMATE, que só existe no combate. Motivo (relato dele): colado embaixo do ouro
ele "brigava" com o toque do herói (EMOTE, um círculo de 18 px de mundo em volta
dele) — sobrava menos de um dedo entre os dois, e o leque do EMOTE ainda abria por
cima do PASSAR.

- Só aparece com a vaga livre (`PhaseSlotSwap.shows_sell`) e segura o toque no
  instante da troca (`cooling`), igual ao ULTIMATE.
- O botão continua morando no MUNDO (mesmo desenho, hover, pulso): o canto é medido
  em pixel de TELA e levado pro mundo pela transformada do próprio nó.
- A coluna da base tem só 124 px na tela e "PASSAR" em 18 ocupa 108; a margem
  esquerda é 10 porque a moldura-relógio da janela passa rente à borda (recuo 3 +
  traço 5). A folga de lado encolhe até `corner_min_pad` (4) e, se nem assim couber,
  a caixa encosta ~2 px no 1º grid — a letra NÃO encolhe (regra zero). Moldura de
  2 px (a de cima da cabeça é 4) pra letra respirar.
- Em cima da fileira de baixo da base: tocar ali já abria o PREPARAR mesmo.

`corner_in_ring` desligado devolve o lugar de antes (embaixo da plaquinha).

## Lado do canto (2026-09-25)
No canto do anel, o PASSAR fica embaixo à esquerda pro azul e embaixo à direita pro vermelho (`_local_build_team()`), espelhando a borda do tabuleiro usada pra medir a folga.
