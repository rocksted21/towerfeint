# Notas de `scripts/towers/tower_build.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_build.gd — pedaço de tower_system.gd (quebra de 2026-09-09): TUDO que
acontece ANTES da torre existir no tabuleiro. Abrir o menu de contexto,
escolher o slot, ler a variante escolhida no loadout, montar a linha de
texto do menu, ligar/atualizar/confirmar o fantasma preso ao mouse, e
começar de verdade a ordem de construção (ou o BLEFE dela).

Só orquestra: o desenho do fantasma mora em tower_ghost.gd e o painel em
tower_context_menu.gd — aqui ficam os repasses que decidem QUANDO chamar
cada um. Chamadas a quem ficou na fachada levam `core.`; a outro módulo,
`core.<modulo>.`; à partida, `game.`.
```

<a id="start-tower-build"></a>
## `_start_tower_build`

```
Conectado aos 4 botões de arquétipo no dock direito. Cada botão já é o
próprio tipo de torre — um clique escolhe o arquétipo E entra no modo de
mirar célula ao mesmo tempo, sem popup no meio da tela.
`variant` = a variante que o jogador equipou naquele arquétipo, já resolvida
por quem chamou (MatchUI._on_tower_slot_pressed lê MatchConfig
.player_variant). "" = torre CRUA, sem variante: é o que a IA, o evento de
mapa e os testes constroem, e o que sobra se vier uma chave que não existe
naquele arquétipo.
```

<a id="tower-variant-key"></a>
## `_tower_variant_key`

```
Consulta da variante de torre mora em tower_variants.gd desde 2026-08-31.
Estes repasses mantêm o nome de sempre pra quem chama de fora (match,
match_renderer, MatchUI) e de dentro. Eram 6; em 2026-09-04 sobraram 4 —
`_open/_close_tower_variant_flyout` morreram com o flyout de construção e
`_other_variant_key` com o "virar variante" do upgrade.
```

<a id="tower-info-line"></a>
## `_tower_info_line`

```
Linha curta de status da torre — "Nv 2  ·  PORRADA  ·  MURALHA". Usada no
topo do menu de clique (TowerContextMenu), pra ler nível/tipo/variante de
qualquer torre, inclusive inimiga.

2026-09-05: o rótulo de HOVER que também usava esta linha foi deletado (ver
tower_badge_layer.gd) — no tabuleiro isso virou figura, não texto: o sprite
já diz o arquétipo, o ícone da variante e os pips de nível dizem o resto
(scripts/rendering/tower_base_badges.gd). Aqui a linha continua servindo o
MENU, que é onde o nome por extenso ainda vale. "" quando `cell` não é torre de dono
(célula vazia, torre neutra não capturada).
```

<a id="type-label"></a>
## `type_label`

```
A Forja central (torre neutra, cell = neutral_tower_cell) é ancorada
internamente como "melee_base" (ver game.tower_archetypes), mas ela NÃO é
uma torre de PORRADA — depois de capturada ela continua sendo a Forja.
Mostra "FORJA" no lugar do rótulo do arquétipo (2026-09-03, pedido do
usuário: "está atribuída como tipo PORRADA, coloca como Forja").
```

<a id="start-tower-feint"></a>
## `_start_tower_feint`

```
Mesmo dock de arquétipos, mas pro FEINT de construção — pedido do usuário
2026-08-28: escolher qual torre "fingir" que vai construir (mind game:
blefar a especial pra assustar, ou blefar a fraca escondendo a especial).
Reusa 100% do fantasma/validação de espaço da construção real (ver
_start_tower_build/_spawn_tower_ghost/_plan_at, caso "feint_tower") — o
fantasma fica idêntico ao de uma torre de verdade, então quem olha não
consegue diferenciar blefe de construção real só pelo visual. Chamada
pelos botões do dock esquerdo quando game.selected_action == "feint" (ver
MatchUI._on_tower_slot_pressed).
```

<a id="spawn-tower-ghost"></a>
## `_spawn_tower_ghost`

```
O fantasma de construção (prévia da torre presa ao mouse) mora em
tower_ghost.gd desde 2026-08-31. Estes 4 repasses mantêm o nome de sempre
pra quem chama de fora (match, net_match, troop_movement, map_event_system,
match_renderer) e de dentro.
```

<a id="open-tower-menu"></a>
## `_open_tower_menu`

```
O menu de contexto do tabuleiro (montar a lista de ações + desenhar o
painel game.tower_menu + posicionar sem invadir os docks) mora em
tower_context_menu.gd desde 2026-08-31. `_open_tower_menu` e
`_close_tower_menu` seguem aqui como repasse de 1 linha (chamador externo:
match, map_event_system, ritual_system; interno: _start_tower_build /
_start_tower_feint). `_render_context_menu` / `_add_tower_menu_badges` /
`_queue_tower_menu_action` eram uso interno só — foram junto, sem repasse.
```

<a id="pending-tower-aim"></a>
## `pending_tower_aim` em `_start_tower_build`

```
2026-09-18, no rabo da ORDEM DE MIRA (ver scripts/towers/tower_aim.gd).
Antes disto `game.pending_tower_aim` só saía de "" (= PERTO) quando o
jogador girava a faixa no menu de contexto da célula vazia — então TODA
torre nova nascia em PERTO até ele tocar. Agora ela nasce com o PADRÃO que
o jogador escolheu na aba TORRES do loadout pra aquele arquétipo
(Progression.tower_aim_default, ver TowerAimLoadoutRow), e a faixa do menu
de contexto continua livre pra trocar SÓ NAQUELA torre antes de selar —
uma coisa não amarra a outra.
```

<a id="apply-team-skin"></a>
## `_apply_team_skin`

```
Um lugar só decide a arte da torre por TIME (2026-09-23). Antes a skin só
entrava na torre PRONTA, e com o herói errado no cliente online
(MatchConfig.player_hero é o AZUL nos dois aparelhos). Três sintomas:

- Prévia presa ao dedo e obra crescendo nasciam da cena-base sem skin. No Orc
  a padrão do catálogo é o TOTEM (pasta orc/base/totem) e a cena-base é a
  PORRADA: a fantasma mostrava uma torre e nascia outra.
- Torre do rival nunca recebia skin nenhuma: o Orc do outro aparecia como
  PORRADA mesmo sem ele ter comprado.
- No cliente (vermelho) a skin das torres dele era procurada no herói do
  host e podia vestir a torre com a arte do herói do OUTRO.

Regra: time deste aparelho usa a equipada (Progression.selected_tower_skin);
rival usa a padrão do catálogo (cosmético local — ele não recebe a escolha do
outro pela rede). Chamado por tower_nodes (pronta), tower_ghost (prévia) e
ritual_visuals (obra crescendo).
```
