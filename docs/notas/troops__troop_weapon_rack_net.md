# Notas de `scripts/troops/troop_weapon_rack_net.gd`

O host publica em `troop["weapon_rack"]` uma lista vazia ou com um índice
de cena. A ordem fixa de `EffectScenes.WEAPON_BUFF_EFFECT_PATHS` representa
os níveis 1/2/3; o cliente espelha a cena e substitui a espada no mesmo rack
quando recebe um upgrade. O índice é suficiente para reconstruir o visual e
evita enviar caminhos longos de recursos no retrato de rede.

O campo fica presente mesmo quando vazio, pois deltas de rede não tratam a
remoção de campos como uma atualização de estado confiável.
