# Notas de `scripts/rendering/adorno_build_clear.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
adorno_build_clear.gd — A OBRA JÁ TIRA O ADORNO (2026-09-09, pedido do
usuário: "quando eu começar a construir, já faz o efeito do Adornos_sair —
está feio as duas coisas ali").

Antes disto o adorno só saía quando a TORRE nascia (ver
terrain_adorno_sair.clear_under, chamado de tower_nodes._sync_tower_node),
então a obra inteira — coluna do ritual, herói canalizando, fantasma da
torre — acontecia POR CIMA da tumba.

Agora o adorno sai no instante em que a ordem é selada na célula
(tower_ghost._confirm_tower_ghost, o único ponto por onde a construção real e
o blefe de construção passam). O MENTIR sela do mesmo jeito, DE PROPÓSITO: se
só a construção de verdade limpasse o chão, o blefe seria lido de graça — o
adiantamento do efeito não pode virar uma janela pro rival.

Como o MENTIR é uma mentira de construção, no fim dela o adorno VOLTA (ver
TerrainAdornoSair.restore) — e o mesmo vale pra qualquer obra que morre sem
torre: interrompida, cancelada, ou que nunca teve ouro.

QUEM DECIDE O FIM. Ninguém avisa este módulo — ele PERGUNTA, num tick por
quadro (match_effects._redraw_world), se a obra daquela célula ainda está de
pé em algum lugar do estado local (ordem preparada, ordem ativa, projeto em
curso, projeto pausado). Perseguir os caminhos de cancelamento um a um daria
um esquecido, e o esquecido é uma tumba que sumiu pra sempre.

A FOLGA (GRACE_MS). No CLIENTE online o clique vai pro host e a ordem só
volta no retrato seguinte: por alguns quadros NADA no estado local aponta pra
aquela célula. Sem a folga o adorno voltaria no quadro seguinte ao clique e
piscaria de novo quando a obra chegasse.

SEGUNDO PONTO DE ENTRADA — A IA NÃO CLICA (2026-09-09, bug relatado pelo
usuário: "o ritual e o mentir devem ser iguais [do lado vermelho] e não estão
saindo"). `begin()` só era chamado de `tower_ghost._confirm_tower_ghost`, que
é disparado pelo CLIQUE do jogador azul selando a ordem. A IA vermelha nunca
clica — a ordem dela (`enemy_order`) só vira `red_active` dentro de
`beat_cycle.commit_orders`, na virada. Sem um segundo `begin()` ali, a tumba
do lado vermelho nunca saía cedo — nem pra torre real, nem pro MENTIR, os
dois vinham do mesmo `_begin_order` sem overlay nenhum antes. Corrigido
chamando `adorno_build_clear.begin(enemy_order.target, slot)` logo depois de
`game.red_active = enemy_order`, com a mesma checagem de tipo
(`"tower"` ou `"feint"` com `slot`) que o lado azul já usa.
```
