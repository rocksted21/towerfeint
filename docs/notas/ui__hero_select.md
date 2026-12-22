# Notas de `scripts/ui/hero_select.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_select.gd — a tela de escolha de herói. Monta tudo em runtime a partir
de MatchConfig.HERO_IDS; trocar o elenco em MatchConfig.HERO_ROSTERS não
exige tocar na cena (HeroSelect.tscn, que é do usuário e continua sendo só
a casca: fundo, título, grade vazia e os toggles).

─── REDESENHO 2026-09-02 ───
Pedido do usuário: "está feia e o boneco do herói dentro do card está
pequeno demais". O que mudou:
  - o desenho de um card saiu daqui e virou scripts/ui/hero_select/
    hero_card.gd, com retrato 132px na moldura do pack em vez do sprite de
    80px solto num botão cinza do Godot;
  - as peças visuais (moldura, aro de seleção, chip, barra) vêm de
    scripts/ui/kit/ui_kit.gd, compartilhadas com o codex;
  - todo texto subiu de tamanho — a tela é jogada no celular.

─── O TOQUE NO CARD NÃO ENTRA MAIS NA PARTIDA ───
Ele SELECIONA. Quem entra é o botão JOGAR no fim da tela. Foi o preço do
loadout de ultimate (ver ultimate_loadout_row.gd): sem um estado de "herói
escolhido" não existe onde mostrar os golpes dele. De quebra, some o
engano de encostar num card e cair direto na partida — que no celular
acontecia.
```

<a id="difficulty-label"></a>
## `difficulty_label`

```
Seletor de dificuldade: ficou escondido entre 2026-08-28 e 2026-08-30
(período em que existia uma IA só). Voltou com DUAS opções — ver
MatchConfig.Difficulty. A cena HeroSelect.tscn é do usuário e continua com
os TRÊS botões antigos ("Normal"/"Difícil"/"Muito Difícil"): aqui os dois
primeiros são reaproveitados e renomeados por código pra FÁCIL/DIFÍCIL, e o
terceiro fica escondido. Assim ninguém precisa mexer na cena no editor.
```

<a id="loadout-modal"></a>
## `_loadout_modal`

```
Janela de LOADOUT (ver loadout_modal.gd, 2026-09-02) — ULTIMATE + HINO
viviam inline nesta tela (linhas cheias abaixo da grade) e o usuário achou
"papagaiada": com slots suficientes desbloqueados, a linha (HBoxContainer)
esticava mais larga que a tela e o ScrollContainer raiz (`Center` em
HeroSelect.tscn) passava a rolar de lado — os cards saíam da tela.
Agora cada card tem um botão LOADOUT (ver hero_card.gd) que abre esta
janela por cima, mostrando só o herói tocado; a tela de escolha volta a
ser só "escolher um herói".
```

<a id="bloco-4"></a>
## `bloco-4`

```
_add_debug_start_beat_toggle() — desligado em 2026-09-02 (limpeza da
tela pedida pelo usuário, junto com a torre extra e a dificuldade acima).
A função continua abaixo, intacta; é só religar esta chamada. A linha
seguinte fica pra garantir que a flag global não sobreviva desligada
mesmo sem o toggle rodando (ela já nasce em 0, mas sem custo repetir).
```

<a id="style-title"></a>
## `_style_title`

```
Título maior e com respiro: no celular ele é a primeira coisa que se lê.

Fonte pixel (GameLogo.pixel_font, 2026-09-02) só AQUI, no título grande —
não em botão/chip/corpo, que são pequenos e apertados demais pro traço
largo do Press Start 2P (medido: "PROVOCAÇÕES" sozinho já passa de 150px
a 14pt; um título de tela tem a largura toda pra respirar).
```

<a id="bloco-6"></a>
## `bloco-6`

```
Ultimate/hino escolhidos deste herói (antes lido dentro de
UltimateLoadoutRow/AnthemLoadoutRow.show_hero — as duas linhas viraram
LoadoutModal, ver comentário em _loadout_modal acima, mas o SYNC pra
MatchConfig continua precisando acontecer aqui, pra toda troca de card
levar o índice certo pra partida mesmo sem o jogador abrir o loadout).
```

<a id="bloco-7"></a>
## `bloco-7`

```
A BUILD DE TROPAS do herói entra aqui pelo mesmo motivo (2026-09-04, desde
que a variante passou a ser por herói): trocar de card tem que trocar a
build que vai pra partida, mesmo que o jogador nunca abra o loadout. Sem
isto, escolher o Orc depois de ter mexido no loadout do Vampiro levaria a
build do Vampiro pro campo.
```

<a id="bloco-8"></a>
## `bloco-8`

```
Escondida em 2026-09-02 (mesmo pedido de limpeza da torre extra acima):
o padrão agora é DIFÍCIL fixo (ver MatchConfig.ai_difficulty) e o botão
de trocar não aparece mais — a lógica abaixo (que ainda liga os
botões, caso um dia isto volte) segue rodando escondida.
```

<a id="make-play-button"></a>
## `_make_play_button`

```
O botão que ENTRA na partida. Dourado e grande, no fim da coluna: é a única
ação irreversível da tela, e no celular ela precisa ser óbvia e difícil de
errar.

Pílula (UIKit.pill_button), não card()+wire_interaction (2026-09-02,
padronização pedida pelo usuário junto com os botões do título): a moldura
de card() é feita pra formato quase quadrado, e esticada nesta faixa
comprida distorcia o enfeite decorado do canto — ver pill_button em
ui_kit.gd.
```

<a id="setup-online-sync"></a>
## `_setup_online_sync`

```
Só existe alguma coisa pra fazer aqui quando `NetManager.has_remote_peer()`
já é true ao entrar na tela — ou seja, a sessão da Fusion sobreviveu a um
fim de partida (ver net_endgame.gd) e os dois jogadores caíram aqui
sozinhos pra escolher de novo sem passar pelo lobby. Fora desse caso (Title
-> aqui -> Lobby, primeira vez) isto só existe pra o VOLTAR saber que é
seguro chamar leave_session() sem quebrar nada.
```

<a id="on-online-both-ready"></a>
## `_on_online_both_ready`

```
Os dois escolheram. NÃO troca de cena aqui: quem troca é `match_starting`,
que só chega depois de o HOST montar o payload da partida (ver
hero_select_online_sync.gd — cada lado montando a própria partida era
exatamente o bug de "duas partidas diferentes").
```

<a id="add-back-button"></a>
## `_add_back_button`

```
Botão VOLTAR pra tela inicial (Title), canto superior esquerdo — espelha o
SettingsButton do canto direito. Feito em código porque a cena é do usuário
e todo o resto desta tela também nasce aqui no _ready().

Pílula (2026-09-02, mesma padronização do resto — usuário: "ele tá bem
diferente"): antes era Button de tema puro, destoando de todos os outros
botões da tela que já viraram UIKit.pill_button.
```

<a id="on-back-pressed"></a>
## `_on_back_pressed`

```
CORREÇÃO 2026-09-04: este botão saía direto pro Title sem nunca chamar
NetManager.stop() — se o jogador chegasse aqui vindo do fim de uma partida
online (sessão da Fusion ainda viva, ver hero_select_online_sync.gd) e
apertasse VOLTAR, a sala ficava abandonada em código (nunca "leave()"ada)
com NetManager.is_host/remote_peer_id travados. Na próxima vez que a tela
do Lobby abrisse ela achava esse estado velho e prendia HOSPEDAR/ENTRAR
cinza pra sempre, sem sinal de desconexão nenhum pra desempacar. VOLTAR
agora é a saída que derruba a sala de verdade — ver cabeçalho de
net_endgame.gd.
```

<a id="add-debug-start-beat-toggle"></a>
## `_add_debug_start_beat_toggle`

```
Atalho de TESTE: começar a partida já na virada MatchConfig.DEBUG_START_BEAT
(ver MatchConfig.debug_start_beat / arcane_feint_match._apply_debug_start_beat).
Existe pela FAIXA DE VIRADA (scripts/match/comeback_lane_system.gd), que só
abre depois de 8 minutos de relógio de parede — sem isto, cada olhada nela
custa 8 minutos parado.

Nasce SEMPRE DESLIGADO: a flag é global (autoload MatchConfig) e sobrevive
à troca de cena, então deixá-la ligada por engano contaminaria as partidas
seguintes. Feito em código, no canto oposto ao VOLTAR, porque a cena
HeroSelect.tscn é do usuário — mesmo motivo do botão de voltar aqui em cima.
Só contra a IA, mesma regra da torre extra e da dificuldade.
```

<a id="bloco-15"></a>
## `bloco-15`

```
Cinto de segurança: a partida online não desliga mais a sessão ao
trocar de cena (a sala tem que sobreviver ao fim da partida — ver
arcane_feint_match._exit_tree), então uma sala esquecida aberta
entraria numa partida contra a IA com online_active ainda true e
o NetMatch tentando aplicar retrato num jogo local. Sem sessão
viva isto é no-op.
```

<a id="pixel-buttons"></a>
## `pixel-buttons`

```
FONTE DO JOGO (2026-09-11): pedido do usuário revendo o print desta tela ao
lado da janela de BUILDS — JOGAR e PRIMEIRA VEZ passam a usar
UIKit.pixel_button_font (a mesma PressStart2P do resto do kit) em vez da
fonte proporcional que pill_button usava; corpos recalibrados pro tamanho
aparente não mudar (28->22, 22->18).

O botão "← Voltar" (`_add_back_button`) FICA na fonte proporcional de
propósito: PressStart2P não tem o glifo "←" e ele vira tofu no celular (ver
[[feedback_no_unicode_symbols_in_pixel_font]] na memória do usuário) — mesma
exceção que codex_screen.gd já fazia.

No mesmo pedido, o interruptor de teste "TESTE: jogar como conta nova"
(scripts/ui/dev/new_player_switch.gd) SAIU da tela: "já temos o outro
abaixo que é melhor" — o botão PRIMEIRA VEZ. O script continua existindo
(não foi apagado), só a chamada `.install(column)` saiu do `_ready`.
```

<a id="palco-e-fileira"></a>
## `palco-e-fileira` (2026-09-22)

```
REDESENHO "PALCO + FILEIRA". O 5º herói (Vossan) quebrou a grade de 4 cards
de 214×312: a segunda linha empurrava JOGAR pra fora dos 960×540 e a tela
saía torta. Cada card carregava BUILDS + SKINS, então não havia como caber
mais herói. Escolhido pelo usuário entre 3 mockups (palco, carrossel, grade
compacta) — "gostei mto da A... de um jeito que seja definitivo".

  - PALCO (hero_stage.gd, 340×452, esquerda): o herói escolhido a 4× exatos
    (256px) com halo na cor dele, nome, tag e BUILDS/SKINS — uma vez só.
  - FILEIRA (hero_roster.gd, direita): grade 3×2 de retratos (hero_tile.gd,
    160×144) em páginas de 6; com 7+ heróis aparece o pager (roster_pager.gd)
    com setas < > desenhadas em _draw() e pontinhos. As setas dão a volta.
  - JOGAR/ONLINE viraram uma linha sob a fileira, dividindo a largura.
  - Trancado: o retrato continua tocável e sobe ao palco como silhueta + "???"
    + meta; JOGAR/ONLINE apagam até tocar num herói liberado. player_hero
    nunca aponta pra trancado.

A cena HeroSelect.tscn não mudou: HeroGrid fica escondida e a linha
palco|fileira nasce em código no lugar dela (_build_layout).
hero_card.gd ficou pelo build_preview/HERO_TAGS que outras telas usam.
```
