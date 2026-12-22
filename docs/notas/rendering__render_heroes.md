# Notas de `scripts/rendering/render_heroes.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
render_heroes.gd — camada do HERÓI (quebra de match_renderer.gd,
2026-09-09). O herói inteiro: sprite por direção/estado (parado, andando,
atacando, dançando o HINO), o quadro do contato do golpe, os selos de buff
e as falas que saem da cabeça dele.
```

<a id="hero-attack-impact-frame"></a>
## `_hero_attack_impact_frame`

```
Índice de frame (base 0) do golpe do herói num dado andamento da preparação:
corre do primeiro frame até o frame de impacto (game.HERO_ATTACK_IMPACT_FRAMES)
e para lá. Com progresso 1 devolve sempre o frame do acerto — é ele que fica
congelado enquanto a barra estilhaça.
```

<a id="impact-index"></a>
## `impact_index`

```
QUAL é o quadro do contato mora em HeroSwingClock desde 2026-09-07 (uma
fonte só: o ultimate, o INTERROMPER e esta função liam a mesma tabela por
três caminhos parecidos). Sem número anotado ele cai no PADRÃO DA CASA —
3/4 da folha (ImpactFrames.HERO_ATTACK_IMPACT_RATIO). Era "o meio da
animação", e com o gesto dividido em preparação/contato/recuperação o meio
cai no fim da preparação (herói congelava com a arma ainda subindo).
```

<a id="bloco-4"></a>
## `bloco-4`

```
INVESTIDA DO INTERROMPER (scripts/rituals/interrupt_dash.gd): com o mundo
congelado, o herói risca o mapa até o alvo deixando clones. Sai fora de
todo o resto desta função — ali ele não está andando nem castando e o
game.animation_clock está parado.
```

<a id="celebrating"></a>
## `celebrating`

```
COMEMORAÇÃO DE CONQUISTA DE EVENTO (scripts/events/event_grab.gd): o herói
fica na célula do evento DANÇANDO com o prêmio na cabeça até o fim da
virada — sem congelamento (2026-09-07). O ciclo corre por relógio de
parede porque a fase de decisão congela o game.animation_clock.
```

<a id="dancing"></a>
## `dancing`

```
EMOTE DO HINO (scripts/heroes/hero_anthem_system.gd): herói chegou na célula
do evento e está cantando — troca a pose de "cast virado pro alvo" por
DANÇA encarando a tela. O mundo está RODANDO (diferente do EventGrab), o
ciclo corre pelo game.animation_clock normal.
```

<a id="character-type"></a>
## `character_type`

```
ATORDOADO POR MORDER BLEFE (scripts/match/hero_stun.gd): pose parada com
estrelinha na cabeça, encarando a tela, a virada inteira. Vence walk e
cast pelo mesmo motivo que vence lá no _update_hero_animation_modes — o
herói castigado não está fazendo nada.
```

<a id="stun-pose"></a>
## `stun_pose`

```
A pose de atordoado é uma EMENDA (queda de death + laço de stun) e o
quadro é escolhido na mão, por relógio de PAREDE: a fase de decisão
congela o game.animation_clock e sem isto o herói ficaria uma foto com as
estrelas paradas no ar. A conta mora em HeroStun.pose.
```

<a id="bloco-9"></a>
## `bloco-9`

```
Quem comemora encara A TELA — obrigatoriamente.

A primeira versão virava ele pro caído, o que soava melhor e SUMIA COM O
HERÓI (achado rodando o jogo em 2026-09-07; o usuário: "na animação de
vitória ele fica atrás do chão, abaixo do chão"). O sheet de "victory" é
de UMA direção só (ver hero_avatar_art.gd e _SINGLE_DIR_ANIMS no
conversor): as linhas de norte e de lado estão VAZIAS de propósito,
porque a pose nasceu pra tela de fim de partida. Virar o herói pro lado
ou pra cima escolhia uma dessas linhas e desenhava nada — um herói
invisível, que é exatamente como "sumiu atrás do chão" se parece.

Quem diz de quem é a piada passa a ser o flip_h logo abaixo (o corpo se
inclina pro lado do caído), que funciona dentro da linha sul.
```

<a id="flip-h"></a>
## `flip_h`

```
flip_h decide qual lado o sprite "side" olha (só importa quando facing ==
"side"; o asset base olha pra ESQUERDA sem flip). Sai do sinal real do
vetor até o alvo — `team == "blue"` fixo quebrava quando o herói ficava do
lado "errado" do alvo (adjacente à direita de uma torre, castando pra
esquerda). Só cai no fallback por time quando não há alvo/direção (parado).
```

<a id="windup"></a>
## `windup`

```
O GOLPE do INTERROMPER (game.CANCEL_WINDUP_SECONDS): quem cancelou vira pro
alvo e executa o ataque enquanto a barra inimiga treme. O frame é escolhido
na mão: o mundo está congelado, o game.animation_clock não anda, e sem o
override o herói ficaria travado num quadro só.
```

<a id="bloco-12"></a>
## `bloco-12`

```
ULTIMATE: o quadro do golpe é decidido pelo MOTOR (ver
HeroUltimateSystem.swing_pose_frame), não pelo relógio de animação. O laço
solto de antes deslizava por cima da cadência dos golpes — 9 quadros a 12
fps dão 0,75s, o golpe do Gorlas vem a cada 0,689s — e o estouro caía ora
antes ora depois do machado (2026-09-07, relato do usuário: "o herói bate e
o efeito de ultimate vem depois"). Agora o efeito sai no quadro do contato
(impact_frames.gd) e o desenho segue esse mesmo relógio.
```

<a id="ultimate-offset"></a>
## `ultimate_offset`

```
ULTIMATE: durante o golpe o herói CRESCE e se move em pixel dentro da
célula (hero_ultimate_system.hero_draw_scale/hero_draw_offset). O desenho é
centrado, então crescer afundaria os pés no chão: o meio-quadro a mais é
devolvido em Y.
```

<a id="bloco-14"></a>
## `bloco-14`

```
RASTRO do ultimate (hero_ultimate_echo.gd): cópias congeladas deste mesmo
quadro apagando pra trás. Nasce daqui porque é AQUI que os números exatos
do quadro existem (textura, frame, tamanho, flip). O nó entra na árvore
adiado, nunca no meio do desenho.
```

<a id="hero-buff-icon-order"></a>
## `HERO_BUFF_ICON_ORDER`

```
Ícone da célula de atributo carregada acima do herói (game.hero_buff) —
"forca"/"defesa"/"velocidade" batem com as chaves de game.BUFF_ICON_TEXTURES.
Sem stack, sem moldura: é só presença. Ordem fixa de desenho (força/defesa/
velocidade) pra não pipocar de lugar quando uma célula é roubada.
```

<a id="hero-windup"></a>
## `_hero_windup`

```
O herói deste time está no meio do golpe de um INTERROMPER? Devolve o
andamento (0..1) e o alvo, pra _draw_hero trocar a pose. Vazio se não. A pose
dura mais que a preparação: o ataque termina no impacto (progresso 1 em
game.CANCEL_WINDUP_SECONDS) e o último quadro FICA SEGURADO enquanto a barra
estilhaça.
```

<a id="draw-hero-taunts"></a>
## `_draw_hero_taunts`

```
Fala provocativa em cima da cabeça de um herói, letra por letra dançando —
generalização do "K K K K K" pra qualquer frase (game.hero_taunts). Segue o
herói onde ele estiver AGORA, não a célula de quando a fala nasceu (ela dura
quase 2s e o jogo não congela aqui).
```
