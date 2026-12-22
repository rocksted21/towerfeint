# Notas de `scripts/troops/troop_weapon_rack.gd`

## Acesso ao rack visual

`TroopWeaponRack` encontra a instância `OrcCarriedWeapons` no primeiro corpo
visual da tropa. O rack contém zero ou uma espada persistente. Os métodos de
consulta antigos permanecem como fachada para os outros sistemas; golpes não
removem item nem apagam contribuições de dano.
