# Notas de `scripts/towers/tower_aim.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
A ORDEM DE MIRA por torre, 2026-09-18.

DE ONDE VEIO
Pedido do usuário depois da build tank do Orc: "devemos ter a opção de nos
defender fazendo as torres atacarem quem tem mais vida... ou menos vida, pq aí
mata todas as tropinhas dele e ele só fica com o tank". A referência era o
menu de prioridade de alvo do Bloons TD.

O QUE NÃO SE FEZ, E POR QUÊ
Menu por torre DURANTE o combate, como no Bloons. O combate aqui trava o dock
de propósito (turn_phase.can_act), o jogo é de celular e a regra do projeto é
"decidiu, acabou" — micro de alvo por torre a cada virada seria justamente o
clique a mais que vira bug. Ele mesmo fechou: "na hora de plantar/evoluir, a
torre nasce com a ordem dela".

AS TRÊS ORDENS
  near  PERTO    o alvo mais próximo. É o comportamento de sempre, e o padrão.
  tank  + VIDA   quem tem mais vida agora — fura a build tank.
  weak  - VIDA   quem tem menos vida — limpa a tropinha e deixa o tank sozinho.
Vida é a ATUAL (troop.hp), não a máxima.

ONDE SE ESCOLHE
Um botão só no menu de contexto, que GIRA (um toque no celular):
"MIRA: PERTO" -> "MIRA: + VIDA" -> "MIRA: - VIDA".
- na CÉLULA VAZIA ele escolhe com que ordem a torre vai nascer
  (game.pending_tower_aim -> queued_order["aim"] -> project["aim"] ->
  TowerAim.set_for na conclusão do ritual, mesmo caminho da variante A/B);
- na TORRE DE PÉ ele troca a ordem na hora, de graça, sem selar a virada.
Só na fase de decisão: o menu inteiro fica desabilitado no combate
(can_inspect_towers), e a mira vai junto. Some durante a aula da primeira
partida, igual a VENDER/ENVIAR.

ONDE MORA
game.tower_aims (célula-âncora -> chave). PERTO é AUSÊNCIA da chave, pra não
engordar o keyframe. Some em TowerSell (vender/enviar) e na CAPTURA — a mira é
do dono, quem captura recebe a torre em PERTO.

ONDE PEGA
- TowerDamage._enemy_indices_in_tower_range: o caminho comum de toda torre
  (inclui o LEQUE da elite, que é o caso grande — a ordem decide QUAIS 3 dos
  alvos da janela ela acerta, ver elite_max_targets).
- infernal_tower (alcance e o feixe do Beholder) e vampire_tower (caixão,
  rajada de esqueletos), que montam a lista de alvos por conta própria.
- NÃO pega no que mira ALIADO: buff de escudo/arma e o ricochete do escudo
  (tower_support), que escolhem pelo aliado, não pelo inimigo.

ONLINE
Duas rotas, e nenhuma delas é ordem de virada:
- construir: a mira viaja dentro do intent do cliente ("aim" em
  _translate_intent), igual à variante;
- trocar a mira de uma torre pronta: NÃO EXISTE MAIS (2026-09-22). O canal
  próprio (client_send_tower_aim -> _on_order_received("tower_aim")) saiu
  junto com a faixa do menu.
O host valida dono e fase. game.tower_aims entra no snapshot ao lado de
tower_variants, então o cliente enxerga a verdade do host.
NÃO TESTADO AO VIVO em 2 máquinas.
```

<a id="a-faixa"></a>
## A FAIXA no lugar do título — REMOVIDA em 2026-09-22

```
A mira passou a ser escolhida SÓ na aba TORRES do loadout (BUILDS), e a
torre nasce com ela (tower_build._start_tower_build ->
Progression.tower_aim_default). O padrão é PERTO pros quatro arquétipos.
Pedido do usuário: "ordem de mira vai ser escolhido somente lá em builds,
assim simplifica". Saiu junto o arquivo scripts/towers/tower_aim_strip.gd.
Abaixo, o histórico de como a faixa era.
```

## (histórico) A FAIXA no lugar do título (2026-09-18, segunda versão)

```
A primeira versão era um Button de texto no fim da lista de ações do menu:
"MIRA: PERTO", fonte 15. Reprovado na hora — "a ideia é boa mas a execução
não, está muito pequeno isso, tira esse botão".

O QUE ELE PEDIU, E O QUE FOI FEITO
- sai o botãozinho, sai o texto "CÉLULA VAZIA" (não dizia nada e ocupava a
  linha nobre do menu);
- no lugar dele, uma FAIXA larga, simétrica com a fileira de cartões: ícone
  grande à esquerda + texto grande dourado (PressStart 20) no centro;
- ícones do acervo, mesma família dos cartões: alvo (botoes_ui/distancia.png)
  pra MAIS PERTO, coração pra cima (buff_vida) e coração pra baixo
  (debuff_vida) pras duas de vida.

REGRAS DA FAIXA
- só substitui o título quando a célula NÃO tem torre; no menu de uma torre de
  pé o título ("ELITE · NV 2") fica e a faixa entra logo abaixo, porque ali o
  título identifica a peça;
- um toque gira PERTO -> MAIS VIDA -> MENOS VIDA e o menu reabre mostrando a
  nova (TowerContextMenu._queue_tower_menu_action, ramo "aim");
- no combate ela aparece mas desabilitada, como todo botão do menu.

Código: scripts/towers/tower_aim_strip.gd (só o desenho), TowerAim (texto,
ícone e regra).
```

<a id="card-desc"></a>
## A aba TORRES do loadout (2026-09-18, quarta passada)

```
Pedido seguinte, no mesmo dia: "a configuração inicial que ele quer
começar pra cada torre" — decidir de antemão, não a cada construção, com
que ordem cada arquétipo prefere nascer. Isso é o cartão TowerAimLoadoutRow
(ver docs/notas/ui__hero_select__tower_aim_loadout_row.md) por cima da
seção TORRES do loadout, que até então era só um cartão travado "EM BREVE".

CARD_DESC é a descrição curta de cada ordem NESTE cartão — corpo grande
(fonte proporcional, não a pixel), então pode ter acento; TITLE continua
vindo de `label()`, que é a versão sem acento pensada pra faixa em combate.
A escolha vira Progression.tower_aim_default(slot) e injeta em
game.pending_tower_aim no instante em que o jogador escolhe o arquétipo pra
construir (ver docs/notas/towers__tower_build.md#pending-tower-aim) — a
faixa do menu de contexto continua podendo girar só aquela torre, sem
mexer na preferência salva.
```

<a id="alvo-e-cor"></a>
## "ALVO:" e a palavra colorida (2026-09-18, terceira passada)

```
Pedido: "ficou um bom espaço no texto ainda, dá pra pôr ALVO: MAIS VIDA /
ALVO: MAIS PROXIMOS / ALVO: MENOS VIDA. Coloque uma cor verde no MAIS e
vermelha no MENOS."

COMO FICOU
- o texto virou RichTextLabel (só por causa da cor de UMA palavra): "ALVO: "
  dourado, MAIS em verde #7ddc5a, MENOS em vermelho #e8544a — as mesmas cores
  das setinhas dos ícones buff_vida/debuff_vida;
- PROXIMOS sem acento: Ó em caixa alta na fonte pixel sai com acento dobrado;
- se a frase inteira não couber, cai o "ALVO: " e fica só "MAIS PROXIMOS", no
  mesmo corpo 20. Encurta o texto, nunca a fonte.

A LARGURA DO MENU
TowerAimStrip.min_width() mede o MAIOR dos três textos (nunca o atual — senão
o painel mudava de largura a cada toque e pulava debaixo do dedo) e o menu de
torre cresce até ela. Como o painel ficou mais largo que a fileira de cartões,
TowerUpgradeIconRow.build ganhou `panel_width` e CENTRA as colunas; sem isso
os cartões ficavam encostados na esquerda.
```

<a id="mais-vida-total"></a>
## MAIS VIDA TOTAL: trava no alvo (2026-09-18, quarta passada)

```
Pedido: "quero que ela fique com mais vida TOTAL... ela vai atacando e
conferindo se alguma tropa no range dela aparece com mais vida total do que a
que ela tá batendo, aí troca de alvo e trava nele até aparecer um maior. Essa
verificação pode ser beeem espaçosa pra não carregar o FPS."

O QUE MUDOU
- a medida deixou de ser a vida ATUAL e passou a ser a vida TOTAL (a barra
  cheia, troop_system._troop_max_hp). MENOS VIDA continua na vida atual, que é
  a que diz quem morre com o próximo tiro;
- a torre TRAVA no alvo: entre duas conferidas ela só empurra o travado pra
  frente da fila, não reordena ninguém;
- a conferida é de 0,6s em 0,6s — knob `aim_recheck_seconds` em
  TowerBaselineTuning (tuning/tower_baseline_tuning.tres), não const no código;
- troca só por alguém ESTRITAMENTE maior. Se o alvo morreu ou saiu do alcance,
  a próxima conferida pega o maior que sobrou.

IDENTIDADE DO ALVO
`is_same()` com a própria Dictionary da tropa. `net_id` só existe no online
(quem carimba é NetMatch.build_snapshot), então não serve de chave offline.

ONDE MORA
game.tower_aim_locks (célula -> {ref, total, at}). É estado de COMBATE do lado
que simula: não entra no snapshot. Some ao vender/capturar e ao TROCAR de
ordem — senão a torre seguia grudada no gordo depois de virar MENOS VIDA.

O rótulo da faixa virou "MAIS VIDA TOTAL", e por isso o menu de torre ficou um
pouco mais largo (TowerAimStrip.min_width mede o maior dos três textos).
```
