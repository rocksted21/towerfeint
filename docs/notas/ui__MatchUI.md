# Notas de `scripts/ui/MatchUI.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="bloco-1"></a>
## `bloco-1`

```
MatchUI.gd — bloco de UI tirado de arcane_feint_match.gd (2026-08-26,
mesmo padrão dos 4 blocos combinados de 2026-08-21, ver REFACTOR_NOTES.md):
construção/atualização da HUD (MatchHUD.tscn), painéis (leilão, tela de fim
de partida, intro de disputa), véu de dessaturação da RELÍQUIA, e os
textos de status derivados de estado da partida.

`game` é a referência de volta pro Node2D da partida (arcane_feint_
match.gd) — igual MatchRenderer/TroopSystem/TowerSystem/RitualSystem, todo
membro custom do match (var/const/func) precisa do prefixo `game.` porque
`game` só é `Node2D` pro compilador.

O que NÃO migrou (fica em arcane_feint_match.gd, mesmo sendo "UI" no nome):
_select_action, _cancel_targeting, _plan_at, _unhandled_input,
_is_valid_target_for_selected_action, _wave_lane_options_text — todas
MUTAM estado de verdade da partida (selected_action, queued_order,
pending_tower_slot, status), não só constroem/atualizam tela.
```

<a id="bloco-2"></a>
## `bloco-2`

```
FAIXA DE VIRADA (ver scripts/match/comeback_lane_system.gd): terceiro
aviso de evento, mesmo mecanismo dos dois acima. Este nasce em CÓDIGO
(ver ComebackLaneModal) porque MatchHUD.tscn é cena do usuário — ele
copia a aparência do ContestIntroModal pra não inventar estilo novo.
```

<a id="bloco-3"></a>
## `bloco-3`

```
CHEGADA DE EVENTO (2026-09-07, ver scripts/events/event_stage.gd): a
janela ÚNICA dos três eventos de mapa. Nasce em código pelo mesmo motivo
do aviso acima, e copia a aparência do ContestIntroModal pelo mesmo
motivo. Os três painéis antigos (AttributeCellIntroModal,
BlackoutIntroModal) continuam na cena mas não são mais mostrados — ver
_show_attribute_cell_intro/_show_blackout_intro.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Contra IA o 1x/3x só acelera o time_scale local, sem ninguém pra
desincronizar. Contra jogador real (ONLINE) os dois lados compartilham
a mesma partida em tempo real — acelerar só o seu client bagunçaria o
jogo do outro, então o botão nem aparece (pedido do usuário 2026-08-26).
```

<a id="action-nodes"></a>
## `action_nodes`

```
Ações básicas (sem torre) moram no dock direito. Pedido do usuário
2026-08-24: construção sempre pareceu mais natural do lado esquerdo (é
onde fica o próprio lado do jogador no tabuleiro, ver blue_cell/núcleo
azul em x=-24) — então o dock esquerdo virou construção e as ações de
ritual passaram pro direito.
```

<a id="slot-nodes"></a>
## `slot_nodes`

```
Os 4 arquétipos de torre moram no dock esquerdo — clicar já escolhe o
tipo e entra direto no modo de mirar célula (sem popup no meio da tela).
Mesmo dock também serve pro FEINT de construção (ver
_on_tower_slot_pressed/tower_system._start_tower_feint, pedido do
usuário 2026-08-28): se o jogador já tinha armado FEINT (Action_Feint),
clicar num arquétipo aqui blefa aquele tipo em vez de construir de
verdade — mesmo fantasma, mesma validação de espaço, só não vira torre.
```

<a id="local-ult-team"></a>
## `local_ult_team`

```
ULTIMATE de herói: 5º slot do dock esquerdo (ver MatchHUD.tscn LeftDock/
Slot_HeroSkill, 2026-08-31 — antes era o botão RECUAR, flutuando solto
em cima do tabuleiro). Mesmo visual dos 4 arquétipos (_style_dock_button),
sem chip de custo (não gasta ouro). Nome do
golpe vem da tabela por herói (ver HeroUltimates/hero_ultimate_system.gd)
— fixo a partida inteira, só precisa escrever 1x aqui.
LeftDock = dock do JOGADOR LOCAL sempre (ver _local_build_team()) — desde
2026-09-03 o ultimate funciona pros dois times, então ícone/nome usam o
herói de QUEM ESTÁ OLHANDO ESTA TELA, não mais "blue" fixo (era assim que
o botão do HOST "vazava" pro cliente, ver hero_ultimate_system.gd pro
resto da história).
```

<a id="bloco-8"></a>
## `bloco-8`

```
wrap_name FALSE desde 2026-09-06 (pedido do usuário: "arruma o tamanho da
fonte, está diferente do resto dos botões da dock"). Ele era o único do
dock com tarja de 40px e fonte fixa de 12 — herança de quando o rótulo era
o NOME DO GOLPE do herói, que precisava de duas linhas. Agora o rótulo é
uma palavra só ("ULTIMATE"), então ele entra na mesma régua de todo mundo:
tarja de 25px e fonte medida por _fitted_name_font_size.
```

<a id="bloco-9"></a>
## `bloco-9`

```
Rótulo fixo "ULTIMATE" (pedido do usuário 2026-09-06), não mais o nome do
golpe do herói: o nome bonito continua existindo e aparece na FAIXA quando
o golpe dispara (ver HeroUltimateSystem.button_label / ritual_system), mas
no dock ele só fazia o jogador não reconhecer o que aquele botão é.
```

<a id="bloco-10"></a>
## `bloco-10`

```
CRONÔMETRO + VIRADA no topo do dock direito (2026-09-05, pedido do
usuário: "essa caixa de contador de tempo e turno dá pra gente pôr em
alguma das docks né, tirando poluição visual do jogo"). Antes flutuava
no rodapé do TABULEIRO, em espaço de mundo. Vem DEPOIS do DockTeamTint
porque a moldura do dock é o fundo dela. Ver match_clock_dock.gd.
```

<a id="bloco-11"></a>
## `bloco-11`

```
FASE DO TURNO NA MOLDURA DOS DOCKS (2026-09-06, 2ª passada, ver
scripts/ui/turn_phase_dock.gd). Até algumas horas atrás isto era uma placa
escrita no meio do topo do tabuleiro (turn_phase_banner.gd, removida): ela
caía EM CIMA das placas de revelação, que moram na mesma faixa. Agora a
fase é estado do próprio dock — botão apagado no combate diz "não é aqui"
(phase_dim em _update_ui) e a moldura esvaziando diz quanto tempo resta.
Vem por último de propósito: desenha por cima de todo o resto da HUD.
Se redesenha sozinha (_process próprio) — nada a chamar por quadro daqui.
RELIGAMENTO EM CASCATA dos botões (2026-09-06, ver
scripts/ui/dock_relight_layer.gd). ANTES da TurnPhaseDock de propósito: a
moldura de fase é a camada mais alta da HUD e continua sendo.
```

<a id="name-band-h"></a>
## `NAME_BAND_H`

```
Estilo COMUM dos botões dos dois docks: ícone pixel-art preenchendo o botão
(3px de recuo pra moldura do tema aparecer) + faixa escura no rodapé com o
nome, contorno preto pra ler sobre a arte. `name_node`/`cost_node` = nomes
dos filhos Label/HBox (diferentes entre LeftDock "NameLabel"/"CostLabel" e
RightDock "ActionName"/"ActionCost"). `show_cost`: liga o chip de custo.
Ações SEMPRE tiveram; os ARQUÉTIPOS não tinham porque o custo deles morava
no cabeçalho do flyout de variante — com o flyout fora da partida
(2026-09-04) o preço não tinha mais onde aparecer, então o chip ligou pros
quatro. O número já era escrito todo quadro em _update_ui (CostLabel/
CostNumber, ver o laço de tower_slot_buttons); só estava invisível.
Fora do chip fica só o ULTIMATE, que não gasta ouro. Roda 1x no _make_ui.
`wrap_name`: deixa o nome quebrar em DUAS linhas, com tarja mais alta e fonte
menor. So o botao de ultimato usa — os nomes dos 4 herois ("CHUVA DE FOGO" e
companhia) nao cabem numa linha e o clip_contents cortava a palavra no meio.
`whole_icon`: mostra o ícone INTEIRO, encaixado no espaço ACIMA da tarja do
nome, em vez de preenchê-lo cortando o que sobra (2026-09-05). Os quatro
botões de AÇÃO usam; os arquétipos e o ultimate continuam preenchendo.

Por quê: o preenchimento é STRETCH_KEEP_ASPECT_COVERED, e os ícones das ações
são quadrados de 32×32 num botão de 94×64 — a arte era ampliada até cobrir a
LARGURA e perdia ~35% em cima e embaixo. Nos ícones antigos (pinturas com o
assunto no meio) não fazia diferença; nos novos faz toda, porque eles foram
escolhidos justamente pela SILHUETA: as espadas cruzadas do INTERROMPER
viravam duas listras diagonais sem cruzamento nenhum, e a máscara do FEINT
perdia o queixo. Cortar a silhueta é cortar a única coisa que esses ícones
tinham a mais que os antigos.
```

<a id="price-font-size"></a>
## `PRICE_FONT_SIZE`

```
─── O PREÇO (2026-09-07) ───
15 -> 20, e o chip cresceu junto pra caber o número (30×22 -> 36×28). Pedido
do usuário: "aumente o tamanho do número do gold necessário pra construir as
torres lá no dock, dock direito e dock esquerdo, estão muito pequenos" — o
jogo é pra celular ([[project_padrao_layout_telas]]).

Cabe sem tapar a arte porque o ícone é QUADRADO num botão DEITADO: com 100×62
e a tarja de 25, o desenho ocupa ~33×33 centrados nos 94 de largura útil,
sobrando ~30px de vão de cada lado. O chip de 36 entra nesse vão e só encosta
uns 4px na borda do ícone.

Estas três constantes são a fonte única do chip: o menu de contexto da torre
copia daqui (ver TowerUpgradeIconRow), então mexer aqui move os dois.
```

<a id="hovered"></a>
## `hovered`

```
Qualquer painel que o mouse esteja em cima AGORA conta — nao so as duas
barras laterais. O bug que gerou isto foi o flyout de variante, que abria
A DIREITA do dock esquerdo, ou seja dentro da faixa que a checagem por
coordenada considerava "tabuleiro": o quadradinho do grid continuava
acendendo debaixo do painel. O flyout saiu em 2026-09-04, mas a checagem
fica — vale pro menu de torre, pro leque de emote e pra qualquer painel
futuro, sem ninguem precisar lembrar de somar coordenada aqui.
```

<a id="bloco-15"></a>
## `bloco-15`

```
Rede de seguranca pros vaos ENTRE os botoes, onde as vezes nao ha Control
nenhum sob o mouse. Era "x < 130 ou x >= 830" — uma coluna inteira de
tela chutada como HUD. Desde 2026-09-06 a dock e' quebrada em dois
blocos e o meio dela e' TABULEIRO DE VERDADE (da' pra ver o nucleo por
ali), entao chutar pela coluna passou a mentir: o realce do grid morria
num pedaco jogavel. Agora a pergunta e' feita as molduras reais.
```
