# Notas de `scripts/rendering/core_gate_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
core_gate_tuning.gd — os números do NÚCLEO desenhado no tabuleiro (ver
core_gate.gd), num Resource editável pelo Inspector: regra do projeto, valor
de tuning vira .tres e não const espalhada pelo script. Instância padrão em
res://tuning/core_gate_tuning.tres.

─── DE ONDE ISSO VEIO (2026-09-06) ───
Um jogador novo fez o tutorial, jogou uma partida inteira construindo torres
e só descobriu NO FIM que o objetivo era a tropa dele chegar do outro lado.
O texto do tutorial tem culpa (ele nunca diz o objetivo), mas a causa maior
era que o objetivo não existia na tela: os núcleos tinham saído do mundo em
2026-09-01 porque moravam em x = -24 / 376, atrás dos docks laterais.

─── POR QUE UM SÓ, E NÃO UMA MURALHA ───
A primeira tentativa (mesma data, algumas horas antes) foi uma muralha
ocupando as 4 fileiras do campo, pra tropa nenhuma passar ao lado. Ficou
errada, e o usuário matou na hora: "empilhar isso fica sem sentido e feio,
não fica com cara de objetivo — objetivo seria se fosse apenas 1". Ele está
certo. Objetivo é UMA coisa; quatro cópias enfileiradas são uma parede, e
parede não se ataca, se atravessa.

Então o núcleo é um ponto só, no centro exato da faixa (game.CORE_POS_*, y =
112 = a divisa das fileiras 3 e 4), e quem se ajusta é a TROPA: nas últimas
células ela afunila pro centro e entra nele (ver
TroopMovement._core_funnel_offset). A rota estreitar até o objetivo é o que
todo tower defense faz — e é o que faz um ponto único ler como alvo.
```

<a id="scene-blue"></a>
## `scene_blue`

```
───────────────────────────── a arte ─────────────────────────────
As cenas do usuário. São as MESMAS que a faixa de virada usa como portal
(ComebackLaneSystem.PORTAL_SCENES) — de propósito: portal e núcleo são a
mesma ideia no jogo ("a boca por onde a tropa entra"), e duas artes
diferentes pra isso só ensinariam o jogador a não reconhecer nenhuma.
```

<a id="art-z-index"></a>
## `art_z_index`

```
z_index RELATIVO dentro da camada Y-ordenada das tropas, onde a arte mora
desde 2026-09-06 (ver CoreGate._art_host). Tem que ser 0, o mesmo dos corpos
de tropa: y-sort só ordena irmãos de mesmo z, e qualquer outro valor volta a
chumbar o núcleo na frente ou atrás de TODO mundo.
```

<a id="art-sort-bias"></a>
## `art_sort_bias`

```
A LINHA DE CORTE do y-sort, em pixels a partir do centro do núcleo. y-sort
compara o y do NÓ, e o nó do núcleo está no meio da arte — então, por
padrão, tropa abaixo do meio do prédio passa na frente. Positivo empurra a
linha pra baixo (mais tropa passa ATRÁS, o prédio "ganha" mais chão);
negativo, o contrário. Ajuste no Inspector olhando a tropa entrar.
```

<a id="core-radius"></a>
## `core_radius`

```
─────────────────────── o tamanho do núcleo ───────────────────────
Raio em pixels do "corpo" do núcleo. Não desenha nada sozinho: é a régua do
clarão e das lascas do golpe, e a altura de onde o "-N" sai voando.

Foi RING_RADIUS de um halo na cor do time desenhado no chão. O halo caiu no
dia em que nasceu (ver core_gate.gd); a régua ficou, porque o impacto
precisa saber de que tamanho é a coisa que levou a pancada.
```

<a id="bar-enabled"></a>
## `bar_enabled`

```
────────────────────────── a vida (a barra) ──────────────────────────
A vida VIVE NO NÚCLEO, não só no coração do dock: é o que faz o objetivo se
explicar sozinho — o jogador bate o olho nos dois lados e sabe quem está
ganhando sem ler tutorial nenhum.

Era um NÚMERO escrito acima da arte e ficou jogado: algarismo solto, sem
dono do espaço, disputando o mesmo pedaço de tela com o "-N" do golpe. Virou
barra em 2026-09-06 — forma se compara de relance, número exige ler os dois
e subtrair. O desenho está em scripts/rendering/core_health_bar.gd.
```

<a id="bar-width"></a>
## `bar_width`

```
56 = a LARGURA DA DOCK em mundo (112px de tela / zoom 2). Pedido do usuário
2026-09-06, junto com a centralização do núcleo: "deixar a barra de vida do
núcleo do mesmo tamanho/largura do dock". Com a barra exatamente da largura
da coluna, o bloco de cima, a barra e o bloco de baixo formam uma silhueta
vertical contínua — é isso que faz o núcleo ler como PARTE da dock em vez de
uma peça solta pousada no vão. Era 44.

2026-09-06 (2ª passada, print do usuário): "a barra de life do núcleo diminua
um pouco uns 4 pixels e tire ela do cantinho que está colada no fim da tela".
Ele está certo e a conta explica: 56 de mundo = 112 de TELA = a largura exata
da coluna da dock, que vai de x=0 a x=112 — ou seja, a barra encostava
literalmente no pixel 0 da tela, sem nenhuma folga do lado de fora. Casar com
a largura da dock era o objetivo, mas "casar" virou "grudar".

52 tira 4 de mundo (8 de tela): sobram 4 pixels de tela de cada lado. A
silhueta vertical bloco/barra/bloco continua lendo como uma peça só — só que
agora a barra tem margem, em vez de ser cortada pela borda do aparelho.
```

<a id="bar-offset"></a>
## `bar_offset`

```
ABAIXO da arte, no pé do núcleo. Ficava acima (-28) e brigava por espaço com
a barra de vida da tropa que estava batendo nele — duas barras empilhadas,
nenhuma das duas legível (print do usuário, 2026-09-06). Embaixo ela vira
pedestal: espaço que é só dela, e a leitura "prédio com vida" que toda base
de tower defense usa. O alto do núcleo fica livre pro "-N" do golpe.

2026-09-08: era +26 — quase encostando na moldura de baixo do vão (que
termina em y=121 de mundo, ver CORE_POS_BLUE). Subiu pra +10, COLADA no pé
da arte, porque a plaquinha de ouro/cargas veio morar embaixo dela (ver
core_status_pip.gd) e os 5px que sobravam não davam pra nada. Pedido do
usuário, nesta ordem: "jogar essa placa pro vão do núcleo, abaixo da barra
de life (tendo que subir a barra pra ela ficar mais grudada ao núcleo)".
Mexeu aqui, olhe pip_offset_y junto: os dois dividem os mesmos 61px.
```

<a id="pip-enabled"></a>
## `pip_enabled`

```
─────────────── a plaquinha de ouro/cargas (2026-09-08) ───────────────
O OURO e as CARGAS DE INTERROMPER do time, logo abaixo da barra de vida —
a caixa que vivia em cima da cabeça do herói e tapava tropa, torre e
projétil (ver o cabeçalho de scripts/rendering/core_status_pip.gd, que
desenha, e HeroNameplateTuning.status_pip_at_core, que é a chave que
escolhe entre os dois endereços).

A LARGURA não está aqui de propósito: é `bar_width`, a da barra. "Deixe a
barra de life e a plaquinha simétricas uma a outra" — duas caixas de
larguras diferentes empilhadas no vão leriam como duas peças soltas.
```

<a id="pip-gold-size"></a>
## `pip_gold_size`

```
Corpo do número de ouro. Era 9 na cabeça do herói e ficou MAIOR aqui —
pedido do usuário no mesmo dia ("aumentar mais a fonte do número do gold"),
possível porque a moedinha que antecedia o número saiu: o ícone dizia "isto
é ouro" quando a plaquinha pousava em qualquer chão, e no vão da dock o
contexto já diz isso sozinho.
```

<a id="pip-charge-size"></a>
## `pip_charge_size`

```
TETO do selo de carga — ele encolhe sozinho até pip_charge_size_min pra
fileira caber na largura da barra (ver CoreStatusPip._charge_size). O vão
não perdoa: qualquer coisa mais larga que a coluna da dock sai por cima do
tabuleiro.
```

<a id="hit-side-offset"></a>
## `hit_side_offset`

```
DESLOCAMENTO LATERAL do "-N", em pixels de mundo, sempre PRA DENTRO DO
CAMPO (direita no azul, esquerda no vermelho).

Antes ele subia direto de cima do núcleo, e isso funcionava enquanto o
núcleo morava no tabuleiro. Desde 2026-09-06 ele mora no VÃO DA DOCK (ver
CORE_POS_BLUE em arcane_feint_match.gd) — e o que fica acima do vão é o
bloco de botões, que é HUD e desenha por cima de qualquer coisa do mundo.
Resultado: o número subia direto pra trás do painel e SUMIA. Ele é a
informação mais importante do quadro em que acontece; não pode ser a única
coisa da tela escondida por uma moldura.

46 é o mínimo com folga pra a palavra inteira cair fora da coluna da dock
(a coluna tem 56 de mundo, o número nasce a 36 do centro dela e tem uns 15
de meia-largura). Ele continua SUBINDO — só que ao lado, sobre o tabuleiro,
onde nada tapa.
```

## core-raise-17

2026-09-29 (tarde): `core_raise` 25 → 17 no .tres — ele pediu os núcleos 8 px pra
baixo (a placa VIDA 30/30 desce junto, ela segue o núcleo), pra caber a faixa dos
cantos de cima (engrenagem+virada e 2x).
