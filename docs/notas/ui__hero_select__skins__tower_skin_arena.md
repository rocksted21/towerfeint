# Notas de `scripts/ui/hero_select/skins/tower_skin_arena.gd`

Texto completo dos comentários que o `.gd` só aponta (`## ver ...#ancora`).

<a id="cabecalho"></a>
## `cabecalho`

```
A vitrine de skin de torre (2026-09-19). Um SubViewport com stretch_shrink 2
(o zoom da partida, CAMERA_ZOOM_CLASSIC) e um Node2D "Mundo" com y-sort:
  · a TORRE é a cena da partida (TowerScenes.scene_for) com a skin aplicada
    pelo mesmo TowerLevelArt.apply_skin/ensure_skin_level/ensure_level de
    tower_nodes.gd, e o contorno azul (TowerOutline) — se aparece diferente
    aqui e em campo, o bug é da partida, não da vitrine;
  · a TROPA é a cena de corpo de TroopArt (orc_grunt/zombie por herói, ver
    TowerSkinArenaRig), colisão zerada, andando da direita pra esquerda com
    walk_side_lvl1, parando dentro do alcance e levando hurt/death;
  · o TIRO segue a partida: OrcBruteSwing.play_attack com o tuning do herói
    (ou o da skin, TowerSkinCatalog `tuning`), anim_for_target vira a arte
    pro alvo, await_contact segura o projétil até o quadro de contato; o
    projétil nasce no marcador (Tiro1/Shield), é o `get_projectile_scene`
    da torre (a skin já trocou os caminhos), e voa com as funções ESTÁTICAS
    de TowerProjectileFlight (estilo por cena, arco/serpenteio) ou reto
    girando com o estouro do escudo (o Bastião do Orc, TowerSupport). Na
    chegada, play_impact() do projétil (o splat do Slime) ou o desbotar.
  · a Infernal não tem projétil: é o "AtaqueProprio".strike() da cena
    (demon_tail_leash.gd). O estouro de brasa dele procurava
    `tree.current_scene` — o menu, em outro mundo — e passou a procurar um
    ancestral com meta "fx_host" (a vitrine).

Por que RECONSTRUIR a cada troca (skin/nível): TowerLevelArt assume que o
nível só sobe (não existe downgrade na partida); a vitrine desce. Uma
torre + uma tropa são baratas.

Por que SUMIR quando a janela fecha (visibility_changed -> _clear): nada
roda nem desenha com a janela fechada; o SubViewport só atualiza com o pai
visível (UPDATE_WHEN_PARENT_VISIBLE).

Sem som de propósito: um tiro a cada ~2s por cima da música do menu
cansaria. Se quiser, AudioManager.play_tower_shot/play_tower_impact com o
`tower_audio_id` da cena é o gancho.

`_serial`: toda torre construída ganha um número; o disparo/impacto
agendado de uma torre já trocada chega com número velho e é ignorado.
```
