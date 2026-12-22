# Notas de `scripts/towers/tower_shield_cast.gd`

<a id="cabecalho"></a>
## `cabecalho`

Pedido (playtest 2026-09-26): "veja a torre orc base... ela ataca o shield que
tamo usando pra torre. Faça o herói fazer movimento de ataque e soltar o
shield visualmente pra torre quando usar o shield". O código do Bastião do Orc
ainda existe (`orc_tower.gd::_orc_bastion_release` -> `_fire_shield_projectile`
com `Projectile_Torre_Orc_Base1_shield.tscn`); reaproveitado, nada copiado.

- ESCUDO continua instantâneo na regra (`TowerHealth.try_shield`: mana + 6 s).
- Em cima disso: o herói toca o golpe (`cast_swing_seconds` 0.7, virado pra torre,
  pelo mesmo caminho do ataque em `render_heroes.gd`), e em `cast_throw_at` (0.35)
  o escudo sai da mão e voa até a torre. A aura/bolha só aparece no pouso
  (`pending(cell)` segura o `tower_health_layer`).
- Trava de 4 s: se o pouso não vier, a aura aparece assim mesmo.
- Online: `tc_b`/`tc_r` = [alvo.x, alvo.y, batendo] no retrato; o projétil já
  vai pelo `record_projectile`. A IA usa o mesmo `try_shield`, então o herói
  vermelho também faz o golpe.
- Desliga: `cast_swing_seconds = 0`. Trocar o escudo: `cast_projectile`.
- Backup: `../backups/escudo-arremessado-2026-09-26/`. Não conferido rodando.
