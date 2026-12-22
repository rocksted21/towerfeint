# Notas de `scripts/rendering/tower_badge_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_badge_tuning.gd — todos os números da IDENTIDADE VISUAL da torre no
tabuleiro (ver tower_base_badges.gd e tower_hint_chips.gd) num Resource
editável pelo Inspector, regra do projeto: valor de tuning vira .tres, não
const espalhada pelo script (mesmo padrão de HeroNameplateTuning/
TroopVisualTuning). Instância padrão em res://tuning/tower_badge_tuning.tres.

─── DE ONDE ISSO VEIO (2026-09-05) ───
Prints do usuário com três colisões no mesmo ponto acima da torre: o
"CAPTURÁVEL" da Forja por cima da placa de vida do herói, a barra do
CastRing por cima do rótulo de hover, e a placa "AGENDADA" por cima do
mesmo rótulo. A causa não era nenhum dos três: era que SEIS sistemas
ancoravam textos no mesmo ponto (foot.y - CELL*1.9, -34, -CELL*1.35...),
cada um com offset chumbado no olho, sem ninguém arbitrando o espaço.

A saída foi tirar TEXTO de onde uma figura já dizia a mesma coisa:
  - o hover "Nv 1 · PORRADA · PÓLVORA" morreu (o arquétipo já tem sprite
    próprio, a variante já tem ícone; só o NÍVEL não tinha figura — virou
    pips no pé da torre). O texto por extenso continua no menu de clique.
  - "CAPTURÁVEL"/"EVOLUÍVEL" viraram SELO NO CANTO da torre em vez de
    palavra voando 1,9 célula acima dela — que é o que cruzava o herói.
  - "AGENDADA: N Turnos" virou selo de ampulheta + número (ver
    schedule_compact abaixo pra voltar ao texto antigo).
```

<a id="identity-always"></a>
## `identity_always`

```
─────────────────── FILEIRA DE IDENTIDADE (pé da torre) ───────────────────
O selo de variante + os pips de nível, a única coisa que fica visível o
tempo todo em TODA torre. Desligue aqui pra voltar ao comportamento antigo
(identidade só na torre em foco, ver MatchRenderer._tower_badge_focus_cell).
```

<a id="identity-outer-edge"></a>
## `identity_outer_edge`

```
A fileira fica na BORDA EXTERNA do tabuleiro, não sempre embaixo da torre
(2026-09-05, pedido do usuário: "jogar a barra de tipo de torre e nível de
torre mais ao norte, pra ficar mais ou menos igual ao sul... aí liberaríamos
esse espaço de briga de status").

Torre da zona SUL: embaixo dela, como sempre foi — ali é o rodapé do
tabuleiro, não passa ninguém. Torre da zona NORTE: ESPELHADO, em cima dela,
porque "embaixo" de uma torre do norte é o meio do campo, justo onde o herói
para pra ritual e onde o bloco palavra+barra passou a morar. Era essa a
briga do print.
```

<a id="identity-offset-y"></a>
## `identity_offset_y`

```
Distância entre a borda da torre e a fileira — era a const
BADGE_BASE_OFFSET_Y do MatchRenderer (13). Vale pros dois lados.

A fileira é presa dentro do retângulo do tabuleiro (ver
TowerBaseBadges._row_y): no norte, "acima do topo do footprint" cai meio
palmo pra fora da tela, e sem a trava a chapa saía cortada pela borda de
cima. Por isso, NO NORTE este número quase não importa — a trava manda. Quem
ele posiciona de verdade é a torre do SUL.

Este aqui vale pro NORTE (e pro modo `identity_outer_edge = false`); o sul
tem o seu, logo abaixo.
```

<a id="identity-offset-y-south"></a>
## `identity_offset_y_south`

```
Distância da torre do SUL até a fileira, separada da do norte (2026-09-05,
pedido do usuário: "posicione o indicador de tipo e nível mais ao sul, quase
encostando na barra de progresso do turno... isso APENAS nas que estão na
zona de construção ao sul, os do norte não mexa").

Precisa ser um número próprio porque o antigo valor único empurrava os dois
lados de uma vez: no norte a chapa já vive colada na trava de tela e mexer
no offset comum arriscava tirá-la do lugar que o usuário aprovou.

32 é o que sobra: o pé da torre do sul está sempre na fileira 7 (ver
arcane_feint_match.gd), então a borda do tabuleiro cai em +16 e a barra de
progresso do turno é a próxima coisa na tela. 32 deixa a chapa uns poucos
pixels acima dela, e a trava de tela (identity_screen_margin_bottom) segura
se a câmera abrir na faixa de virada.
```

<a id="identity-screen-margin-top"></a>
## `identity_screen_margin_top`

```
Folga entre a fileira e a borda da TELA (não do tabuleiro — ver
TowerBaseBadges._row_y). Prender no retângulo lógico do tabuleiro puxava a
fileira do sul pra cima à toa: o chão da cena continua desenhado abaixo da
fileira 7. Prender na tela também acerta sozinho quando a câmera dá zoom-out
na faixa de virada.

Embaixo a folga é maior porque ali mora a barra de progresso do turno, que é
HUD e passa por cima de tudo.
```

<a id="identity-show-icon"></a>
## `identity_show_icon`

```
ARQUÉTIPO (os 4 do dock esquerdo: PORRADA/ELITE/DISTÂNCIA/ESPECIAL) ou
ÍCONE no selo da torre, ou só o NÍVEL?

2026-09-08, print do usuário no fim de uma partida cheia: "achei muita
bagunça... acho que o nível e o tipo de torre em cada torre está bagunçando
visualmente". Ele está certo, e a metade que sobra é o ÍCONE: o arquétipo
já se lê pelo SPRITE da torre — porrada, elite, distância e especial têm
silhuetas diferentes — enquanto o NÍVEL não tem nenhuma outra figura no
tabuleiro. Com oito torres em pé, oito selos de duas partes viram uma
fileira de símbolos competindo com tropa, bandeira, barra de vida e placa
de ordem.

Desligado, o selo encolhe pro dígito sozinho (a mesma fileira estreita que
a FORJA já usa desde 2026-09-05, ver TowerBaseBadges._identity_icon) e o
símbolo continua vivo onde ele informa de verdade: no BOTÃO do dock que
constrói a torre, e no menu de clique dela.
```

<a id="identity-use-archetype-icon"></a>
## `identity_use_archetype_icon`

```
VARIANTE (MURALHA/PÓLVORA/…) no selo da torre?

Arquétipo, por padrão (2026-09-05). O selo existe pra fechar o laço com o
BOTÃO que o jogador apertou — são 4 símbolos pra vida inteira, e o mesmo
desenho no botão e na torre construída. A variante já é decidida no LOADOUT,
uma por arquétipo por partida (ver [[project_tower_variant_axis]]): dentro
da partida ela não distingue duas torres do mesmo tipo, então no tabuleiro
ela informava pouco e trazia um segundo alfabeto de 8 símbolos junto. Ela
continua por extenso no menu de clique da torre.
```

<a id="identity-icon-size"></a>
## `identity_icon_size`

```
Lado do ícone quadrado. 2026-09-05 (print do usuário: "diminuir um pouco
mais o quadrado cinza de fundo, ele está atropelando o quadrado da torre
vizinha quando as torres são pequenas"): a fileira inteira precisa CABER em
uma célula (32px) — com ícone 11, gap 3,5, pips 2,2 e padding 3 ela dava 37
e invadia a vizinha. Estes valores fecham em ~32.
2026-09-07 (pedido do usuário: "aumenta o tamanho desse número, o jogo é
pra celular"): 10 -> 13, junto com level_font_size. O ícone sobe com o
número porque a fileira é UMA leitura — um dígito de 16 ao lado de um ícone
de 10 faz o ícone virar sujeira. A conta de caber na célula continua de pé:
padding 3 + ícone 13 + gap 2,5 + dígito ~9 = ~27,5, dentro dos 32.
```

<a id="identity-focus-pulse-speed"></a>
## `identity_focus_pulse_speed`

```
PULSO da torre em foco (mouse em cima ou menu aberto) — 2026-09-05, pedido
do usuário. A diferença de opacidade sozinha (0,72 -> 1,0) era discreta
demais pra dizer "é ESTA aqui que você está olhando" com várias torres na
tela; o movimento resolve o que a opacidade não resolvia.
Em tempo REAL, pra continuar pulsando com o jogo congelado.
```

<a id="level-as-number"></a>
## `level_as_number`

```
─────────────────────────── NÍVEL DA TORRE ───────────────────────────
NÚMERO, não três losangos (2026-09-05, pedido do usuário: com muitas torres
coladas "as barras de tipo e nível parecem formar uma coisa só, não dando a
entender uma divisão de torres"). Os pips ocupavam ~15px de largura numa
célula de 32 — as chapas vizinhas quase se encostavam e liam como uma faixa
contínua. Um dígito ocupa ~6: sobra um vão de uns 12px entre uma torre e a
seguinte, e é o VÃO que faz o olho separar as torres.

E o número ganhou COR POR NÍVEL (ideia do usuário na mesma mensagem), que os
pips não tinham como dar: a rampa vai de frio pra quente pra branco-quente,
então dá pra ler "aquela torre ali é mais forte" sem contar nada.
```

<a id="level-font-size"></a>
## `level_font_size`

```
10 -> 16 em 2026-09-07, mesmo pedido do ícone acima. O número do nível é a
única coisa que a torre diz o tempo todo, e num telefone na mão 10px é
decoração, não informação. A baseline já é calculada por ascent/descent (ver
TowerBaseBadges._draw_identity_row), então crescer aqui não desalinha nada.
```

<a id="buff-row-gap"></a>
## `buff_row_gap`

```
───────────────────── FILEIRA DE BUFFS (só em foco) ─────────────────────
Ela desce pra BAIXO da identidade em vez de dividir a linha com ela: antes
_draw_tower_variant_tag e _draw_tower_buff_badge_row desenhavam os dois
centrados no MESMO ponto (bug real, ícone em cima de ícone numa torre com
variante e buff). Duas fileiras fixas também evitam a fileira inteira
"pular de largura" quando o mouse entra e sai da torre.
Distância NA TELA entre a fileira de identidade e a de buffs — a de buffs
fica sempre este tanto mais pra baixo (ver TowerBaseBadges._row_y), nos dois
lados do tabuleiro. Era `buff_row_offset_y` (25.0), que no norte jogava a
fileira de buffs ACIMA da de identidade por causa do sinal do offset.
```

<a id="chip-offset"></a>
## `chip_offset`

```
─────────────────── SELOS DE CANTO (capturável/evoluível) ───────────────────
Deslocamento do centro da célula do PÉ até o centro do selo — canto
superior direito da arte da torre. O ponto todo de estar num CANTO é não
disputar a coluna do meio, que é de quem tem número/verbo pra dizer
(barra do CastRing, palavra do ritual, selo de agendada).
CENTRADO no X (2026-09-05, pedido do usuário: "deixa o símbolo da torre
neutra alinhado ao centro, veja que está torto para a direita"). Nasceu em
+16, no canto superior direito, pra fugir da coluna do meio — mas a coluna
do meio acima da torre só é disputada por quem está EM RITUAL, e o selo sai
de cena justamente quando alguém começa a canalizar ali (ver
draw_capture_hint). Não havia com quem brigar; só ficava torto.
```

<a id="chip-radius"></a>
## `chip_radius`

```
Raio da chapa redonda do selo e lado do ícone dentro dela. O ícone cresceu
50% em 2026-09-05 (12 -> 18): o selo da Forja deixou de ser só uma DICA e
virou a MARCA DE POSSE dela — quem diz de quem é a relíquia agora é ele, no
lugar da bandeirinha removida — então precisa ser lido de longe.
```

<a id="chip-plate-enabled"></a>
## `chip_plate_enabled`

```
A CHAPA REDONDA + ANEL saiu (2026-09-05, pedido do usuário: "ficou muito
grande o 'ao redor' do ícone... ou daria pra tirar esse círculo e deixar
apenas o ícone? Daí você faria algo nesse ícone igual você fez nos heróis,
uma aura"). Ligue de volta aqui pra ter o círculo escuro com anel.
```

<a id="chip-aura-radius"></a>
## `chip_aura_radius`

```
─────────────────────────── AURA DO SELO ───────────────────────────
O halo na cor do dono atrás do ícone — a mesma leitura do contorno dos
heróis (hero_outline.gdshader), só que desenhado em círculos concêntricos
porque aqui não há shader, é uma _draw() direta.

É ELA que carrega a posse agora: cinza sem dono, cor do time depois de
capturada. Bem mais leve na tela que o anel fechado, que competia de igual
pra igual com a arte da torre.
13 e não mais: o ícone tem 18 de lado, então metade dele já ocupa 9 — sobram
~4px de halo em volta da silhueta. Foi o que fez a aura ler como BRILHO e
não como um disco colorido atrás do desenho (que era o "ao redor grande
demais" de que o usuário reclamou no anel).
```

<a id="pennant-enabled"></a>
## `pennant_enabled`

```
─────────────── FLÂMULA DE POSSE (a bandeirinha, agora no selo) ───────────
A bandeirinha da Forja (MatchRenderer._draw_relic_banner, um mastro com um
pano em cima da torre) foi removida em 2026-09-05 a pedido do usuário e o
que ela dizia foi todo pra dentro deste selo:
  • DE QUEM É  -> a cor do anel (cinza sem dono, cor do time depois);
  • QUE LADO   -> esta flâmula saindo do anel, apontando pro lado do dono
                  (azul mora à esquerda do mapa, vermelho à direita);
  • CAPTURA EM ANDAMENTO -> o selo nasce grande e assenta conforme a barra
                  enche, piscando, com a cor derretendo pra do capturador;
  • O ESTOURO DA CAPTURA -> o mesmo pulo branco de sempre (ver
                  game.capture_flag_flashes).
Quem não tem dono não ganha flâmula: não há lado nenhum pra apontar ainda.
DESLIGADA junto com a chapa (2026-09-05): sem o anel pra prendê-la, a
flâmula ficava um triângulo solto ao lado do ícone. Quem diz o lado agora é
a cor da aura — foi o próprio usuário quem propôs a troca ("continua com a
ideia de ter um indicativo pra quem domina, daí você faria isso através
dessa aura"). O código continua de pé pra religar.
```

<a id="chip-neutral-color"></a>
## `chip_neutral_color`

```
Cinza da relíquia SEM dono. Mesmo tom da bandeirinha antiga
(MatchRenderer.NEUTRAL_FLAG_GRAY, que continua tingindo a arte da torre):
o roxo de game.NEUTRAL passava ideia de já ter identidade, não de estar
livre pra qualquer um.
Claro, não o cinza-chumbo da arte: a aura fica em cima de uma torre escura,
e o tom da bandeirinha antiga (NEUTRAL_FLAG_GRAY) sumia ali. Continua lendo
como "sem dono" — é a única cor da rampa que não é cor de time.
```

<a id="upgrade-hint-enabled"></a>
## `upgrade_hint_enabled`

```
O selo de EVOLUÍVEL na primeira torre está DESLIGADO (2026-09-05, pedido do
usuário: "vamos remover por enquanto esse aviso"). Nos prints dele o selo
caía bem na faixa entre a torre e a placa de ouro/vida do herói, junto do
bloco palavra+barra que também estava se reposicionando — três coisas
disputando a mesma faixa. O código dele fica de pé (TowerHintChips.
draw_upgrade_hint): é só ligar aqui quando o resto dessa faixa assentar.
O CAPTURÁVEL da Forja continua ligado — ele mora no canto da torre neutra,
que não é a faixa disputada.
```

<a id="schedule-compact"></a>
## `schedule_compact`

```
───────────────────── SELO DA ORDEM AGENDADA ─────────────────────
true  = ampulheta + número de turnos, chapa de OURO com tinta escura
        (selo/carimbo: a mesma família do tracejado dourado que já cerca a
        célula alvo). Sem moldura fechada e sem a palavra.
false = a placa de texto antiga ("AGENDADA: 3 Turnos" em caixa preta).
```

<a id="ritual-word-gap"></a>
## `ritual_word_gap`

```
─────────────────── BLOCO DO RITUAL (palavra + barra) ───────────────────
A palavra da ação ("Construindo"/"Evoluindo"/"Capturando"…) e a barra de
progresso do CastRing são UM BLOCO SÓ, sempre na mesma ordem: palavra em
cima, barra logo abaixo (2026-09-05, pedido do usuário — antes a barra vinha
primeiro e ficava "lá em cima", solta da palavra).

E o bloco TROCA DE LADO conforme onde o herói está: ele nasce do lado da
torre OPOSTO ao herói, então o herói nunca é atropelado pelo próprio ritual.
Era o que faltava no print da torre ao SUL do herói — o bloco subia por
cima dele. A ordem interna nunca muda de um lado pro outro, de propósito:
a animação de INTERROMPER quebra a barra visualmente e precisa do mesmo
desenho nos dois casos.

Respiro entre a base da palavra e o topo da barra.
```

<a id="ritual-block-below-y"></a>
## `ritual_block_below_y`

```
Y da barra (coordenada local do CastRing, que fica no centro do footprint
da torre) quando o bloco está EMBAIXO — o que, desde 2026-09-07, quer dizer
"torre da zona NORTE" e só ela (ver RitualColumn.block_below: o bloco vai
sempre pro lado virado pro campo, e no sul esse lado é o de cima). O Y do
lado de cima é o que estiver autorado no BarBg de
scenes/effects/CastRing.tscn.

22 -> 30 em 2026-09-07, pra ESPELHAR o sul, que é o lado que o usuário
aprovou. Lá a barra pousa 2px depois dos pés do herói e a palavra encosta
nos últimos pixels dele; com 22 o bloco caía no MEIO do corpo dos dois heróis
que agora ladeiam a torre do norte (ver RitualColumn.stand_cost) e o
"Construindo" cruzava o peito deles. Com 30 a barra sai logo abaixo do
footprint e a palavra volta pra altura dos pés, igualzinho ao sul. O preço é
a palavra passar por cima da parte de baixo da ARTE da torre — troca boa: a
torre é cenário parado, os heróis são os atores da cena.
```

<a id="ritual-block-always-below"></a>
## `ritual_block_always_below`

```
SEMPRE do lado de baixo da torre, em vez de "do lado oposto ao herói"
(2026-09-05, depois de renderizar os dois casos e comparar).

Ligado resolve as DUAS queixas do usuário de uma vez, e por isso é o padrão:
 • torre ao NORTE ("posicionar o texto e a barra mais abaixo, um pouco acima
   da barra de life e gold do herói"): com o bloco sempre embaixo, ele cai
   justo no vão entre a torre e a placa do herói, em vez de ser espremido
   contra o topo da tela — e o NOME do herói, que ocuparia esse vão, se
   recolhe sozinho enquanto ele age (ver hero_nameplate_fold.gd);
 • torre ao SUL ("a barra deve ficar um pouco mais acima"): 22 em vez de 30.

E de brinde o bloco passa a ficar no MESMO lugar em toda torre da partida —
o olho aprende um lugar só, e a animação de INTERROMPER quebra a barra
sempre no mesmo ponto relativo à torre.
```

<a id="ritual-type-icon-size"></a>
## `ritual_type_icon_size`

```
─────────────── ÍCONE DE ARQUÉTIPO NA PALAVRA DO RITUAL ───────────────
2026-09-07, pedido do usuário: "construção de torre! como podemos sinalizar
melhor o TIPO de torre que está sendo construída? eu vejo lá 'construindo'…
mas o quê? vamos usar nossos ícones padrões das docks de torres pra
sinalizar isso melhor — pra saber se eu quero interromper o adversário ou
não". A palavra "Construindo" ganha, LOGO ACIMA, o MESMO ícone
de arquétipo do dock esquerdo, da base da torre e do menu de contexto
(ProgressionCatalog.archetype_icon_path / tower_archetype_icons.tres) — um
alfabeto só. Vale pra torre REAL e pro BLEFE igual: os dois já dizem
"Construindo", e mostrar o tipo reivindicado sem dizer se é de verdade é o
próprio jogo do feint. Só aparece em ritual de CONSTRUIR/EVOLUIR com slot
conhecido — captura/profanação/hino não têm arquétipo.

Lado do ícone do arquétipo (px). 10 -> 16 em 2026-09-07 (usuário: "aumenta
esse ícone!!!"): é a informação que decide a jogada, então pesa mais que o
texto de propósito. Ele mora no extremo do bloco virado pro campo — herói ao
NORTE: acima da palavra; herói ao SUL: abaixo da barra de progresso (ver
MatchRenderer._draw_ritual_action_word).
```

<a id="show-ritual-action-word"></a>
## `show_ritual_action_word`

```
─────────────── SELO DE ESTADO DO RITUAL (constrói / evolui) ───────────────
2026-09-08, pedido do usuário: a palavra "Construindo"/"Evoluindo" que
piscava sobre o alvo sai de cena. `show_ritual_action_word` DESLIGA o texto
sem apagar o código (MatchRenderer._draw_ritual_action_word / _draw_action_word
continuam lá, dormentes — liga de volta pra testar). No lugar do texto entra
um selo — e no segundo passe do mesmo dia sobrou UM só: EVOLUIR (uma torre de
pedra ganhando um andar dourado). Construir não tem selo: é o caso comum, e a
ausência lê mais rápido que um martelo brigando com o ícone de arquétipo logo
acima. Ele fica
na MESMA pilha do ícone de arquétipo, um passo mais pra fora — e essa pilha
é ESPELHADA entre norte e sul (ver MatchRenderer._draw_ritual_action_word):
sul desce abaixo da barra, norte sobe "pra dentro". Vale pros dois lados e
pro blefe igual. Arte trocável aqui no Inspector (RitualStateGlyph lê estes
campos).
```

<a id="ritual-show-level-pair"></a>
## `ritual_show_level_pair`

```
O PAR "1 -> 2" na torre que está evoluindo (ver ritual_level_pair.gd),
2026-09-08. Desligado, a pilha volta a mostrar só a seta, sem os dois
números — o comportamento de antes deste pedido.

O par existe porque a fileira de nível do PÉ da torre deixou de ser
permanente no mesmo dia (identity_always), e evoluir é justamente quando o
número importa. Dentro da pilha ele diz mais que a fileira dizia: não "está
no 1", e sim "vai do 1 pro 2", com a seta pulsando pro número de cima.
```

<a id="ritual-state-bob-amplitude"></a>
## `ritual_state_bob_amplitude`

```
Balanço do selo: ele sobe e desce sozinho, num vai-e-vem senoidal. É o que
dá o verbo — seta parada é decoração, seta subindo é "ganhando nível".
`amplitude` é o quanto ele anda pra cada lado (px); `period`, o tempo de um
ciclo inteiro (s). Amplitude 0 congela o selo.
```

<a id="ritual-upgrade-arrow-pulse"></a>
## `ritual_upgrade_arrow_max_scale` / `ritual_upgrade_arrow_pulse_hz` / `ritual_upgrade_arrow_pulse_scale` / `ritual_upgrade_arrow_min_intensity` / `ritual_upgrade_arrow_peak_intensity` / `ritual_upgrade_arrow_late_threshold` / `ritual_upgrade_arrow_late_pulse_hz` / `ritual_upgrade_arrow_late_min_intensity` / `ritual_upgrade_arrow_late_flash_alpha`

```
A seta do par de evolução cresce com o progresso até max_scale (1,5 = 50% a
mais) e pulsa na frequência pulse_hz. O tamanho extra do pulso é limitado por
pulse_scale. O pisca usa a intensidade RGB/I da modulação, sem pulsar alpha;
min_intensity define o ponto mais escuro. peak_intensity é escrito direto na
cor como intensidade >1, sem depender do toggle de HDR 2D. Acima de
late_threshold (0,7), a
frequência sobe até late_pulse_hz, o vale desce até late_min_intensity e
late_flash_alpha controla um clarão sobre a seta — assim a leitura continua
forte no celular mesmo em LDR.
```
