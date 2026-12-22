# Notas de `scripts/effects/obra_andaime.gd`

No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO.

<a id="cabecalho"></a>
## `cabecalho`

```
O ANDAIME (2026-09-16, pedido do usuário). Com a virada sem relógio
(combate até a última tropa, ver docs/notas/match__combat_phase.md) a barra de
progresso do ritual deixou de medir alguma coisa, e o CastRing já não tem mais
barra nem anel. A torre crescendo junto com a barra (a prévia antiga de
RitualVisuals.sync_tower_grow_preview_team) perdeu o sentido junto.

No lugar dela: um canteiro de obra. Arte do PixelLab, estilo puxado da
prateleira do CraftPix (arte_ideias/obra/, com as prévias e os quadros soltos):

  martelando_*  loop enquanto a obra está viva (martelinho + poeira)
  desabando_*   em pé -> pilha de tábuas (interpolação do PixelLab entre o
                andaime e o estado desabado)

Dois tamanhos, escolhidos pelo FOOTPRINT do arquétipo (game.TOWER_FOOTPRINTS):
  largo 64×64     alcance (2×2) e especial (3×2) — o usuário: "a de 64 pode
                  ser usada no especial também, aí economiza"
  estreito 32×64  melee_base e melee_especial (1×2)

Centrado no MEIO do footprint (o mesmo ponto do CastRing e da marca de
cancelamento), então o de 64 cobre o 2×2 inteiro e o estreito cobre as duas
células do 1×2.

TRÊS lugares usam o andaime:
1. OBRA VIVA — sync_team, chamado por RitualVisuals.sync_tower_grow_preview_team
   (host no loop, cliente a cada quadro). Obra real e BLEFE de obra têm a MESMA
   cara: qualquer diferença entregaria o blefe.
2. INTERROMPER — a cena do cancelamento (CancelScene) desenha o andaime tremendo
   na preparação e desabando depois do golpe, no lugar do anel+barra+cacos. A
   marca ganha "obra": "largo"/"estreito" (ritual_freeze.mark_cancelled_ritual),
   que vai no retrato junto com o resto de cancel_marks — o cliente desenha igual.
   No blefe mordido os "K" da risada continuam, por cima do andaime caindo.
   Ritual PAUSADO cancelado não tinha andaime na tela: segue com a barra antiga.
3. BLEFE QUE NINGUÉM MORDEU — collapse_unbitten_feint, no fim do ritual
   (RitualProgress._complete_project, ramo do feint). "Essa mesma animação pode
   ser usada pra quando fizer o feint e o oponente não morder."

Desligar em tuning/obra_andaime_tuning.tres (enabled = false) volta a torre
crescendo e a barra da cena do cancelamento, pra comparar.

Só CONSTRUIR tem andaime por enquanto. EVOLUIR/CAPTURAR/VENDER ainda usam o que
tinham; a família planejada (andaime em volta da torre, mastro com bandeira,
placa de venda) está na conversa de 2026-09-16.
```

<a id="relogio-de-parede"></a>
## `relogio-de-parede`

```
O blefe fecha no FIM do combate e a janela de decisão seguinte congela o mundo
(Engine.time_scale 0). Um AnimatedSprite2D tocando normal ficaria parado no 1º
quadro a janela inteira. Por isso o andaime que DESABA sozinho escolhe o quadro
na mão, com Time.get_ticks_msec() (ver feedback de "bloco congelado usa tempo
de parede"). O andaime vivo, ao contrário, usa o tempo do mundo de propósito:
com o mundo parado o martelo para junto.

A cena do cancelamento já contava tempo de parede; ela usa collapse_state com o
mesmo relógio dela, então os dois caminhos caem no mesmo ritmo.
```

<a id="sync-team"></a>
## `sync_team`

```
Mesmo molde da prévia antiga: um nó por time, vivo enquanto
ritual_system._project(team) for obra (type "tower" ou "feint" com slot).
Reaproveita as vagas game.tower_grow_preview_blue/red e
game.tower_grow_slot_blue/red (que aqui guardam "largo"/"estreito" em vez do
slot) pra não crescer a fachada. Nó novo só quando o tamanho muda.

z_index 1, igual à torre de verdade: quando a obra conclui, o andaime some e a
torre nasce no mesmo quadro, sem pisca.

INTERROMPER mata o andaime vivo NA HORA (RitualProgress, logo depois de matar o
CastRing): durante o congelamento do cancelamento o loop não passa por este
sync, e sem isso o andaime vivo ficaria de pé por cima do que está desabando.
```

<a id="collapse-unbitten-feint"></a>
## `collapse_unbitten_feint`

```
Nasce por HeroUltimateFx.spawn_ex, que é o nascedor genérico de efeito com
propriedades E já grava o efeito pro cliente online (record_ultimate_fx ->
net_vfx_replay "ufx"). As propriedades wide/collapsing entram antes do
add_child, então o _ready já sabe que é pra desabar. spawn_ex põe o nó na faixa
de profundidade "abaixo dos atores" (z -2 absoluto), que é a mesma altura da
torre (z 1 sobre a raiz em -3).

Tira o andaime vivo do time na hora, antes de nascer o que desaba: sem isso, num
quadro em que o sync não roda, os dois apareceriam juntos.
```
