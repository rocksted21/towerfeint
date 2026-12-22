# Notas de `scripts/ui/kit/ui_kit.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ui_kit.gd — as peças de tela reaproveitáveis da METAPROGRESSÃO: moldura,
retrato de herói, slot, barra de XP, selo de cadeado e chip de texto.
Usado pela tela de escolha de herói (scripts/ui/hero_select/) e pelo codex
(scripts/ui/codex/) — os dois desenham a mesma linguagem visual, e ela
mora aqui pra não ser escrita duas vezes.

─── DE ONDE VEM A ARTE ───
ui/mobile-ui/Textures/, o mesmo pack de onde já saía a FONTE do tema
(Kozuka Gothic Pro Bold, ver themes/arcane_feint_theme.tres). São as peças
CRUAS do pack (Window/, Levels/, Spell Slot/, Loading Bar/, Unit Frame/,
Character/) — nada da pasta de demonstração, nenhum "Demo_*".

─── POR QUE ELAS PRECISAM DE SHADER ───
O pack inteiro é neon LARANJA e o jogo é roxo/ciano/dourado (VisualTheme).
Cada peça sai daqui com shaders/neon_tint.gdshader aplicado, que troca a
cor do brilho mantendo a forma — ver o cabeçalho do shader. É por isso que
toda função abaixo recebe um `tint`: a MESMA textura vira moldura roxa de
card, ciano de seleção, dourada de destaque ou cinza de item travado.

As margens de 9-patch abaixo foram medidas nas próprias imagens (onde a
borda decorada termina e o miolo vira liso), não chutadas.
```

<a id="block-corner"></a>
## `BLOCK_CORNER`

```
Cores de estado. Base roxa (a NEUTRAL do jogo), ciano pra seleção (o mesmo
ciano do hover do tema) e um violeta apagado pro que está travado.
O CANTO de tudo que é bloco tocável — cartão (MetaCard) e aba/trilha
(RailButton) usam este mesmo valor (2026-09-08, pedido do usuário olhando o
cartão em pílula: "esse botão grande super arredondado... acho melhor seguir
o padrão dos outros botões da tela, tá ocupando muito espaço morto"). A
pílula de raio = metade da altura continua existindo, mas só nos botões
COMPRIDOS E BAIXOS de ação (JOGAR, FECHAR, ← Voltar): num bloco alto ela
gasta os dois lados em curva e come a área onde caberia texto.
```

<a id="lift-idle"></a>
## `LIFT_IDLE`

```
O `lift` do shader — o quanto o MIOLO escuro da moldura puxa a cor. É a
peça que faltava pro botão "acender de verdade" (relato do usuário
2026-09-02, comparando com o tema antigo: "até o fundo muda um pouco de
cor, parecendo que acendeu mesmo, pegando um pouco da cor da borda").

Sem isto só a BORDA trocava de cor e o miolo continuava quase preto — meia
reação, que lê como tela travada. O tema antigo faz exatamente isto na
stylebox: o bg vai de (0.09,0.07,0.16) pra (0.13,0.16,0.28), pegando o
azul da borda de hover. Valores escolhidos comparando a moldura renderizada
lado a lado com aquele botão; acima de ~0.24 o painel lava e perde o
contraste com o texto.
```

<a id="lift-selected"></a>
## `LIFT_SELECTED`

```
Acendimento de REPOUSO de um botão ESCOLHIDO (2026-09-04, queixa do usuário:
"quando eu clico pra selecionar o herói as luzes se apagam todas, quero que
alguma luz continue acesa sinalizando que ele está selecionado").

Subiu de 0.30 pra 0.46 em 2026-09-04 ("está muito sutil, pode reforçar mais
a luz"). Encosta em LIFT_HOVER (0.48) de propósito — e o hover NÃO perde
retorno por isso, porque ele tem dois sinais que o repouso escolhido não
tem: a ESCALA (HOVER_SCALE, o card cresce) e o `modulate` indo pro branco.
Gastar o brilho no escolhido e deixar o movimento pro hover é o que permite
acender forte sem os dois estados virarem a mesma coisa.
```

<a id="tint-material"></a>
## `tint_material`

```
Versão pública do material de tinta, pra quem já tem o próprio TextureRect
montado e só quer recolorir (ex.: o cadeado que o antigo flyout de torre
enfiava no IconFace do botão-cópia; o flyout saiu em 2026-09-04, mas o
recolorir continua servindo pra qualquer botão já montado).
```

<a id="frame"></a>
## `frame`

```
Moldura 9-patch genérica. `path`/`margin` vêm das constantes acima; quem
chama normalmente usa os atalhos card()/slot()/selection_ring() abaixo.

`box` é o tamanho que a moldura VAI ter. Serve pra apertar as margens de
uma vez, na criação: NinePatchRect com margem de 43 desenhado num botão de
50px de altura sobrepõe os cantos e vira borrão.

ATENÇÃO — NÃO reconectar isto ao sinal `resized` pra clampar sozinho.
Foi o que a 1ª versão fazia (2026-09-02) e o jogo FECHAVA com signal 11 ao
abrir o codex: escrever `patch_margin_*` chama update_minimum_size(), que
muda o tamanho do nó, que reemite `resized`, que escreve as margens de
novo — realimentação até estourar a pilha. Numa tela com dezenas de
molduras dentro de containers (o codex) isso derruba o processo sem
imprimir um erro de GDScript sequer. Se um dia um tamanho novo não couber,
passe o `box` certo; não automatize.

`margin_v` separado do horizontal por causa da BARRA: a peça dela é alta
(100px) e a barra na tela tem 14-18px, então as margens verticais têm que
ser ZERO — o degradê de cima a baixo pode esmagar, os cantos arredondados
das PONTAS não.
```

<a id="portrait"></a>
## `portrait`

```
Retrato: fundo redondo do pack + o sprite do herói recortado dentro + o
aro por cima. O recorte é `clip_contents` de um Control do tamanho do
miolo — a máscara de alfa do pack (UnitFrame_Avatar_Mask) precisaria de um
shader só pra isso, e o retrato é quadrado o bastante pra não valer.

`art` é pixel-art de tropa (ver MatchConfig.HERO_ICONS), então o filtro vai
em NEAREST: escalado com filtro linear, o sprite vira mingau — o defeito
que o card pequeno de hoje já tinha e que a arte MAIOR só pioraria.

`content` (2026-09-04): pro card de escolha de herói animar em vez de
mostrar um frame parado — passa um Control PRONTO (ex.: HeroSpritePreview,
ver scripts/ui/hero_sprite_preview.gd) que já sabe se desenhar sozinho, no
lugar do TextureRect+`art` de sempre. Os dois são mutuamente exclusivos:
passando `content`, `art` é ignorado.
```

<a id="bar"></a>
## `bar`

```
Barra de progresso (XP da conta, "7/12 construções"). Fundo 9-patch + um
preenchimento 9-patch ancorado à esquerda, cuja âncora direita É a fração:
as pontas arredondadas do neon ficam intactas e só o miolo estica, que é
exatamente pra isso que o 9-patch serve.

Margens verticais ZERO nas duas peças (ver frame): as texturas do pack têm
100px de altura e a barra na tela tem 14-18 — com margem vertical os cantos
se sobreporiam e a barra viraria borrão.
```

<a id="chip"></a>
## `chip`

```
Chip de texto pequeno (as tags "Dano / Defesa" do card, o "NÍVEL 7").

Este NÃO usa peça do pack: um PanelContainer com StyleBoxFlat se ajusta
sozinho ao texto (que é de tamanho imprevisível) e já é a linguagem do
tema do jogo (ver themes/arcane_feint_theme.tres, todo em StyleBoxFlat).
Enfiar uma textura aqui exigiria medir a fonte na mão pra nada.
```

<a id="ghost-button"></a>
## `ghost_button`

```
Botão sem pintura própria — a moldura vem de card()/slot() por baixo. Todo
botão da metaprogressão nasce daqui pra ter o mesmo alvo de toque grande
(mira celular) e o mesmo som de UI.

`pivot_offset` no centro porque a reação de toque (ver wire_interaction)
cresce e encolhe o botão — sem o pivô no meio ele saltaria pro canto.
```

<a id="pill-button"></a>
## `pill_button`

```
Botão em PÍLULA — comprido e baixo (JOGAR/ONLINE/TUTORIAL/CODEX do título,
o JOGAR de baixo da tela de herói). NÃO usa card()/frame(): aquela moldura
9-patch (`LevelFrame_Background.png`) foi desenhada pra um quadrado quase
perfeito, com um enfeite decorativo pequeno em cada canto — espremida numa
faixa comprida e baixa como um botão de menu, a margem vertical do 9-patch
precisa encolher tanto que o enfeite vira uma "ferradura" grande e torta,
sempre meio-laranja não importa a cor pedida (relato do usuário 2026-09-02,
vendo os 4 botões do título: "tá destoando... parece não ter paleta").

Aqui embaixo é StyleBoxFlat puro — a MESMA técnica de troca de cor sólida
do tema do jogo (arcane_feint_theme.tres/ButtonNormal→ButtonHover, que o
usuário já tinha aprovado desde o primeiro print desta sessão) — só que
parametrizada pela cor de cada botão em vez de fixa. Sem textura, sem
9-patch, sem "ferradura": o raio da pílula é sempre metade da altura, então
nunca distorce goste do tamanho que for.
```

<a id="bloco-12"></a>
## `bloco-12`

```
Só a MOLDURA em pílula (StyleBoxFlat normal/hover/pressed), sem texto nem
som — pra quem monta conteúdo próprio em cima (ícone, texto, barra), tipo
codex_entry_card.gd, e só precisa que o Button de baixo reaja igual aos
outros. `button` já tem que existir (Button.new() ou ghost_button, mas
ghost_button pinta StyleBoxEmpty por cima disto — não misture os dois).
PILL_SELECTED (2026-09-04): o estado ACESO de repouso, pro botão que está
"ligado" mesmo sem o mouse em cima — hoje a seção aberta da janela de
loadout (ver RailButton). É o irmão em pílula do que LIFT_SELECTED faz
nas molduras de neon do card de herói, pelo mesmo motivo: sem ele, marcar
algo e tirar o mouse apaga a marcação.
```

<a id="bloco-13"></a>
## `bloco-13`

```
O estado DESABILITADO faltava aqui (bug encontrado 2026-09-03 no print do
usuário): sem esta linha o Godot cai no `disabled` do tema do projeto,
que é um retângulo chapado — e todo cartão TRAVADO da janela de loadout
(que é Button com `disabled = true`) aparecia como um bloco sem borda nem
canto ao lado de um irmão liberado em pílula. É essa a maior parte do
"desalinhado" que o usuário viu na tela.
```

<a id="pill-style"></a>
## `pill_style`

```
A moldura em pílula de UM estado. Separada de wire_pill porque quem não é
Button também precisa dela — o cartão só-de-leitura do codex/loadout é um
Panel e tem que sair idêntico ao cartão clicável (ver MetaCard._shell).

O raio é SEMPRE metade da altura, então a peça nunca distorce: é isso que
dispensa a moldura 9-patch (cujo enfeite de canto esticava em pílulas
compridas) em botões e cartões de qualquer tamanho.
```

<a id="bloco-15"></a>
## `bloco-15`

```
Entre o parado e o hover: miolo aceso a meio caminho, borda cheia
e um halo menor que o do hover. Mais fraco que PILL_HOVER de
propósito — passar o mouse na seção já aberta tem que continuar
dando retorno.
```

<a id="hover-scale"></a>
## `HOVER_SCALE`

```
═══════════════════════ REAÇÃO AO MOUSE E AO TOQUE ═══════════════════════
Um botão de moldura é só um desenho parado — sem isto a tela inteira parece
TRAVADA (relato do usuário 2026-09-02: "estão sem vida, parece até que a
tela está travada"). Os botões do tema do jogo já reagiam (borda roxa vira
ciano no hover, ver themes/arcane_feint_theme.tres); estes passam a falar a
MESMA língua, só que com a moldura em vez da stylebox:
  parado   moldura na cor de base (roxa, ou a cor do herói no card dele)
  hover    cor puxada pro ciano, brilho +, cresce
  apertado mesma cor, brilho ++, encolhe (o "afunda" do toque)
No celular não existe hover, então o par button_down/button_up é o que
carrega a resposta — por isso os dois estados existem, e não só o hover.

Reforçado em 2026-09-02 (relato do usuário: o JOGAR do menu "acende"
no hover e os cards de herói ficam "estáticos" do lado dele). Comparados
lado a lado o mecanismo já era o mesmo (Tween, brilho, escala) — só que
fraco demais pra se notar num card já cheio de arte e cor. Valores de
escala/brilho subiram e LIFT_HOVER/LIFT_PRESS acima também.
```

<a id="hover-tint-lift"></a>
## `HOVER_TINT_LIFT`

```
O hover CLAREIA a cor de base em vez de trocá-la. A 1ª versão puxava tudo
pro ciano (imitando o hover do tema) e ficou pior que o estado parado: cor
quente misturada com ciano dessatura — o dourado do Orc virava verde-oliva
e o vinho do Vampiro virava cinza. Clarear funciona pra qualquer matiz e
preserva a assinatura do herói.

Quem tem cor de base NEUTRA (as abas do codex) passa TINT_SELECTED à mão e
ganha o roxo->ciano do tema, que ali não tem identidade nenhuma a perder.
```

<a id="fill-inset"></a>
## `FILL_INSET`

```
Terceiro reforço, mesmo dia (os dois primeiros — clarear a moldura, depois
uma auréola por trás — não resolveram; relato do usuário: "só aumenta de
tamanho, não acende o fundo"). Motivo raiz, achado olhando o PNG em vez de
só o código: o miolo de LevelFrame_Background.png NÃO é transparente, é
opaco (alfa ~244) só que muito ESCURO (rgb ~23,21,19) — e o shader
neon_tint só clareia PROPORCIONAL a essa cor de origem (`glow = brilho da
textura + lift`), então por mais que `lift` suba o resultado nunca vira
uma cor sólida nova, só uma versão um pouco menos preta da mesma cor quase
preta. É por isso que a auréola (que usa a MESMA textura) também não
acendia de verdade.

O botão do tema (arcane_feint_theme.tres) não tem esse problema porque a
stylebox dele é `bg_color` PINTADO, não uma textura — trocar de
(0.09,0.07,0.16) pra (0.13,0.16,0.28) é uma cor sólida nova, não uma versão
clareada da anterior. FILL_* abaixo é isso, à mão: um Panel de cor lisa
sentado atrás da moldura, visível o tempo todo (não escondido como a
auréola), com a MESMA lógica de troca de cor sólida do tema.
```

<a id="fill-hover-mix"></a>
## `FILL_HOVER_MIX`

```
Reforço #4 (mesmo dia, relato do usuário: "ta muito fraco, poe mais
força"): o mecanismo tava certo mas os números eram tímidos demais — a
mistura de cor no fundo (0.22/0.22/0.28) mal se distinguia da cor de
repouso, e nada VAZAVA pra fora do painel. Agora:
  - o fundo usa muito mais da cor do herói (FILL_HOVER_MIX);
  - o painel ganha SOMBRA colorida (StyleBoxFlat.shadow_*) que só aparece
    no hover/apertado — é o "vaza luz pra fora do quadro" que faltava,
    sombra é sempre por baixo/atrás então nunca tampa o conteúdo do card;
  - escala, brilho da moldura e lift do shader também subiram de novo.
```

<a id="shadow-selected-alpha"></a>
## `SHADOW_SELECTED_ALPHA`

```
O HALO (sombra colorida em volta) do escolhido parado. Vai no tamanho CHEIO,
e não numa fração como o fundo: é ele que faz a luz "vazar" pra fora da
borda, e era o que mais faltava quando o efeito parecia tímido — o fundo
aceso morre dentro do card, o halo é o que se vê de longe.
```

<a id="make-fill"></a>
## `_make_fill`

```
Painel de cor LISA (StyleBoxFlat, não textura) atrás da moldura, encolhido
`FILL_INSET` pra não vazar por baixo da borda decorada. Nasce na cor de
repouso do tema (igual ao ButtonNormal) e troca pra uma versão clara da
cor do herói no hover — troca de cor SÓLIDA, é essa a diferença que faltava.
```

<a id="set-selected-glow"></a>
## `set_selected_glow`

```
Liga/desliga o acendimento de REPOUSO de um botão escolhido (ver
LIFT_SELECTED). Reaplica o estado parado na hora, então marcar um card com o
mouse fora dele já acende — não fica esperando um hover pra reagir.

Só funciona em botão que passou por `wire_interaction`; em qualquer outro
não faz nada, em vez de estourar.
```

<a id="apply-state"></a>
## `_apply_state`

```
state: 0 parado, 1 hover, 2 apertado.

O brilho vai no `modulate` da MOLDURA, não no do botão: quem usa
`button.modulate` é a marcação de escolhido/não-escolhido (ver
HeroSelectCard.set_selected e CodexScreen._show_tab), e os dois brigariam
pela mesma propriedade.

EXCEÇÃO (2026-09-02): um card NÃO selecionado já é desenhado esmaecido
(`HeroSelectCard.set_selected` bota `button.modulate` em ~0.72) — e é
justo esse esmaecimento que estava comendo o reforço acima: a moldura
clareava, mas o card inteiro continuava opaco por cima. Agora o hover
também clareia o `button.modulate` pra perto do branco (guardando o valor
"de repouso" em meta pra voltar exato ao sair, em vez de cravar 1.0 e
perder a marca de esmaecido de quem não foi escolhido).
```

<a id="mat"></a>
## `mat`

```
Cor e acendimento também ANIMAM, não trocam secos: trocar a cor no susto
enquanto a escala desliza faz os dois parecerem coisas separadas.
tween_method (e não tween_property num caminho "shader_parameter/...")
porque aqui a chamada é explícita e não depende do caminho de
propriedade do ShaderMaterial estar certo.
```
