# rendering/night_glow/night_glow_layer.gd

## cabecalho

Pedido dele (2026-09-25): "luzes paradas apenas na fase da noite, e apenas no
caldeirão, herói, núcleo e TALVEZ torres". A iluminação da engine saiu em
2026-09-10 porque derrubava o FPS no celular (ver `lighting__removida.md`); esta
é a LUZ DE MENTIRA combinada na mesma conversa: nenhum `Light2D`, nenhum shader de
luz. Duas coisas só:

1. **Véu** (`NightVeil`, `Polygon2D` gigante com blend MUL): multiplica o chão por
   `veil_color` (azul escuro = noite de lua). Sem ele a luz somada vira névoa
   amarela no gramado claro (testado: foto "a" da bancada NightShot).
2. **Brilhos** (um `Sprite2D` por fonte, blend ADD, textura `light_falloff_alpha`):
   somam cor no chão debaixo da peça. Pool — nascem uma vez e só se escondem.

### Degrau (z) — a armadilha que custou uma rodada

A raiz da partida (`mapa1` em `cena2.tscn`) tem `z_index = -3` e TODO filho relativo
soma isso. Absoluto, medido na bancada: terreno -6/-5, rastro -4, tracejado -3,
**torres/núcleo/caldeirão/tropas (TroopBodyLayer) -1**, grid azul e convite +1,
herói +2. A camada mora em **-2 absoluto**: acima do chão, abaixo das peças. O
brilho EM CIMA da peça (`over_*` do preset) mora no filho `NightGlowOver`, em **0
absoluto**: acima de caldeirão/núcleo (-1), atrás do herói (+2). Em 0
o véu escurecia torre, núcleo e caldeirão; em +1 o brilho ADD pintava POR CIMA
da torre.

Ficam fora do véu (de propósito ou por degrau): adornos soltos (pedras, z +1),
grid azul e brilho dourado do convite (+1) — que seguem acesos como dica.

### Custo

Só na Noite. No Dia: `_process` sai na 1ª linha e a camada fica `visible = false`.
Na Noite: 1 retângulo MUL (uma passada de preenchimento com blend fixo, sem ler a
tela — diferente do P&B do evento, que copia o backbuffer) + ~6-12 quads ADD
numa leva só (mesma textura, mesmo material). Posição do herói é lida por quadro
(ele anda na Noite); o resto é refeito a cada `scan_seconds`.

Fade por relógio de parede, mesmo padrão do BuildFocus/GroundDesaturate. Online: só
lê estado que o cliente já tem (`planning_open`, `HeroMotion.draw_pos`, convite do
time local). Bancada: `tools/NightShot.tscn`.

### 2026-09-28 — ciclo por tempo, não por fase

Pedido dele: "sem texto nenhum, sem aviso nenhum, apenas o passar do dia e noite
acontecendo... os turnos não têm tempo certo, então por tempo — cada minuto é
um ciclo". `_night()` (bool ligado a `planning_open`/Turno Zero) saiu.
`_amount` agora é `0.5 - 0.5*cos(TAU * elapsed / TUNING.cycle_seconds)` — função
direta do relógio de parede desde que este nó ganhou `game`, sem `move_toward`
nem fade_in/fade_out (a curva já é suave por natureza). Decisão/combate deixam
de importar pra esta camada; o caldeirão continua só acendendo quando
`hero_prepare.on()` (ver `night_glow_sources.gd`), então ele ainda pode ficar
escuro de dia mesmo com hero_prepare ligado.

**Custo mudou:** antes a camada ficava com `visible = false` boa parte da
partida (só a NOITE por fase pagava o custo). Agora ela paga o custo por
quase todo o ciclo — só esconde perto do pico do dia (`_amount < _HIDDEN_AMOUNT
= 0.02`, ~2,7s por ciclo de 60s). O desenho em si não mudou (1 fill MUL + poucos
quads ADD, mesmo material, sem ler backbuffer), mas isso é medição pro celular,
não suposição — não testado no aparelho ainda.
