# rendering/night_glow/night_glow_sources.gd

## cabecalho

Onde há luz na Noite. Caldeirão: mesma conta do `HeroPrepare.sync_visuals`
(célula do caldeirão + `cauldron_offset`), só com a base ligada (anel). Núcleo:
`CoreGate.core_world` (centro da arte; o preset desce o brilho pro pé). Torres:
`towers_mode` 1 reaproveita o que o CONVITE já calcula (`invite.evolvable` /
`capturable`, só do time local, só enquanto `invite.calling()`), então a luz some
junto com o brilho dourado quando ele sela a jogada. Modo 2 acende todas (dos
dois lados), menos as que estão fora do lugar (`tower_march.away`).

Herói fica de fora da lista: anda na Noite (recuo pra base), então a camada lê
`HeroMotion.draw_pos` todo quadro — a mesma posição interpolada do corpo.
