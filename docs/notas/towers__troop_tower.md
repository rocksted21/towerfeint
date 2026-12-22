# Notas de `scripts/towers/troop_tower.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-10-02. Pedido dele: "consegue fazer as torres pra mim usando o que nós temos
de CraftPix?" — nada de PixelLab. Prévia mostrada na grade de 32 ao lado do
campanário e aprovada ("pode fazer").

Cada torre = TROPA CraftPix da Natureza + PEÇA dos packs Glade/Swamp. Os níveis
1/2/3 do pack da tropa viram os níveis da torre (Plant1/2/3 etc.), então a arte
já vem com parada e ataque nas 4 direções.

| slot | tropa | peça (atrás/embaixo) | golpe | projétil |
|---|---|---|---|---|
| BASE (melee_base) | Planta Predadora | toco (Swamp) | semente no mais perto | `Projectile_Natureza_Semente` |
| ELITE (melee_especial) | Lagartomem | ídolo de madeira (Glade) | salva cheia em leque (EliteVolley + EliteFanCadence, igual Confessionário) | `Projectile_Natureza_Folha` |
| ALCANCE | Cogumelo | cogumelão do pântano (Swamp) | esporo na maior ameaça | `Projectile_Natureza_Esporo` |
| ESPECIAL | Ent | toco → árvore → árvore-rosto (Swamp) | uma raiz em cada inimigo no alcance | `Projectile_Natureza_Raiz` |

Módulo genérico desde 2026-10-02 (era `natureza_tower.gd`): `TowerSystem.troop_towers`
mapeia herói -> TroopTower com os 4 tunings; `tower_combat.gd` despacha sem `if hero ==`.

Antes disto a BASE e a ELITE da Natureza caíam no `_tower_support_fire`
genérico e só davam buff em aliado — nunca batiam.

- Montador: lib `tools/torre_craftpix.py` + config `tools/monta_torres_natureza.py` (rodar de `new-game-project/`;
  `--previa <png>` desenha a folha com as posições escritas na cena). Lê os packs
  em `~/Projetos Rocksted/Baixados/Craftpix` (Glade solto, Swamp no zip).
  REESCREVE as 4 cenas `Torre_Natureza_*.tscn` — mexer nelas no editor e rodar o
  montador de novo perde o trabalho.
- Folhas da tropa: linha 0 sul (`attack`), 1 norte (`attack_up`), 2 olha pra
  esquerda (`attack_left`), 3 olha pra direita (`attack_right`). Nada espelhado.
- Golpe no quadro 4 (o do risco branco do pack). Tuning por torre em
  `tuning/natureza_{planta,lagartomem,cogumelo,ent}_tuning.tres`.
- Exceção ao §8.5 do GAMEDESIGN_torres: os quadros são os do pack (parada 4 a
  8 fps, ataque 7–8 a 12 fps), não 9/9.
- ESPECIAL N3: a árvore-rosto tem 112 px; cortei a ponta dos galhos (84) e o Ent
  fica na frente — total 97 px nos 96 da área.
- Projéteis: 4 quadros 16×16 desenhados no próprio montador (provisórios).
- Backup do antes: `../backups/natureza-torres-2026-10-02/`. Nada rodado no Godot.

<a id="reino-humano"></a>
## Reino Humano (2026-10-02)

Config `tools/monta_torres_reino_humano.py`, peças da arena de treino
(`tilesets/mapas/training-arena-tileset-for-rpg-games/Tiled_files/Objects.png`).
A tropa da torre é a MESMA do roster (lição da Natureza, ver abaixo):
BASE Espadachim I-III (boneco/flâmula/armeiro de escudos, contato 4), ELITE
Espadachim IV-VI (flâmula/armaduras/estandarte, contato 3), ALCANCE Rato I-III
(sacos/caixotes/suprimentos, contato 5), ESPECIAL Espadachim VII-IX (armeiro de
machados/tenda de tiro/tenda do torneio, contato 3). Projéteis Adaga, Corte,
Pedra, CorteReal. Espadachim: linha 0 sul, 1 esquerda, 2 direita, 3 norte.

O pack 7-9 tem `lvlN_attack_with_shadow.png` VAZIO; a arte é `attack_normal`.
`scenes/Tropas/Swordsman7a9/Swordsman7a9.tscn` apontava pro vazio (a tropa
atacava invisível) — trocado no mesmo dia.

<a id="roster-natureza"></a>
## Pendente: roster da Natureza não bate com a arte

Cada torre solta a tropa do slot dela (`TowerState._tower_troop_type`). Na
Natureza: BASE mostra Planta e solta Ent; ALCANCE mostra Cogumelo e solta
Planta; ESPECIAL mostra Ent e solta Cogumelo. Proposta (sem resposta dele):
`MatchConfig.HERO_ROSTERS.natureza` = base plant / alcance mushroom / especial
ent, com os números de cada slot indo junto em `troop_registry.gd`.
