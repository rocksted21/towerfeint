# Notas de `scripts/troops/orc_carried_weapons.gd`

<a id="cabecalho"></a>
## `cabecalho`

`OrcCarriedWeapons` mantém a espada da Elite do Orc presa ao visual da tropa.
Há sempre no máximo uma espada. O nível aplicado pela torre escolhe uma das
cenas `WeaponBuffEffect1/2/3`; trocar de nível substitui a aparência no mesmo
pivô. A espada e o bônus ficam com a tropa mesmo depois que ela sai do alcance.

O nó também prepara uma pequena antecipação junto do início da animação normal
e faz a espada chegar à pose de impacto no instante em que o combate aplica o
dano. A cena de impacto é visual; o único dano vem do golpe normal da tropa.

<a id="max-carried"></a>
## Uma espada por tropa

`count()` devolve 0 ou 1. `is_full()` permanece por compatibilidade com os
chamadores antigos, mas torre nenhuma acumula várias espadas na mesma tropa.

<a id="add-weapon"></a>
## `add_weapon` / `equip_weapon`

`equip_weapon(scene, source_cell, weapon_level)` equipa ou atualiza a espada e
guarda nível/origem no nó visual. `add_weapon` é o caminho da rede: deduz o
nível a partir da cena recebida e chama `equip_weapon`. Se a cena não mudou,
atualiza os metadados sem criar outra arma.

<a id="prepare-attack"></a>
## `prepare_attack` e `land_attack`

`prepare_attack` recua a espada e faz uma estocada longa para a frente, chegando
à pose de contato no frame do golpe normal. `land_attack` confirma essa pose no
mesmo passo em que o resolvedor aplica o dano e inicia a recuperação. Se o
ataque não conectar, a espada retorna sozinha após uma breve pausa.

<a id="scene-paths"></a>
## `scene_paths`

Devolve uma lista com zero ou um caminho. `TroopWeaponRackNet.publish` converte
esse caminho para o índice fixo em `effect_scenes.gd`; clientes usam o retrato
para exibir a mesma espada e atualização de nível.

<a id="drop-top-visually"></a>
## `drop_top_visually`

Só é usado para reconciliar um estado de rede vazio. Ataques nunca chamam essa
função e nunca removem a espada.

<a id="drop-all-visually"></a>
## `drop_all_visually`

Limpa o visual quando o retrato recebido diz que a tropa não está mais armada.

<a id="weapon-visual-center"></a>
## `_weapon_visual_center`

Centraliza o pivô a partir do retângulo de tiles realmente usado no
`TileMapLayer`. Para uma cena futura com `Sprite2D`, usa a posição do sprite.
