# Notas de `scripts/ui/emote_system.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
emote_system.gd — 5º botão do dock DIREITO (RightDock/Slot_Emote em
MatchHUD.tscn), simétrico ao ultimate de herói do dock esquerdo (ver
HeroUltimateSystem). Pedido do usuário 2026-08-31: "um botão de emote,
pra zoar o oponente ou até comunicação, cumprimento".

Puramente cosmético — NENHUM efeito na partida.

Conteúdo (2026-08-31, correção de rumo): a primeira versão usava os PNGs
PRONTOS da pasta "2 Examples" de um pack de efeito de texto (palavras em
INGLÊS: GOOD/AMAZING!/WASTED/FINISH HIM!) — errado, aquilo era só
referência de estilo do pack, e além disso quebra a identidade do jogo
(100% português). O certo, como o usuário pediu, é pegar só os GLIFOS
soltos da fonte (pasta "1 Font" do mesmo pack) e montar frases PRÓPRIAS —
ver scripts/ui/pixel_word_font.gd, que faz a composição letra-a-letra e o
recolorimento (os glifos são silhueta preta, ganham a cor pedida via
shader). Cada reação ainda estoura grande no centro da tela quando
escolhida, estilo "WASTED" do GTA — só que agora com texto e cor do
PRÓPRIO jogo em vez do pack.

Conteúdo (2026-09-02, metaprogressão): de 4 reações fixas o jogo passou a
13, das quais só as 4 primeiras nascem liberadas — o resto sai por NÍVEL
DE CONTA (ver ProgressionTuning.emote_unlock_levels). Como o leque não
cabe 13 botões na altura da tela, o jogador escolhe no codex quais leva
pra partida e este leque mostra só esses (ver Progression.equipped_emotes).

`game` é a referência de volta pro Node2D da partida — mesmo padrão de
RitualSystem/TowerSystem/MatchUI (ver seus cabeçalhos).
```

<a id="equipped"></a>
## `_equipped`

```
A LISTA de reações saiu daqui em 2026-09-02 e mora em
scripts/ui/emote_catalog.gd — três lugares precisam dela agora (este
leque, o codex e o autoload Progression) e nenhum dos outros dois tem
motivo pra carregar o motor de leque/popup junto.

O que vem pro leque não é o catálogo inteiro: são os `emote_slots` que o
jogador EQUIPOU no codex (ver Progression.equipped_emotes). Com a lista
toda o leque passaria da altura da tela — ele é uma coluna colada no dock.
```

<a id="flyout"></a>
## `_flyout`

```
─── COOLDOWN COMPARTILHADO ENTRE OS EMOTES (2026-09-03, quarta tentativa) ───
Histórico: 1ª — cooldown fixo GLOBAL de 2,5s que travava o leque inteiro e
só tocava som de "Erro" (lia como bug). 2ª — GLOBAL adaptativo por "calor de
spam", com véu no botão do dock. 3ª — um cooldown SEPARADO por emote; o
usuário testou e ainda dava pra spammar disparando um emote atrás do outro.

Esta versão: UM cooldown SÓ, COMPARTILHADO por todas as reações. Disparar
QUALQUER emote tranca TODOS por TUNING.shared_cooldown_seconds — não dá mais
pra alternar entre eles pra furar a espera.
  - O leque NUNCA trava (_open_flyout sempre abre); o que fica indisponível
    são os botões de emote lá dentro, cada um com o véu que ENCOLHE (mesma
    linguagem do ChargeDim do ultimate de herói, ver
    MatchUI._update_hero_skill_button).
  - O botão do dock EMOTE NÃO ganha véu (pedido do usuário na 2ª tentativa).
  - O HINO no fim do leque fica SEMPRE livre: é ordem que custa ouro e
    turno, o próprio preço já segura o spam.
```

<a id="setup-slot-button"></a>
## `_setup_slot_button`

```
Monta o botão fechado do dock (ver MatchUI._make_ui) — ícone + faixa
"EMOTE", no MESMO estilo visual dos outros 4 (fundo do tema, faixa preta
com nome, contorno branco). Ícone = um "!" grande composto pela mesma
fonte das reações (ver PixelWordFont) — não existe ícone de "emote"
pronto no projeto, e um "!" dourado já lê como "reação/expressão" sem
puxar nenhuma arte de combate emprestada pra um contexto que não é dela.
```

<a id="update-slot-visual"></a>
## `_update_slot_visual`

```
Chamado todo frame por MatchUI._update_ui (mesmo lugar que
_update_hero_skill_button). Desabilita nas mesmas condições dos outros
botões e fecha o leque sozinho se o jogador foi fazer outra coisa (mirar
uma ordem, entrar num leilão) — sem isso o leque ficaria flutuando por
cima do tabuleiro depois que o jogador já saiu do assunto.
```

<a id="apply-cooldown-veil"></a>
## `_apply_cooldown_veil`

```
Véu escuro cobrindo a fração AINDA em cooldown do botão, encolhendo da
esquerda pra direita — mesmo recurso do ChargeDim do ultimate de herói
(MatchUI._update_hero_skill_button). `filled` é 0..1 = quanto do cooldown já
passou; com 1.0 (ou sem cooldown) o véu some.
```

<a id="open-flyout"></a>
## `_open_flyout`

```
Leque com um botão por reação, ancorado à ESQUERDA do dock direito (mesmo
lado de dentro do tabuleiro — era o espelho do flyout de variante de torre,
que abria pro lado de dentro a partir do dock ESQUERDO. Aquele saiu em
2026-09-04 e este é hoje o único leque de dock do jogo.

O HINO (2026-09-02) mora AQUI DENTRO, no fim do leque — não tem botão
próprio no dock. Primeira versão tinha ganhado um 6º botão dedicado
(Action_Anthem); o usuário rejeitou de vez ("quem falou pra criar um 6º
botão na dock") e pediu de volta o que já tinha dito antes: encaixar no
leque de emote mesmo, ainda que isso misture uma ação que CUSTA ouro e
turno com o resto do leque, que é 100% de graça — por isso o botão do
hino é visualmente diferente (moldura dourada + linha de custo, ver
_build_hino_button), pra não se confundir com um emote qualquer.
```

<a id="wanted-y"></a>
## `wanted_y`

```
Bug corrigido 2026-09-02 (relato do usuário: leque "offset da tela",
HINO cortado embaixo): a posição vertical antiga só CENTRALIZAVA no
slot, sem checar se o leque cabia na tela — com 13 emotes possíveis o
leque fica alto o bastante pra estourar a borda de baixo. Mesmo clamp
que o flyout de variante de torre usava: nunca desce da borda de baixo
(max_y), nunca sobe da borda de cima (8.0).
```

<a id="word-pad"></a>
## `word_pad`

```
Encolhe a fonte pra frase caber dentro do botão (ver
PixelWordFont.fit_height) — frase curta ("BOA SORTE!") continua no
tamanho padrão de 30px, frase comprida ("TOMA ESSA!"/"MANDA VER!")
encolhe até caber, em vez de vazar pra fora da borda.
```

<a id="build-hino-button"></a>
## `_build_hino_button`

```
O botão do HINO, sempre por último no leque (visual de "separado do resto"
— moldura dourada em vez do fundo liso dos emotes, e uma linha de custo
embaixo do texto). Ao tocar, fecha o leque e sela a ordem de verdade (ver
ritual_system._begin_order/_complete_project, tipo "hero_anthem") — nada
de cooldown de emote aqui, é uma ordem com ouro e turno de verdade.
```

<a id="cost-row"></a>
## `cost_row`

```
Custo = moeda + número (pedido do usuário 2026-09-02: "HINO (ícone do
nosso gold) 30, com tamanho do número grande, é pro celular" — trocou o
texto pequeno "30 OURO · TOMA A TRILHA" pelo MESMO chip ícone+número que
CAPTURAR/PROFANAR/INTERROMPER já usam no dock direito, ver
MatchHUD.tscn ActionCost/CostIcon+CostNumber e MatchUI._style_dock_button
— só que com fonte bem maior, do tamanho que dá pra ler num celular).
```

<a id="show-popup"></a>
## `_show_popup`

```
Estoura a palavra DENTRO da lane de combate (estilo "WASTED" do GTA) — nasce
pequena e transparente, salta um pouco maior que o tamanho final (efeito
de "impacto"), acomoda, segura um instante e desvanece sozinha.

2026-09-03, pedido do usuário: "faça com que os textos caibam de forma
simétrica dentro da lane de combate". Antes a palavra era montada numa
altura FIXA (72px) e centrada na TELA — frase comprida ("PAGA PRA VER!")
furava as bordas da faixa de combate, e uma frase curta e uma comprida
nasciam com "peso" visual diferente. Agora: mede-se a faixa de combate
(FIELD_LANE/FIELD_SPAN) em pixel de tela e a palavra é ajustada
(PixelWordFont.fit_height) pra caber nela com margem igual dos dois lados —
curta fica no teto de 72px, comprida encolhe até caber. Centro = centro da
faixa, não da tela.

O retrato da faixa é calculado UMA vez, no disparo: emote não dispara
durante evento de captura (única hora que a câmera se mexe muito, ver
_on_slot_pressed) e some em ~1,5s, então não vale um atualizador por quadro.
```

<a id="combat-lane-screen-rect"></a>
## `_combat_lane_screen_rect`

```
Retângulo da FAIXA DE COMBATE em pixel de TELA (o mesmo espaço em que os
filhos da HUD/CanvasLayer vivem). A faixa em coordenada de MUNDO é
FIELD_LANE..FIELD_LANE+FIELD_SPAN em fileiras × as COLS colunas inteiras
(ver arcane_feint_match.gd); get_canvas_transform() já embute posição e zoom
da câmera ativa (mesmo recurso de MatchUI._update_event_dim). Fora do campo
único (cena2) não existe "a" faixa de combate — cai no retângulo da tela
inteira, que é como o popup se comportava antes de 2026-09-03.
```
