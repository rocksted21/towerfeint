# Notas de `scripts/rendering/build_focus_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
build_focus_tuning.gd — os números do FOCO NA ZONA DE CONSTRUÇÃO
(2026-09-08).

Pedido do usuário depois de jogar com um amigo: "ele não entendeu direito
onde é que tinha que fazer as torres... e no terreno do vampiro a cor da
lane de combate e a da zona de construção é bem parecida, ficou difícil de
explicar. Reforçar o halo azul, talvez escurecer a lane de combate e as
tropas, igual temos no turno zero de preparação".

É a MESMA ideia do TurnZeroLaneDim (a abertura já apagava o miolo do campo
pra sobrar aceso só onde se constrói), só que agora em TODA fase de decisão
— que é justamente quando o jogador pode plantar torre. O reforço do HALO
azul mora no outro lado do par, em relight_tuning.gd (tile_hold_*).

Instância padrão em res://tuning/build_focus_tuning.tres.
```

<a id="lane-tint"></a>
## `lane_tint`

```
O tint da LANE DE COMBATE (o chão pintado por onde as tropas marcham) na
fase de decisão. Multiplica o modulate que a cena de terreno já tem.

Mais claro que o prep_lane_dim_color do Turno Zero (0.34) de propósito: lá
é uma sombra ÚNICA, com a tela de abertura por cima; aqui ela entra e sai a
cada virada, com a partida inteira acontecendo dentro dela. Escuro demais
viraria piscada de tela a cada 7 segundos.
```

<a id="troop-tint"></a>
## `troop_tint`

```
O tint das TROPAS (corpos, corpos caídos e barras de vida). Mais suave que
o do chão: a tropa continua sendo informação que o jogador precisa ler
enquanto decide — a ideia é ela PARAR DE COMPETIR com o grid azul, não
sumir.
```

<a id="combat-tint"></a>
## `combat_lane_tint` / `combat_troop_tint`

```
DECISÃO DE 2026-09-12, SUPERADA EM 2026-09-16. Pedido original depois de ver
as duas fotos lado a lado: "achei visualmente MUITO mais agradável olhar a
lane com esse visual mais escuro da fase de construção — deu uma profundidade
na lane". O plano era deixar a sombra como estado normal do chão: em combate
a lane já ficava em `combat_lane_tint`, e a fase de decisão descia mais um
degrau até `lane_tint`.

ATUALIZAÇÃO DE 2026-09-16: o usuário removeu a sombra durante o combate e
pediu para mantê-la somente no turno de construção de torres. Por isso
`combat_lane_tint` é branco: conserva o `modulate` original enquanto o combate
acontece. Na fase de planejamento, a interpolação vai do valor original até
`lane_tint`.

`combat_troop_tint` permanece branco; as tropas não são escurecidas durante
o combate.
```
