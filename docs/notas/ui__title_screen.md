# Notas de `scripts/ui/title_screen.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
title_screen.gd — tela de título. A cena (Title.tscn) é do usuário: os 4
botões (JOGAR/ONLINE/TUTORIAL/CODEX) nasciam lá como Button de tema puro.

─── UNIFICAÇÃO 2026-09-02 ───
Pedido do usuário, comparando o print do título com o da escolha de herói:
"parecem dois jogos". E tinha razão — a tela de herói usa as molduras
neon do UIKit (scripts/ui/kit/ui_kit.gd) com a cor de cada herói, e o
título continuava nos Button de StyleBoxFlat do tema (arcane_feint_theme
.tres), uma linguagem visual diferente coexistindo na mesma sessão.

Backup da cena/script de ANTES desta troca:
/Users/lucian/Projetos Rocksted/Arcane Feint/backups/2026-09-02-title-screen/

Em vez de editar Title.tscn à mão (é a cena do usuário — mesma regra que
já vale pro botão VOLTAR e pro JOGAR de HeroSelect, ver hero_select.gd),
os 4 Button originais são trocados em código, no MESMO lugar da VBox
(`_replace_with_kit_button`), por moldura+preenchimento+brilho do UIKit —
a mesma peça que os cards de herói e o JOGAR de lá usam. Mantém a
IDENTIDADE de cor que já existia: JOGAR usa TINT_GOLD (igual ao JOGAR de
HeroSelect), TUTORIAL e CODEX usam as cores que a cena já cravava à mão
(TINT_IDLE e TINT_GOLD, coincidência feliz — ver comentário abaixo de
cada uma), e ONLINE ganha TINT_SELECTED (o ciano do tema) por não ter
precedente próprio.
```

<a id="codex-button"></a>
## `codex_button`

```
CODEX (2026-09-02): tela própria com tudo que a metaprogressão tem pra
conquistar — variantes de torre, ultimates e provocações — e o nível de
conta. Fica aqui no Título, e não na escolha de herói, por decisão do
usuário: aquela tela já está cheia e é jogada no celular.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Cinto de segurança do ONLINE (2026-09-05): a partida online não derruba
mais a sala ao trocar de cena (ela precisa sobreviver ao fim da partida —
ver arcane_feint_match._exit_tree e hero_select_online_sync.gd). Todo
caminho que chega AQUI já devia ter chamado leave_session()/stop(); se um
escapar, uma sala fantasma ficaria aberta e a tela de ONLINE voltaria
cinza e sem conseguir hospedar de novo (bug relatado pelo usuário). Estar
no menu principal é, por definição, não estar em sala nenhuma. No-op
quando não havia sessão.
```

<a id="replace-title-with-logo"></a>
## `_replace_title_with_logo`

```
Troca o texto solto "TOWER FEINT" pela marca de verdade (GameLogo, ver
scripts/ui/kit/game_logo.gd) — pedido do usuário 2026-09-02, depois de ver
3 direções de logo e escolher "SIGILO PIXEL". Mesmo padrão de
`_replace_with_kit_button`: entra no lugar do TitleLabel original, o
antigo morre em seguida, Title.tscn não é tocada.
```

**2026-10-02:** a arte virou `ui/logo/sabotowers_logo.png` (nome novo do jogo:
SABOTOWERS — o FEINT saiu do jogo). PNG do ChatGPT com a transparência travada
em 0/255 (vinha 253 no miolo + halo fraco) e recortado na borda; pixels intactos.
Original em `../Logo_sabotwers.png`. Antes era `tower_heroes_logo.png`.

**2026-10-02 (2):** o Tower Heroes do Codex ficou torto e voltou o
`tower_feint_logo_concept_2_first.png`, cuja arte é deslocada pra DIREITA no
PNG (centro em 54,6% da largura) — por isso existia o espaçador `balance` de
56px à direita do logo. O SaboTowers é centrado no PNG (recortado na borda),
então o `balance` saiu e o logo ocupa o slot inteiro (476x280, que não mudou)
com STRETCH_KEEP_ASPECT_CENTERED. Logo novo que não for centrado no PNG:
recortar na borda antes, não remendar com espaçador.

**2026-10-02 (3):** escolhido `ui/logo/sabotowers_logo_v3.png` (de `../logo_sabo3.png`,
ChatGPT com cores de noite; mesma trava de alpha 0/255 + recorte). Mantém torre
azul x torre vermelha (o 1x1). O `sabotowers_logo_master_v2.png` (torres roxas,
SABO ciano) ficou na pasta mas saiu de uso — perdia o azul x vermelho.

<a id="hero-showcase"></a>
## `HERO_SHOWCASE`

```
Vitrine dos heróis com arte própria do PixelLab rodando no título —
2026-09-04, pedido do usuário "vamos ver como fica" (começou só com o
Zarak, agora já entra cada herói assim que ganha spritesheet próprio: ver
HERO_AVATAR_ART em scripts/data/hero_avatar_art.gd). Usa HeroSpritePreview
(scripts/ui/hero_sprite_preview.gd), que lê HERO_AVATAR_ART igual ao
desenho de partida (match_renderer._draw_character_frame).

v2 (duas colunas ancoradas nas bordas, fora da VBox) tirava o impacto na
altura, mas o usuário viu as duas versões e preferiu o IMPACTO VISUAL da
v1 — fileira única, entre Subtitle e os botões, dentro da própria VBox
(comparar prints: v1 parecia muito melhor). Voltamos pra v1; o preço em
altura (empurra logo pra cima / botões pra baixo) é compensado junto em
`_tighten_vbox_spacing()` abaixo — aperta separation/Spacer pra sobrar
espaço de novo, em vez de tirar o herói da VBox.

Lista deliberadamente curta e manual (não "todo mundo em HERO_AVATAR_ART")
porque reino_humano/natureza ainda usam arte genérica de tropa ali — só
entra aqui quem já tem sprite PRÓPRIO de herói.
```

<a id="vbox-separation-tight"></a>
## `VBOX_SEPARATION_TIGHT`

```
O preço da vitrine (acima) em altura: uma gaveta a mais na VBox e um gap
de separation=18 a mais na tela toda. Pedido do usuário depois de ver o
print — "diminuir o espaçamento entre o logo e o espaçamento entre os
botões pra fazer tudo aparecer". `separation` é o gap ENTRE TODOS os
filhos da VBox (logo↔subtítulo↔vitrine↔spacer↔cada botão) — apertar um
valor só resolve os dois pedidos de uma vez. Spacer (o respiro fixo antes
do JOGAR) também encolhe, senão sobra um vão parado bem ali.
```

<a id="replace-with-kit-button"></a>
## `_replace_with_kit_button`

```
Troca um Button de tema (da cena do usuário) por um botão UIKit — moldura
9-patch + preenchimento sólido + brilho no hover (a mesma peça de
hero_card.gd/_make_play_button, ver ui_kit.gd:wire_interaction) — SEM
mexer no Title.tscn: entra na mesma posição da VBox que o antigo ocupava,
com o mesmo tamanho mínimo, e o antigo morre em seguida.
```

<a id="button"></a>
## `button`

```
UIKit.pill_button, não card()+wire_interaction: estes botões são
compridos e baixos, e a moldura de card() é feita pra formato quase
quadrado — esticada numa faixa fina ela distorce (ver comentário de
pill_button em ui_kit.gd). Padronização pedida pelo usuário 2026-09-02.
```

<a id="on-tutorial-pressed"></a>
## `_on_tutorial_pressed`

```
O tutorial NÃO passa pela tela de herói: quem nunca jogou não tem como
escolher herói e mapa antes de saber o que é uma virada. Ele fixa a
configuração mais simples possível (mapa clássico de 1 lane) e cai direto
na partida guiada — ver scripts/ui/tutorial.gd.
Dificuldade não existe mais (removida 2026-08-28): o roteiro do tutorial
nem chama a IA de verdade (ver ritual_system._choose_enemy_order).
```

<a id="pixel-buttons"></a>
## `pixel-buttons`

```
FONTE DO JOGO no título (2026-09-11): pedido do usuário comparando esta tela
com a janela de BUILDS ("os botões estão legais, só alterar a fonte") — os
botões JOGAR/ONLINE/TUTORIAL passam a usar UIKit.pixel_button_font (a mesma
PressStart2P do resto do kit) em vez da fonte proporcional que pill_button
usava. Corpos recalibrados pro tamanho aparente não mudar (28->22, 22->18,
ver comentário de conversão em ui_kit.gd).

CODEX saiu da tela — ver `_remove_codex_button`.

O botão VOLTAR (hero_select.gd) e qualquer botão com "←" continuam na fonte
proporcional: PressStart2P não tem esse glifo e ele vira tofu (ver
[[feedback_no_unicode_symbols_in_pixel_font]] na memória do usuário) —
mesma exceção que codex_screen.gd já fazia pro botão de voltar.
```

<a id="style-subtitle"></a>
## `style-subtitle`

```
Subtítulo "Tower Defense PvP 1v1" estava em font_size 12 — ilegível no
celular (REGRA ZERO do CLAUDE.md, mínimo 16 em qualquer lugar). Usuário deu
duas saídas ("ou tiramos, ou aumentamos") — escolhida a segunda, subindo pro
mesmo corpo do texto branco da janela de BUILDS (MetaCard.BODY_FONT_SIZE,
20) em vez de um número novo, pra não inventar mais um tamanho de fonte no
jogo.
```

## studio-mark

2026-09-13, dia em que o estúdio ganhou nome e logo (BAIT GAMES + A MORDIDA,
ver `docs/GAMEDESIGN_marca.md`). O selo entra por código, como todo o resto
que este script acrescenta à cena do usuário.

Por que ancorado no rodapé e não como última gaveta da `Center/VBox`:

- dentro da VBox ele soma altura ao bloco central, e o bloco central já está
  no limite — a vitrine de heróis (80px) foi o que obrigou a apertar a
  separação pra 10 (ver `#vbox-separation-tight`);
- assinatura de estúdio fica colada na borda de baixo em qualquer jogo; no
  meio ela vira parte do menu e disputa atenção com o JOGAR.

Folga conferida em 960x540: a VBox termina por volta de y=477 e o selo ocupa
de 496 a 528. Se alguém aumentar `STUDIO_MARK_SCALE` ou acrescentar mais uma
gaveta na VBox, medir de novo.

<a id="regra-de-cor"></a>
## `regra-de-cor` (2026-09-25)

Ele perguntou se o jogo estava colorido demais (amarelo, roxo, azul). As 3 cores
ficam — elas saem do logo (TOWER azul, FEINT dourado, castelo roxo) —, o que
faltava era a cor QUERER DIZER algo. Regra aplicada nos menus:

- **Dourado ACESO** (`SolidButton.pill`; o bloco cheio `SolidButton.build` só
  no JOGAR grande da ranqueada — no meio de pílulas ele ficava "bufado", ver
  `ui__kit__solid_button.md#pill`): a ação principal, UMA por tela — JOGAR
  (título, seleção, ranqueada), + CRIAR SALA / PRONTO (sala de amigo), JOGAR
  NOVAMENTE, ENTRAR / SALVAR NOME (conta), OK do prêmio de temporada,
  ESCOLHER, ACEITAR, VER BUILDS.
- **Azul**: online e conta — ONLINE, SALA DE AMIGO, ENTRAR CÓDIGO, CONTA.
- **Roxo**: todo o resto — VOLTAR, CODEX, TUTORIAL, LOJA, BUILDS, SKINS,
  RANKING, TEMPORADA (o texto fica dourado quando está acabando), MODIFICADORES.

Junto: todo VOLTAR de tela cheia virou o mesmo "← VOLTAR" em fonte pixel (a
seleção, o codex, a temporada e o ranking usavam "← Voltar" em caixa mista), e
o título da seleção passa por `UIKit.fold_accents` (saía "HERóI").
