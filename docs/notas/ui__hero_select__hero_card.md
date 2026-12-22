# Notas de `scripts/ui/hero_select/hero_card.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_card.gd — UM card de herói da tela de escolha. Saiu de dentro de
hero_select.gd em 2026-09-02, no redesenho pedido pelo usuário ("está feia
e o boneco do herói dentro do card está pequeno demais").

O que mudou em relação ao card antigo:
  - o RETRATO passou de ~80px de altura solto no meio do botão pra 132px
    dentro da moldura de avatar do pack (ver UIKit.portrait), que é o
    "aumentar o sprite" pedido — e com filtro NEAREST, porque escalar
    pixel-art com filtro linear vira mingau;
  - o botão cinza padrão do Godot virou moldura de neon recolorida pra COR
    DE ASSINATURA DO PRÓPRIO HERÓI (HeroUltimates.COLORS: o Orc é dourado,
    o Vampiro é vinho, o Infernal é laranja, o Slime é verde) — a mesma cor
    que já aparece na faixa do ultimate dele dentro da partida;
  - a tag ("Dano / Defesa") virou chip, e a fonte subiu: mira celular.

O card agora SELECIONA em vez de começar a partida no toque. Foi o preço
do loadout de ultimate (ver ultimate_loadout_row.gd): sem um estado de
"herói escolhido" não existe onde mostrar os golpes dele. O botão JOGAR da
própria tela é quem entra na partida.
```

<a id="wire-preview-interaction"></a>
## `_wire_preview_interaction`

```
SÓ o clique (2026-09-04 — o usuário cortou o hover, queria unicamente o
clique/toque disparando): cada clique toca "attack" uma vez e volta
sozinho pro "idle" em loop quando termina (via animation_finished, que é
quem sabe quando a passada acabou — ver hero_sprite_preview.gd). Clicar de
novo enquanto o attack ainda está tocando não reinicia nada (guarda por
`preview.animation`), então não dá pra "spamar" o attack clicando rápido
demais.

Bug corrigido aqui: a primeira versão guardava `hovered`/`pressed` em vars
locais e cada `func(): ...` (mouse_entered/button_down/animation_finished)
capturava sua PRÓPRIA cópia — em GDScript, lambda captura variável local
por VALOR, não por referência, então um lambda mudar `pressed` nunca era
visto pelos outros. Resultado: ficava preso no idle pra sempre. A correção
é não precisar de estado compartilhado nenhum — só o `preview.animation`
(propriedade de um Object, isso sim compartilhado de verdade).
```

<a id="build"></a>
## `build`

```
`on_loadout_pressed` (2026-09-02, pedido do usuário: a tela de escolha
tinha virado "papagaiada" com ULTIMATE + HINO expostos inline pra todo
mundo ver — ver LoadoutModal) é opcional só pra não quebrar quem ainda
chamar build() com 2 argumentos (nenhum lugar chama assim hoje, mas o
padrão do resto do arquivo é aceitar Callable() vazio como "sem isso").
```

<a id="bloco-4"></a>
## `bloco-4`

```
Botão BUILDS (2026-09-02, era "LOADOUT" até 2026-09-08): abre a janela de
loadout deste herói (tropas, ultimate, hino, emotes). Fica DENTRO do card (que também é um Button inteiro, clicável pra
SELECIONAR) — funciona porque Button já para a propagação do clique por
padrão, então tocar neste botão nunca "vaza" pra selecionar o card por
baixo. `mouse_filter` fica no padrão (STOP), diferente do resto da coluna
(IGNORE) que só existe decorativa por cima do botão do card.
```

<a id="loadout-btn"></a>
## `loadout_btn`

```
Pílula, não card() (2026-09-02, padronização): 150×30 é uma faixa
fina demais pro enfeite de canto do card() não distorcer.
"BUILDS" e não "LOADOUT" (2026-09-08, pedido do usuário): é a palavra
que ele usa pra o que a janela faz — montar a build de tropas do
herói. Corpo 18 e não 13: REGRA ZERO do CLAUDE.md, nenhum rótulo de
botão abaixo de 18 (a palavra encurtou, então cabe no mesmo botão).
```

<a id="bloco-6"></a>
## `bloco-6`

```
UIKit.wire_interaction guarda o modulate "de repouso" em meta pra saber
pra onde voltar depois do hover (ver ui_kit.gd:_apply_state) — sem
atualizar aqui, selecionar um card enquanto o mouse ainda está em cima
faria o hover voltar pro esmaecido antigo ao sair, em vez do branco novo.
```

<a id="bloco-7"></a>
## `bloco-7`

```
A LUZ do card escolhido (2026-09-04, queixa do usuário: "quando eu clico
pra selecionar o herói as luzes se apagam todas"). O aro de seleção
sozinho não resolvia: ele é uma borda fina por cima, e o resto do card
voltava pro repouso APAGADO no button_up — o card escolhido acabava com
menos luz que qualquer card sob o mouse. Agora o repouso dele tem brilho
próprio, entre o parado e o hover (ver UIKit.LIFT_SELECTED).
```

<a id="trancado"></a>
## `trancado`

```
hero_card_lock.gd — O CARD TRANCADO (2026-09-09).

Hoje so a LUMALI cai aqui: ela abre pra quem ENSINOU alguem no PRIMEIRA VEZ
(a regra mora em scripts/progression/hero_unlocks.gd; o porque, em
docs/notas/progression__hero_unlocks.md).

O padrao do jogo pra travado e o do codex: NAO mostrar o nome, mostrar a META.
  • retrato -> silhueta PRETA CHAPADA. Nao e alpha de proposito: um heroi
    meio transparente le como "carregando", e preto chapado le como "ainda
    nao e seu";
  • nome -> "???";
  • chip da tag -> a meta ("Ensine alguem a jogar");
  • BUILDS some (nao ha loadout de heroi que nao e seu);
  • o card fica `disabled` e com o modulate de repouso mais fundo — e o
    `_kit_rest_modulate` TEM que ir junto, senao UIKit.wire_interaction
    acenderia o card trancado no toque.

A tela tambem nao pode NASCER com um trancado marcado: hero_select
._valid_start_hero pula os travados antes de cair no primeiro da lista.
```

<a id="pixel-fonts"></a>
## `pixel-fonts`

```
FONTE DO JOGO no card (2026-09-11): pedido do usuário revendo o print —
"você não alterou a parte de seleção de personagens, veja as fontes
antigas". Nome do herói, tag do arquétipo ("Dano / Defesa") e o botão
BUILDS eram fonte proporcional do tema; passam pra PressStart2P
(UIKit.pixel_label / UIKit.chip(..., pixel=true) / UIKit.pixel_button_font),
igual ao resto do kit desde a janela de BUILDS. Corpos recalibrados pro
tamanho aparente não mudar e a tag (a mais comprida: "Quantidade /
Sustain") não estourar o card — 22->18 no nome, 14->11 na tag.
```
