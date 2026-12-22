# Notas de `scripts/towers/projectile_facing.gd`

2026-09-30: nasceu com a pomba da especial do Vossan (relicário). Todo
projétil de torre girava pra direção do alvo em dois lugares repetidos
(`tower_projectile_flight._fire_tower_projectile` no host e
`net_vfx_replay._replay_projectile` no cliente). Arte desenhada de perfil
olhando pra direita (pomba) virava de cabeça pra baixo quando o alvo estava à
esquerda. A cena marca `metadata/upright = true` e aqui ela só espelha
(`flip_h` nos sprites filhos) em vez de girar. Sem a meta, nada muda.
