# Iluminação REMOVIDA (2026-09-10)

O jogo é SEM LUZ de vez. Motivo: no iPhone/Safari a luz dinâmica custava
10-15 fps; sem ela, 30 cravado. Nenhum TD mobile de referência (Kingdom Rush,
Bloons, Wild Castle, Battle Strategy, 2112TD...) usa luz — chão chapado,
partícula e no máximo um flash de impacto.

## O que saiu
- `scripts/lighting/` inteiro (manager, match_lighting_system, pools de flash
  e projétil, prop_glow, light_prop, night_proof, merge/crowding, probes).
- `scenes/lights/` (LightManager.tscn, presets, biome_palette, hero_occluders,
  Ambiente.tscn), `tuning/ambient_rig_tuning.tres`.
- Autoloads `LightingManager` e `LightFxSettings`; página LUZ das Opções;
  chaves SEM SOMBRA / SEM LUZ do PerfLab (ficou só SEM HUD).
- `LightOccluder2D` das cenas de torre/herói.
- Bancadas `tools/LightShot`, `tools/LuzLab`, `tools/luz_lab/`.
- Toda chamada `game.lighting_system.*` (flash_impact, attach_projectile_light,
  attach_beam_light, sync_tower_light, tag_ghost_occluders, tick).

## O que ficou
- As VELAS viraram só arte: `scenes/velas/vela2.tscn`, `vela_orc_slime.tscn`,
  `vela_undead.tscn` (mesmos UIDs, os `chao_*.tscn` apontam pra lá).
- `relight_*` (religamento das torres pós-apagão) NÃO é luz — fica.
- `FX/light_falloff_alpha.png` é usada por efeitos (shockwave/spawn) — fica.
- APAGÃO continua inteiro: X pulsante + barra regressiva em
  `render_towers.gd`, tint das torres em `tower_nodes.gd`. Só perdeu o véu
  mais escuro por cima; se quiser escuro de volta, é P&B/vinheta, não luz.
