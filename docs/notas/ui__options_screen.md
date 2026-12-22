# Notas de `scripts/ui/options_screen.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Painel de opções instanciado por cima da cena atual (ver settings_button.gd) —
por isso é um CanvasLayer solto, não uma cena trocada com change_scene_to_file:
assim "REINICIAR" recarrega a partida sem perder este overlay no meio do
caminho, e "FECHAR" só remove o painel e devolve o jogo exatamente onde
estava.
```

<a id="desenho"></a>
## desenho (2026-09-09)

```
A JANELA FOI REFEITA no padrão UIKit, em PÁGINAS (pedido do usuário:
"de uma boa repaginada nela... se inspire na tela de builds"). O desenho
saiu deste arquivo e mora em scripts/ui/options/options_layout.gd; a cena
Options.tscn virou casca (CanvasLayer + script).

Por que páginas e não uma lista só: as 11 linhas antigas empilhadas em
fonte 13 num painel de 320px violavam a REGRA ZERO (é jogo de celular).
Agora o menu tem 4 blocos de 64px (SOM / TELA / VIDA / DEBUG), cada um
abre a sua sub-tela com 2-4 linhas em fonte 22 e volta pelo "← VOLTAR".

ILUMINAÇÃO NOTURNA saiu de vez: "nosso jogo agora é obrigado a ter luzes".
LightingManager.is_enabled() agora responde sempre true e a preferência
gravada (user://lighting_settings.cfg) é ignorada.

O SOM geral (mute do bus Master, ver MusicManager.set_sound_enabled) mudou
de lugar, não de função: virou a última linha da página SOM.
```

<a id="tinta"></a>
## tinta do ícone (2026-09-09)

```
O shader de tinta do kit (UIKit.tint_material / shaders/neon_tint.gdshader)
NÃO pinta nesta janela. Medido: o material está no nó, com tint/lift/strength
certos e o nó dentro da árvore — e a arte continua saindo no VERMELHO cru do
pack. Reatribuir o material depois (no _ready, e até um quadro depois) não
resolve; atribuir uma cor DIFERENTE de fora, em runtime, resolve. Não foi
achada a causa.

Solução adotada: OptionIcon.tinted() troca a cor NA IMAGEM (luminância vira
rampa, cor vem do uniform), com cache. Serve também pro polegar do slider,
que é `add_theme_icon_override` e nem aceita material.

Não mexer no UIKit por causa disto: o kit é usado por outras telas e não foi
pedido.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Enquanto o painel de opções está aberto o jogo inteiro congela (pedido do
usuário 2026-08-29). process_mode ALWAYS pra este overlay continuar
recebendo clique/slider com a árvore pausada; get_tree().paused = false é
devolvido em _exit_tree, cobrindo TODO caminho de fechamento (botão FECHAR,
ESC de novo via menu_hotkey, REINICIAR, VOLTAR).
```

<a id="bloco-4"></a>
## `bloco-4`

```
HOST online (achado 2026-09-03, investigação de "cliente pausado nunca
destravou"): get_tree().paused = true pararia a árvore INTEIRA, inclusive
o _process() da partida que chama net_match.host_stream() — o host ficaria
mudo por completo (nem manda mais retrato nenhum) enquanto está no PRÓPRIO
menu, pior que o caso já corrigido de "o OUTRO lado pausou" (ali o host
continua rodando _process, só pula a simulação — ver
online_paused_by_peer). Em vez de pausar a árvore, avisa a partida pra
cair no MESMO gate manual (ver arcane_feint_match.set_online_local_menu_open/
online_local_menu_open) — simulação para, host_stream continua.
Cliente e fora de online continuam com get_tree().paused de sempre: não
tem consequência de rede nenhuma nesses casos.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Congela o relógio de PAREDE da partida enquanto este menu está aberto —
senão os minutos parados aqui envelhecem a partida de uma vez ao fechar
(teto de tempo estoura, faixa de virada abre sozinha). Vale em TODO modo;
_exit_tree desfaz. Ver arcane_feint_match.set_match_paused / MatchPauseClock.
```

<a id="bloco-6"></a>
## `bloco-6`

```
PARTIDA ONLINE (2026-09-02): sem isto, a pausa só congela a TELA DESTE
lado — o outro (rodando em outra máquina/janela) não tem como saber
(relatado pelo usuário: "desincronia total", achou que tinha travado).
Ver NetManager.send_pause_state / net_match._on_peer_pause_changed.
Fora de partida online isto é sempre no-op (MatchConfig.online_active == false).
```

<a id="bloco-7"></a>
## `bloco-7`

```
REINICIAR bloqueado em partida ONLINE (pedido do usuário 2026-09-03,
depois de relatar torre fantasma + ultimate "usado" pro lado que não
clicou): get_tree().reload_current_scene() aqui embaixo é 100% LOCAL —
recarrega só a tela de quem clicou, sem avisar o outro lado nem
coordenar com NetManager/Fusion (que sobrevive à troca de cena, é
autoload). O outro lado ficava preso na partida antiga vendo a nova
(ou sozinho, se foi o cliente quem sumiu) — mesma classe de bug que a
PAUSA já teve antes de ganhar coordenação de verdade (ver
NetManager.send_pause_state). Decisão do usuário: em vez de construir
a coordenação agora (mútua ou autoritativa, ver NetEndgame/REVANCHE
pro padrão), bloquear o botão — VOLTAR (troca de cena de verdade, já
passa por _exit_tree/NetMatch.teardown) continua sendo o caminho pra
sair de uma partida online, com ou sem este botão.
```

<a id="on-back-pressed"></a>
## `_on_back_pressed`

```
VOLTAR (o botão "HERÓIS" do menu). Fora do online é o que sempre foi: sai da
partida pra tela de personagens. O rótulo deixou de ser "SAIR" em 2026-09-10
porque lia como fechar o jogo — o destino é o mesmo de sempre.

Dentro de uma partida ONLINE isto virou DESISTIR (pedido do usuário
2026-09-04, ver scripts/net/net_surrender.gd): trocar de cena aqui deixava
o outro jogador sozinho num tabuleiro que continuava andando, sem tela de
fim nem aviso nenhum, e ainda derrubava a sala no caminho
(arcane_feint_match._exit_tree) — era daí que vinha a tela de ONLINE toda
cinza, sem conseguir hospedar de novo. Agora quem aperta perde a partida:
os DOIS veem a mesma tela de fim, o herói do vencedor dança, e o fluxo
normal de pós-partida leva os dois pra seleção de personagem sem a sala
nunca cair (ver net_endgame.gd / hero_select_online_sync.gd).

Só fecha o menu — a troca de cena quem faz é a tela de fim de partida.
```

<a id="set-match-paused"></a>
## `_set_match_paused`

```
Avisa a partida (se for este menu aberto DENTRO de uma partida) pra
congelar/soltar o relógio de parede dela. Fora de partida (menu de opções do
título) a cena atual não tem o método e isto é no-op — mesmo padrão
duck-typed de set_online_local_menu_open acima.
```

<a id="repaginada-2026-09-12"></a>
## repaginada de 2026-09-12

```
Três mudanças pedidas de uma vez pelo usuário:

1. CELULAR FRACO. Chave nova no menu raiz, ao lado da TELA CHEIA. Liga
   Engine.max_fps = 30 (DisplaySettings.set_low_fps): desenha um quadro e
   pula o outro, sem tocar na física (60 ticks) nem na rede. Foi exatamente
   o que ele descreveu ("pular 1 frame entre um e outro pra sobrecarregar
   menos a CPU") — em Godot isso é o teto de fps, não um modo à parte.
   Não confundir com PerformanceGovernor, que é automático e mexe em
   partícula.

2. TIQUE no lugar do chip LIGADO/DESLIGADO. Toda OptionToggle passou a usar
   OptionTick (scripts/ui/options/option_tick.gd), um quadrado com um "V"
   DESENHADO em _draw() — não é o caractere ✓, que sai como tofu na
   PressStart2P. Além do pedido, isso devolveu 126px de largura por linha,
   que é o que deixou o rótulo virar pixel.

3. A JANELA INTEIRA NA FONTE DO JOGO. Rótulo de chave, rótulo/valor de
   slider, VOLTAR, X, REINICIAR e HERÓIS passaram pra PressStart2P (corpos
   caíram de 20-22 pra 14-18, porque a pixel é quadrada e mais larga por
   letra). Ficou de fora só a NOTA de rodapé das sub-telas, que é frase
   corrida. UIKit.pixel_pill_button nasceu aqui.

E o DEBUG SAIU DO JOGO EXPORTADO: OptionsPages.pages() tira o bloco quando
OS.is_debug_build() é false, e as chaves já vêm forçadas em desligado do
outro lado (MatchDebug._load, MemProbe._ready,
MatchConfig.set_debug_first_match_coached). Esconder só o botão não bastava:
o .cfg mora em user:// e viajaria ligado pro aparelho do jogador.
```

<a id="limpeza-2026-09-17"></a>
## limpeza de 2026-09-17

```
CELULAR FRACO saiu do menu raiz e virou a primeira linha da página VISUAL
(pedido: "coloque dentro de TELA... pra limpar um pouco o menu"). TELA CHEIA
continua no menu. E a janela passou a rolar com o dedo no celular:
TouchDragScroll (scripts/ui/options/touch_drag_scroll.gd), mesmo gesto do
loadout — o ScrollContainer desta versão não tem drag_to_scroll.
```

<a id="online-nao-pausa"></a>
## `online-nao-pausa`

2026-10-13, pedido do usuário: "agora nosso jogo só funciona no multiplayer.. o pause
não pode pausar nada.. só vai entrar no menu normal mas sem pausar". Online, o menu
de opções NÃO chama mais `get_tree().paused`, nem `set_online_local_menu_open` (gate
do host), nem `set_match_paused` (relógio de parede), nem `NetManager.send_pause_state`
(faixa "O OUTRO JOGADOR PAUSOU"). A partida segue dos dois lados com o menu aberto.
Fora do online continua congelando como antes. `bloco-4` e `bloco-6` ficaram como
histórico; o caminho de pausa do peer (`_on_peer_pause_changed`) segue no código,
só não é mais disparado pelo menu.
