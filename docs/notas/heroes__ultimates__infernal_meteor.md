# Notas de `scripts/heroes/ultimates/infernal_meteor.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
infernal_meteor.gd — UM meteoro caindo do céu na lane. Peça só da CHUVA DE
FOGO (ver infernal_ultimate.gd), separada num arquivo próprio pelo mesmo
motivo de earth_pillar.gd viver fora da gamma_wave_effect.gd: a receita
manda "cai um meteoro ali", e o como-cai (altura, arco, estouro, dano do
respingo) mora aqui.

Sem arte nova: o corpo é a bola de fogo do Altar do Demônio (torre infernal
melee base, ver projectile_altar_demonio.gd) — que já é uma bola de fogo com
rastro e fumaça — só que despencando de cima em vez de voando reto, e o
estouro é o mesmo par fogo/faísca que os Pilares de Fogo usam.
```

<a id="drop"></a>
## `drop`

```
Marca um meteoro pra cair em `landing` daqui a `delay` segundos. O timer é
do SceneTree (anda no tempo do jogo), então uma pausa dramática no meio
segura o meteoro no ar junto com o resto do mundo. `team` decide a cor da
luz que ele carrega na queda (ver MatchLightingSystem.
attach_projectile_light) E, desde 2026-09-03, também quem é o ALVO do
respingo (ver _land — o time OPOSTO a `team`, nunca mais "red" fixo).
```

<a id="bloco-3"></a>
## `bloco-3`

```
Luz de trajeto (2026-09-01, pedido do usuário: "infernal luz no impacto
e na trajetória dos projéteis") — filha do corpo, morre com ele, segue a
queda inteira. Preset "elite" (ver LightManager, mais forte que o de
tropa): é o golpe único da partida.
```

<a id="bloco-4"></a>
## `bloco-4`

```
A bola do Altar se rebaixa sozinha pra z absoluto -1 num call_deferred
do próprio _ready dela (ver projectile_altar_demonio._apply_z_index) —
lá ela precisa passar POR BAIXO das tropas, aqui precisa do contrário.
set_deferred entra na fila DEPOIS do call_deferred dela, então é este
valor que sobra no fim do frame.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Lampejo de impacto (mesmo pool das torres/tropas, ver
ImpactFlashPool.flash_impact, preset "elite") — 2026-09-01, pedido do
usuário: luz no ESTOURO, não só o VFX de partícula. `team` (não mais
"blue" fixo, 2026-09-03) é de quem SOLTOU o meteoro.
```

<a id="enemy-team"></a>
## `enemy_team`

```
O respingo é resolvido AQUI (e não pela lista de alvos da receita) porque
o meteoro cai depois: entre o disparo e o impacto a tropa andou, morreu
ou uma vizinha entrou embaixo dele. O alvo é sempre o time OPOSTO a quem
soltou o meteoro (era "red" fixo até 2026-09-03 — certo enquanto só o
azul tinha ultimate).
```
