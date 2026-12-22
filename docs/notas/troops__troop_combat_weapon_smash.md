# Notas de `scripts/troops/troop_combat_weapon_smash.gd`

## Propósito

Apesar do nome histórico do arquivo, ele agora coordena a animação da espada
persistente da Elite do Orc. Não calcula nem aplica dano; isso continua no
ataque normal, uma única vez.

`_prepare_weapon_attack` começa a antecipação quando a tropa inicia o golpe.
`_land_weapon_attack` é chamado no mesmo passo de resolução que aplica o dano:
coloca a espada na pose de contato e mostra `OrcWeaponImpact` no alvo. O rack
permanece preso ao corpo e conserva o bônus depois do impacto.

Para disparos à distância, o contato visual é chamado na chegada do projétil,
quando o dano também é aplicado. Ataques em área exibem um único contato no
alvo central. Nenhuma dessas animações acrescenta um segundo evento de dano ou
empurra o alvo.
