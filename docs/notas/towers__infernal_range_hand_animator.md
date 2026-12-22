# Mãos animadas — Torre Infernal de Alcance

## cabeçalho

As animações `idle` e `attack` do PixelLab foram importadas como `SpriteFrames` para cada nível. As duas mãos usam a vista sul espelhada; o idle toca em loop e o ataque volta ao idle ao terminar. `_infernal_imp_fire` dispara o ataque antes da cena existente `InfernalHandCharge`, que continua cuidando das brasas que convergem e do fogo lançado ao alvo.

Os níveis 2 e 3 são cenas separadas (`Torre_Infernal_Alcance_Nivel2/3.tscn`) carregadas por `TowerLevelArt`. Cada cena conserva os marcadores `MaoEsquerda` e `Mao Direita`, filhos de `esquerda` e `Direita`. `_infernal_shot_origin` precisa buscar esses caminhos aninhados; se cair no centro da torre para ambos, a distância entre as mãos zera e o jogo pula tanto a animação de ataque quanto o efeito de carga.

## sincronia com o sopro (2026-09-16)

Antes deste dia a animação `attack` e o sopro corriam em dois relógios
independentes: `play_attack()` tocava os 9 frames a 20 fps (0,45 s) enquanto o
`create_timer(charge_delay)` de `_infernal_imp_fire` soltava o fogo em 0,16 s
(`converge_duration` 0,10 + `flash_to_breath_delay` 0,06). O fogo saía no frame
3 de 9 e a mão continuava se mexendo 0,29 s depois do tiro já ter acontecido.

Agora `play_attack()` recebe o `charge_delay` e calcula
`speed_scale = hand_release_frame / (fps × charge_delay)`, de modo que o frame
de soltura caia exatamente no instante em que o sopro nasce. Mexer no tuning da
carga reajusta a mão sozinho — não existe número duplicado.

`hand_release_frame` (padrão 3) e `hand_speed_scale_range` moram em
`tuning/infernal_hand_charge_tuning.tres`. O `speed_scale` volta a 1.0 quando a
animação termina e a mão cai no `idle`.

Se um dia a animação for redesenhada com as 3 batidas certas (recolhe → abre →
recua), o único ajuste é apontar `hand_release_frame` pro frame em que a mão
abre.
