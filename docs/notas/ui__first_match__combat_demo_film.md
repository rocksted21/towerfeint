# ui/first_match/combat_demo_film.gd

## cabecalho

A **janelinha do filminho** (2026-09-09). Pedido do usuário: *"o que seria legal
mesmo era pegar essa tropa, fazer um mini filminho em câmera rápida andando até
o núcleo e pontuando — aí sim ela iria entender"*, e logo depois *"nem precisa
ser a própria tropa dela, um filminho básico que serve pra qualquer um"*.

Roda em laço durante a etapa `"spawn"` da aula do combate (mundo parado). É um
FILME, não simulação: nada olha pra `game.troops` nem mexe em regra.

**Atores = as cenas de verdade do jogo** (`Esqueleto.tscn` + `NucleoP1/P2`),
instanciadas como filhas do Control e com a física arrancada
(`_strip_physics`) — o HitBox do núcleo é do jogo (ver `core_hitbox.gd`) e a
cópia da janelinha não pode responder a nada.

**Roteiro do laço** (`film_*_seconds`): marcha → pancadas (a barra do núcleo cai
em degraus, um por pancada) → o núcleo apaga e o carimbo `ASSIM VOCÊ VENCE`
sobe → recomeça.

**Ordem de desenho importa:** o filminho escurece a tela inteira
(`film_dim_alpha`), então ele é o PRIMEIRO filho da CanvasLayer da guia — senão
o véu apagaria a placa que está explicando a cena. E dentro do `_draw` a
moldura vem antes da tela preta: o contrário deixava o miolo azulado do halo
por cima e o campo aparecia through.

**Viewport é 960×540** (não a resolução da janela): os tamanhos em px do tuning
são nessa escala.

Bancada: `tools/CoachShot.tscn` (`etapa=spawn|watch|gold|auto`).
