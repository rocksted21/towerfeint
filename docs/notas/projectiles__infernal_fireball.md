# Bola de fogo — Torre Infernal de Alcance

## o que mudou (2026-09-17)

O tiro da Alcance era o `InfernalDragonBreath` (jato de `CPUParticles2D`). Pedido
do usuário: trocar por um sprite de verdade, "bem mais sólido", mantendo o
jeito da torre — duas mãos carregam no meio e disparam.

- A cerimônia das mãos (`InfernalHandCharge`, brasas convergindo no `Centro`)
  continua igual. Só o que sai do `Centro` mudou.
- Cena nova: `scenes/Projectiles/Projectile_Infernal_Alcance_Bola.tscn`, com os
  quadros do pack `FX/fire-magic-effects-pixel-art/PNG/Fireball` (o mesmo pack
  do `fire_2.png` do sopro): `voo` = quadros 6-10 em loop, `estouro` = 11-15.
- Voo reto do `Centro` até a posição do alvo no disparo. `InfernalTower` move a
  bola com tween no host; no cliente o `NetVfxReplay._replay_projectile` lê as
  metas `flight_style = straight` e `travel_time` que a própria cena grava.
- O atraso do dano agora é `travel_time` do tuning (era a const
  `INFERNAL_DRAGON_BREATH_HIT_DELAY` = 0,12 s, curta demais pra ver uma bola
  voando). Padrão 0,20 s. Lembrar do orçamento: cooldown da Alcance é 0,54 s.
- O `InfernalDragonBreath` NÃO foi apagado: o ultimate do Infernal ainda usa.

## tuning

`tuning/infernal_fireball_tuning.tres` (também no TuningHub):
`travel_time` e `scale_by_level` (0,45 / 0,55 / 0,65 — a arte tem 128 px com a
bola de ~30 px).

`flight_offset` e `burst_offset` ficam exportados no nó raiz da cena: põem a
cabeça da bola (não o meio da cauda) no ponto do nó, e o estouro centrado.

## tentativa descartada no mesmo dia

Antes disso tentou-se refazer as mãos no PixelLab com a bola desenhada na arte
(duas mãos numa peça só + animação "estilingue"). O teto de largura é 68 px, e
a arte da mão não sobreviveu encolhida (~30 px por mão). Sobras em
`arte_ideias/infernal_alcance_maos/`.
