# Notas de `scripts/ui/loading/boot_loading.gd` (scenes/ui/BootLoading.tscn)

<a id="cabecalho"></a>
## `cabecalho`

```
A ABERTURA DO JOGO (2026-09-12, pedido do usuário: "dá pra tirar a tela de
load da Godot inicial e a gente aproveitar essa? colocando somente o texto
TOWER FEINT na fonte do jogo, o CARREGANDO e a barra").

É a primeira cena do projeto (project.godot, run/main_scene). O boot splash
do MOTOR não some sozinho e não dá pra melhorar: é imagem parada, não roda
script, não tem barra. Então ele foi APAGADO —
`boot_splash/show_image=false` e `boot_splash/bg_color` no mesmo roxo quase
preto do fundo desta tela, pra não haver corte de cor entre o que a janela
mostra antes e o que esta cena desenha depois.

A tela reusa o LoadingPanel da tela de loading da partida em modo `brand`:
o nome do jogo em duas cores, CARREGANDO e UMA barra — sem o rótulo "JOGO",
que com uma barra só não separa nada. A abertura também mostra o fundo
compartilhado do menu e os seis emblemas de faixa sob o nome do jogo. Esses
arquivos fazem parte de `_opening_paths()`, então entram no carregamento
paralelo que acontece enquanto a barra está visível.

A BARRA É DE VERDADE: `ResourceLoader.load_threaded_request` carrega o
Title.tscn em segundo plano e `load_threaded_get_status` devolve o progresso,
que vira o comprimento da barra (mapeado em 0.08..0.95 — o resto é o respiro
do fim, pra ela não encostar em 1.0 antes de a cena estar pronta). Se o
carregamento em thread não estiver disponível (build web sem thread, por
exemplo), a função devolve null e a tela abre o título pelo
change_scene_to_file de sempre.

`boot_min_seconds` (1.4s) existe porque o título carrega rápido no PC: sem
ele a marca aparecia e sumia no mesmo piscar, que é justamente o que esta
tela veio evitar.
```
