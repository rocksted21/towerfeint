# Notas de `scripts/ui/match_ui_dock.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
match_ui_dock.gd — o DOCK (quebra de MatchUI.gd, 2026-09-09). Os botões de
ação e de torre no rodapé: como cada um se veste (ícone do arquétipo, nome
que encolhe pra caber, chip de preço), o pisca do clique, o preço de cada
ação, o botão do ultimate, a fileira de buffs do herói e o botão de
INTERROMPER.

Os consts de tamanho de chip/preço continuam na fachada — código de fora lê
`MatchUI.PRICE_CHIP_W` direto (ver tower_upgrade_icon_row.gd).
```

<a id="style-dock-button"></a>
## `_style_dock_button`

```
`show_name`: escreve o nome na tarja embaixo do ícone. LIGADO de novo em
2026-09-08 (2ª passada, pedido do usuário: "eu sei q por causa do texto vc
diminui o icone de fundo do botao... nao quero isso, ficou mto pequeno. já
temos a faixa escura ao fundo do texto, com alpha 50%, uma linha — volte o
tamanho desses ícones, igual à fase de preparação"). O meio-termo: a tarja
NÃO reserva mais espaço — ela é um OVERLAY translúcido (ver `band.color`) por
cima do ícone INTEIRO, que agora vai sempre até o rodapé do botão. Antes o
`whole_icon` parava o ícone acima da tarja e o retrato de tropa (32×32)
ficava minúsculo no turno 1 enquanto na preparação (sem nome) aparecia
grande.
```

<a id="bloco-3"></a>
## `bloco-3`

```
O ícone vai SEMPRE até o rodapé do botão — a tarja do nome corre POR CIMA
dele (translúcida, ver `band.color`), não reserva mais faixa própria. É o
que iguala o tamanho do desenho na preparação (sem nome) e no turno 1
(com nome). Ver o cabeçalho de _style_dock_button (2026-09-08, 2ª passada).
```

<a id="chip"></a>
## `chip`

```
Chip de custo CENTRALIZADO, uma linha acima do título (pedido do
usuário 2026-08-31: no canto superior direito ele caía em cima do
ícone e ficava difícil de ler) — moeda + número com contorno, sobre
uma tarja escura curta, ancorada ao centro horizontal do botão e
grudada logo acima do NameBand (que começa em offset_top -25).
```

<a id="bloco-5"></a>
## `bloco-5`

```
2026-09-05: o preço saiu do MEIO do botão pro CANTO SUPERIOR DIREITO,
e a moedinha saiu junto. Pedido do usuário ("muita informação em cada
botão... até podemos remover o ícone de GOLD caso ele atrapalhe"), e
a conta fecha: o botão tem 70px de altura, 25 vão pra tarja do nome, e
desde que o ícone passou a aparecer INTEIRO (ver `whole_icon`) ele
ocupa os ~42 que sobram. Um chip centralizado no meio disso cai
necessariamente EM CIMA do desenho.

O ícone inteiro é quadrado e o botão é deitado, então sobram ~26px de
vão de cada lado — é ali que o preço cabe sem tapar nada. Só o NÚMERO,
em dourado: com a moeda o chip precisaria de ~40px e voltaria a
invadir o ícone. O número dourado num canto se aprende na primeira
partida, e o contador de ouro do dock esquerdo usa a mesma cor.
```

<a id="flash-button-click"></a>
## `_flash_button_click`

```
Piscada rápida de confirmação de clique (pedido do usuário 2026-08-31: sem
nenhum feedback visual no PRÓPRIO botão, um clique que não abriu nada
(ex.: ação sem alvo válido nenhum) parecia não ter registrado). Um clareado
e volta ao normal — não usa o "pressed" nativo do Button porque o tema
atual não desenha estado de "pressionado" visível o bastante nesse fundo
escuro. Mata o tween anterior antes de criar outro: cliques rápidos em
sequência (dedo batendo no celular) senão empilhavam tweens brigando pelo
mesmo modulate e o botão ficava piscando fora de ritmo.
```

<a id="apply-archetype-icon"></a>
## `_apply_archetype_icon`

```
Ícone do arquétipo (herói escolhido, ver game._hero_button_icon) no botão do
dock esquerdo. COM chip de custo desde 2026-09-04 — ver _style_dock_button.
2026-09-05, pedido do usuário ("precisamos manter o mesmo layout na dock dos
botões da esquerda também"): os 4 arquétipos passaram a mostrar o ícone
INTEIRO, igual às ações. Ganharam mais com isso do que o dock direito — os
ícones de arquétipo são retratos de tropa em 32×32, e cobrindo um botão de
94×64 o corte comia justo a cabeça e os pés: ELITE e ESPECIAL viravam uma
mancha verde sem assunto nenhum.

O ULTIMATE (Slot_HeroSkill) continua de FORA do ícone INTEIRO, mas por outro
motivo desde 2026-09-06 (a tarja dele já é 25px como a dos outros): o
ultimate.png de cada herói foi desenhado pra ser o FUNDO do botão, não um
símbolo no meio dele ("esse ultimate.png deve ser o fundo de cada botão de
ultimate, cada um tem o seu") — ele preenche, os outros posam.
```

<a id="path"></a>
## `path`

```
PADRONIZADO ENTRE OS HERÓIS (2026-09-05, pedido do usuário: "deixar todos
os botões de torres iguais para todos os heróis, exatamente como na dock
direita"). Era game._hero_button_icon(...), que trocava o símbolo do
MESMO arquétipo conforme o herói escolhido — e desde que a torre
construída passou a carregar esse ícone no tabuleiro (ver
TowerBaseBadges._identity_icon) isso viraria quatro alfabetos diferentes
pro jogador aprender, um por herói. O caminho por herói continua no
código (TowerStats.hero_button_icon) pro dia em que a arte dos quatro
estiver completa e revisada.
```

<a id="action-cost-text"></a>
## `_action_cost_text`

```
Preço atual de cada ação do dock direito. Lê os campos da partida (que a
EconomySystem reescreve a cada virada) em vez de uma tabela própria — uma
tabela aqui seria uma segunda fonte da verdade pra divergir da primeira.
O que o CHIP do botão escreve. Quase sempre o número de _action_cost — a
exceção é o MENTIR (2026-09-07).

Desde a aposta espelhada (scripts/match/feint_stake.gd) o blefe não tem UM
preço: ele custa o da ação que vai fingir, e isso só se sabe quando o
jogador escolher o alvo. Escrever os 10 da taxa ali seria mentir com o
JOGADOR — ele armaria o blefe esperando pagar 10 e veria 50 saírem. Então o
chip mostra um traço, e o número real aparece no menu do alvo, que é onde a
escolha acontece e onde ele já está escrito (ver TowerContextMenu).
```

<a id="action-cost"></a>
## `_action_cost`

```
Preço em OURO usado pelas contas (afford, IA, auto-avanço). Pro MENTIR isto
é o PISO — a taxa — e não o preço final: dá pra armar o blefe com a taxa na
mão e só descobrir no alvo que a aposta não cabe, igual a uma torre que vira
ORDEM PRÉ-MARCADA esperando ouro.
```

<a id="bloco-11"></a>
## `bloco-11`

```
Desde 2026-09-06 quase sempre ZERO: interromper custa CARGA, não
ouro (ver scripts/match/interrupt_charges.gd). O chip de moeda do
botão é escondido nesse caso — ver o laço em _update_ui — mas a
função continua respondendo em ouro, que é o que ela promete.
`_local_build_team()` e não "blue" fixo: no cliente online o
jogador local é o VERMELHO, e mostrar o preço do adversário no
próprio dock seria entregar a mão dele.
```

<a id="name-font-size-max"></a>
## `NAME_FONT_SIZE_MAX`

```
Maior corpo de fonte em que o nome ainda CABE na largura do botão, de 15 pra
baixo (2026-09-05). Antes era 15 fixo, e "INTERROMPER" — a palavra mais longa
do dock — estourava os 100px e o clip_contents comia a última letra: no jogo
lia-se "INTERROMPEI". Ninguém tinha reparado porque o rótulo é o mesmo desde
sempre e o olho completa a palavra; com o ícone novo, que depende do rótulo
pra fechar o sentido, um rótulo cortado passa a custar caro.

Mede pela largura de OFFSET do botão, não por `size`: isto roda dentro do
_make_ui, antes do primeiro layout, e `size` ainda é zero ali.

`wrap_name` (rótulo em duas linhas, fonte fixa em 12) ficou sem nenhum dono
em 2026-09-06: o ultimate era o único, e o rótulo dele virou uma palavra só.
O parâmetro fica de pé pro dia em que algum botão precisar de duas linhas de
novo — encolher fonte E quebrar linha ao mesmo tempo dá um rótulo minúsculo,
que é por isso que os dois caminhos nunca se misturam.
```

<a id="bloco-13"></a>
## `bloco-13`

```
Anel de cor + selo de forma por CIMA de tudo (2026-09-05) — o que faz os
quatro botões pararem de empatar de relance. Tem que vir DEPOIS do
_style_dock_button: ele reordena os filhos (ícone em 0, tarja em 1, nome
por último) e o acento precisa ser o último de todos. Ver
scripts/ui/action_button_accent.gd.
```

<a id="on-tower-slot-pressed"></a>
## `_on_tower_slot_pressed`

```
Dispatcher dos 4 botões de arquétipo (ver _make_ui) — constrói de verdade
por padrão; se FEINT já estava armado (Action_Feint, ver
arcane_feint_match._select_action), blefa aquele arquétipo em vez de
construir. Pedido do usuário 2026-08-28.
```

<a id="bloco-15"></a>
## `bloco-15`

```
FASE DE COMBATE: guarda em vez de recusar (ver TurnPhase.buffer). Fica
ANTES do desvio do feint de propósito — durante o combate selected_action
é sempre "" (a mira pendurada é cancelada quando a janela fecha), então
não há blefe em curso pra respeitar aqui.
```

<a id="bloco-16"></a>
## `bloco-16`

```
Clique no arquétipo entra DIRETO na mira, com a variante que o jogador
equipou na janela de loadout (ver MatchConfig.player_tower_variants).

2026-09-04 — antes daqui existia um flyout: o clique abria uma coluna de
botões ao lado do dock (MURALHA / PÓLVORA / ENTULHO / SEMENTE) com um
cartão de descrição em cada, e a mira só começava depois de escolher ali.
Era leitura em tempo real, a cada torre, pra uma decisão que o jogador
quase sempre já tinha tomado. A escolha virou PRÉ-PARTIDA (decisão do
usuário: comprometer a build antes é o que faz "glass cannon" e "tank"
serem identidades de verdade, e o que deixa o oponente ler você pelo que
você constrói). O upgrade também parou de perguntar — ver
tower_context_menu._open_tower_menu.

Nada de casos especiais aqui: o TUTORIAL e a PARTIDA SIMPLIFICADA já
pulavam o flyout por caminhos próprios, e agora não há o que pular — os
dois caem neste mesmo clique. O novato entra com a primeira da fila (a
defensiva), que é o padrão de Progression.selected_variant.
```

<a id="dress-interrupt-button"></a>
## `_dress_interrupt_button`

```
O CHIP DO BOTÃO INTERROMPER (2026-09-06). Ele nasceu como chip de OURO —
moedinha + número, igual aos outros três do dock — e o INTERROMPER parou de
custar ouro (ver scripts/match/interrupt_charges.gd). Deixar a moeda ali
seria mentir com um ícone, que é a pior forma de mentir numa HUD.

Por algumas horas ele mostrou o NÚMERO de cargas, e o usuário achou o furo
jogando: "na dock marca 2 . . . e na barra de life é ícone". Número de um
lado e figura do outro são dois idiomas pro mesmo recurso, e o jogador novo
não liga um no outro. Agora o botão desenha os MESMOS selos que a placa do
herói desenha, com o mesmo medidor de recarga — ver
scripts/ui/interrupt_charge_dock_pips.gd, que é quem faz o trabalho.

Com o sistema desligado (InterruptChargeTuning.enabled = false) o chip de
ouro volta sozinho, sem nenhum outro ajuste.
```

<a id="update-hero-skill-button"></a>
## `_update_hero_skill_button`

```
Botão do ULTIMATE de herói (5º slot do dock esquerdo, ver MatchHUD.tscn
LeftDock/Slot_HeroSkill) — SEMPRE visível (pedido do usuário 2026-08-31: o
antigo "aparece/some sozinho" da skill RECUAR passava a impressão de estar
quebrado) e, desde 2026-09-06, sempre ACESO: o golpe virou UM uso por
partida disponível o jogo inteiro, sem carga e sem trava de fase (ver
HeroUltimateSystem.BUTTON_TITLE pro pedido inteiro).

O que o botão comunica agora é só ESTOQUE, e em dois pedaços:
  • HeroUltimateButtonFx — brilho, pulso e partículas vazando da dock,
    ligados enquanto sobrar o uso;
  • HeroUltimateSeal — a moldura dourada que racha no uso e o contador
    1/1 → 0/1 no canto superior direito.
```

<a id="team"></a>
## `team`

```
Desde 2026-09-03 o ultimate funciona pros dois times — este botão
sempre lê o time LOCAL (`_local_build_team()`, "blue" fora de online,
"red" só no cliente de verdade), nunca "blue" fixo. Antes disso o
cliente via a carga/o "usado" do HOST como se fossem dele (relatado
pelo usuário: "o botão do P1 está aparecendo no P2... quando P1 recebe
dano, P2 também carrega") — a causa era exatamente isto não existir.
```

<a id="bloco-20"></a>
## `bloco-20`

```
TELA DE PREPARAÇÃO (Turno Zero): o botão SOME, dos dois lados (ver
HeroUltimateSystem.in_preparation pro porquê). O LeftDock é um Control com
os slots ancorados um a um, não um container — esconder um não reposiciona
nenhum outro. Sai daqui antes do FX pra não deixar as partículas do
"pronto" vazando na dock com o botão invisível: elas moram no LeftDock, e
não no botão (ver HeroUltimateButtonFx._leak_emitter).
```

<a id="stale-dim"></a>
## `stale_dim`

```
O véu "ChargeDim" (a barra de carga que enchia da esquerda pra direita
conforme o núcleo apanhava) MORREU em 2026-09-06 junto com a própria
carga — ver HeroUltimateSystem.BUTTON_TITLE. O botão agora nasce aceso e
fica aceso; o que ele conta é ESTOQUE, não progresso, e isso é trabalho
do selo (moldura + 1/1, ver hero_ultimate_seal.gd). Este bloco só
remove o nó se ele ainda existir de uma cena/save antigo.
```

<a id="update-hero-buff-row"></a>
## `_update_hero_buff_row`

```
Ícones de CÉLULA DE ATRIBUTO carregada (game.hero_buff[team],
forca/defesa/velocidade — GAME_DESIGN.md §9.2.1) dentro do dock de cada
time (ver HeroBuffRow em LeftDock/RightDock, MatchHUD.tscn). Saiu de cima
da cabeça do herói pro dock (2026-08-31, pedido do usuário: "os buffs que
estão no herói, acima da cabeça dele" empilhavam com CastRing/selo de
torre sempre que ele parava pra ritual — os buffs de TORRE/TROPA
continuam no tabuleiro, só este saiu). O RightDock (P2/IA) ganhou o
mesmo tratamento no espaço que a SpeedToggle deixou livre ao virar nó
solto (mesmo pedido: "ajeitar o buff ali do lado do P2"). Sem
stack/número, igual sempre foi: cada ícone só liga/desliga conforme a
chave existe ou não em hero_buff[team].
```

<a id="limpeza-2026-09-20"></a>
## Limpeza da dock (2026-09-20)

```
Pedido dele, olhando a dock no celular: "quero melhorar sutilmente essa dock,
tirar essas moedinhas do meio dos botões, tá poluindo" + "DISTÂNCIA, ULTIMATE,
CAPTURAR e ESPECIAL estão passando da caixa do botão ou encostando, quero pelo
menos 1 pixel de respiro da borda".

1. A MOEDINHA SAIU. Ela morava à esquerda do chip de preço nos botões de torre
   desde 2026-09-09, pra amarrar custo <-> ouro. Hoje o número dourado no canto
   já lê como preço e a moeda só sujava a arte. O nó (TowerCostCoin) não é mais
   criado; se uma cena antiga tiver um, ele é escondido.

2. O RÓTULO GANHOU MARGEM. `name_label` ia de borda a borda (offset 0/0) e
   `_fitted_name_font_size` media com uma folga DIFERENTE (10px) da real — daí
   palavra de 8 letras encostando na moldura. Agora os dois usam o mesmo
   NAME_SIDE_PAD (2px de cada lado).

3. "DISTÂNCIA" VIROU "ALCANCE" no MatchHUD.tscn. Com 9 letras em corpo 12 (o
   mínimo) ela media 108px num botão de 100 e saía cortada ("DISTANCI") — não
   era margem, era texto grande demais. ALCANCE tem 7 letras, cabe inteira e é
   o nome do ARQUÉTIPO ([[feedback_fala_o_tipo_da_torre]]).

4. O CHIP DE PREÇO passou de 36 pra 46px de largura: "30" em corpo 20 mede
   40px e vinha cortado ("3C"). O espaço apareceu quando a moeda saiu.

AINDA CORTADO, de propósito: "INTERROMPER" (11 letras) continua saindo como
"INTERROM". Só cabe se o verbo encurtar, e o verbo é vocabulário do jogo —
decisão dele, não minha.
```
