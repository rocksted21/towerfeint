# Notas de `scripts/ui/verb_bar.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
verb_bar.gd — a BARRA DO MEIO da lane (2026-09-23). Toda jogada termina no
mesmo lugar e do mesmo jeito: VERDADE (dourado, com preço e moeda) ou MENTIRA
(ciano, com a máscara do antigo botão MENTIR da dock). Vale pra construir,
evoluir, enviar, capturar e vender.

A GRAMÁTICA (pedido do usuário, conversa de 2026-09-23, jogo pra celular):
  dock = VERBO  ·  toque no tabuleiro = ALVO  ·  barra = VERDADE ou MENTIRA

Quem MIRA não é a barra:
  - torre nova (CONSTRUIR): TouchPlaceAim — o fantasma já nasce numa célula
    livre, toques reposicionam;
  - torre de pé (EVOLUIR/ENVIAR/CAPTURAR/VENDER): TargetVerbAim — uma torre
    já nasce marcada (moldura de cantos), toques trocam a marcada.
A barra só pergunta pra quem estiver mirando (`bar_state()`), desenha, e
quando apertada devolve o toque pra mira (`confirm()/lie()` e `commit()`).

POR QUE O MENTIR SAIU DA DOCK: ele era o mesmo verbo em dois lugares (dock e
menus de torre) e virava um fluxo de 3 passos com menu próprio (cartões
ciano). Na barra a mentira é o OUTRO FINAL do mesmo gesto: prepara tudo igual
e decide no último toque. Isso também dá motivo pro botão do meio existir —
ele carrega uma decisão (verdade ou mentira), não é "clique a mais"
([[feedback_clique_extra_e_bug]]).

Regras que valem aqui:
  - VERDADE nunca apaga por ouro: ordem sem caixa fica PRÉ-MARCADA (ver
    _plan_at). Só apaga com alvo inválido (sem espaço) ou na aula do MENTIR
    da 1ª partida (FirstMatchCoach.bar_truth_locked).
  - MENTIRA some enquanto a guia não ensinou (game.feint_coached_out) e fica
    com alfa baixo quando FeintAffordability.can_bluff diz não (carteira,
    abertura do Turno Zero, inimigo atordoado). Alfa baixo = desligado
    ([[feedback_alpha_baixo_le_como_desligado]]).
  - Ouro/moeda é do real; ciano/máscara é do blefe ([[project_mentir_nao_e_loja]]).
  - Cadência: o tick roda por quadro mas só reescreve texto/estado/posição
    quando a chave muda (regra dos 60 FPS do CLAUDE.md).

Números e textos no Inspector: tuning/touch_aim_tuning.tres, grupos
"Botão central", "Barra: MENTIR" e "Barra: torre marcada".
```

<a id="moldura"></a>
## `moldura`

```
verb_bar_target_frame.gd — os quatro cantos pulsando em volta da torre que a
barra vai afetar. Mora na HUD (CanvasLayer) de propósito: o holofote da mira
(TargetingSpotlight) sobe as torres-alvo acima do véu (z 10), e qualquer
marca desenhada no mundo ficaria atrás delas. O retângulo no MUNDO é medido
uma vez por troca de alvo (todas as células de tower_footprint_owner daquela
âncora + `target_frame_rise_cells` pra cima, onde o corpo da torre desenha);
a câmera muda a cada quadro, então a conversão pra tela acontece no _draw,
que roda a 20 Hz pelo UiRefresh. A construção não usa a moldura: lá o
fantasma já é a marca.
```

<a id="frase"></a>
## `frase`

```
FRASE EMBAIXO DA BARRA (2026-09-23, pedido do usuário: "texto grande, jogo
pra celular, explicando com poucas palavras o que é o ENVIAR"). Uma linha por
verbo em TouchAimTuning.verb_hints — hoje só o ENVIAR, o único verbo que
PERDE a torre: "VAI PRO COMBATE E NÃO VOLTA" (a sugestão dele era "Envie sua
torre para o combate, você perde ela no outro turno", resumida). Corpo 20 na
fonte pixel, cor do verbo (o mesmo par cor+palavra do botão da dock), de
ponta a ponta da tela logo embaixo da barra. ~27 letras cabem entre os dois
heróis estacionados ao lado das docks; frase maior tem que ser resumida,
nunca encolhida (REGRA ZERO do CLAUDE.md).

Mesmo dia, 2ª frase: EVOLUIR ganhou "ESCOLHA A TORRE PRA EVOLUIR" (pedido
dele) — ensina que a torre marcada de saída pode ser trocada com um toque.
```

<a id="moldura-sem-subida"></a>
## `moldura-sem-subida`

```
target_frame_rise_cells nasceu 1.0 e foi pra 0.0 no mesmo dia (print do
usuário: só os dois cantos de BAIXO apareciam). Toda torre já reserva as DUAS
fileiras da zona (TowerGeometry._tower_footprint_cells), então o pé já cobre
o corpo; a célula a mais jogava os cantos de cima pra fora da tela na zona
norte. O mesmo número manda no toque no corpo da torre (TargetVerbAim.
_target_under), que com 0 fica só na célula tocada — que já é da torre.
```

<a id="legenda-do-tipo"></a>
## Legenda do tipo acima do CONSTRUIR (2026-09-25)

```
Com o anel no lugar da dock, os nomes das torres (RAPIDA/AREA/DISTANCIA/
ESPECIAL) sumiram da tela: o anel só mostra ícone. O usuário pediu uma
explicação curtíssima em cima do botão CONSTRUIR, dizendo o que a torre
escolhida faz. Texto em touch_aim_tuning.tres (tower_captions, por
arquétipo), sem acento por causa da fonte pixel; inglês em lang_en.gd.
Mora em verb_bar_caption.gd; a VerbBar só chama build/show_text/place_over.
top_y() passou a devolver o topo da legenda quando ela está no ar, pro aviso
SEM ESPAÇO da TouchPlaceAim pendurar acima dela e não por cima.

Rodada 2 (mesmo dia): simétrica à frase de baixo (tela inteira, mesmo
corpo hint_font_size, mesma folga hint_gap); a palavra entre *asteriscos*
sai no vermelho da paleta-mestra (#FF6579). Chave "capture" = legenda da
Forja no CAPTURAR. Online: é só UI local, o cliente passa pelo mesmo
MatchUIHud._update_ui — nada vai pela rede.
```
