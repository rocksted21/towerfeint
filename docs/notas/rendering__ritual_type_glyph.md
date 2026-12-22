# Notas de `scripts/rendering/ritual_type_glyph.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ritual_type_glyph.gd — o ÍCONE DE ARQUÉTIPO que acompanha a palavra do ritual
em andamento ("Construindo"/"Evoluindo") sobre a torre (ver
match_renderer._draw_ritual_action_word).

Criado 2026-09-07 a pedido do usuário: só a palavra "Construindo" não diz
QUE torre está nascendo — e é essa leitura que decide interromper o
adversário ou não. O ícone é O MESMO dos outros lugares onde o jogador já o
aprende (dock esquerdo, base da torre no tabuleiro, menu de contexto de
célula vazia): ProgressionCatalog.archetype_icon_path(slot), um alfabeto só,
trocado num Resource só (tower_archetype_icons.tres). Centrado na âncora
horizontal da palavra; a ALTURA quem escolhe é o chamador, sempre no extremo
do bloco virado pro campo (herói ao norte -> acima da palavra; herói ao sul
-> abaixo da barra). Vale pros DOIS lados igual — o do adversário é
justamente o que o jogador precisa ler pra decidir interromper.

Torre REAL e BLEFE aparecem IGUAIS aqui de propósito: os dois já escrevem
"Construindo", e revelar o tipo reivindicado — sem revelar se é de verdade —
é o próprio jogo do feint. Quem não tem arquétipo (captura, profanação,
hino) não desenha nada.
```

<a id="slot-of"></a>
## `slot_of`

```
O slot de arquétipo deste projeto, ou "" se ele não tem arquétipo
(captura/profanação/hino). CONSTRUIR (real ou blefe) carrega "slot" no
próprio Dictionary (ver tower_build_icon_row / ritual_system._begin_project).
EVOLUIR não carrega — 2026-09-08 o usuário pediu o ícone de tipo também na
evolução, então o slot vem da torre que já está no chão
(tower_system._tower_slot, que também resolve torre ainda em construção). Só
capturar/profanar continuam sem ícone.
```

<a id="draw"></a>
## `draw`

```
Desenha o ícone centrado em (`center_x`, `center_y`) — quem chama passa o
ponto logo acima da palavra, na mesma âncora horizontal dela. `alpha` é só o
pisca: a arte mantém as cores ORIGINAIS (as mesmas do dock), sem tinta de
time.
```
