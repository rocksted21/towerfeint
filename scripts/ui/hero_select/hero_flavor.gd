class_name HeroFlavor
## hero_flavor.gd — o SABOR de cada herói: uma frase (até 3 linhas) que abre a
## janela de BUILDS, no lugar da tag curta. Texto em PT; Lang.t traduz.

const FLAVOR := {
	"religiosos": "Penitência: a cada 3 de dano recebido, libera um golpe extremamente forte!",
	"orc": "FÚRIA: Quanto menos vida mais bate!",
	"vampire": "Sede: Golpes drenam sangue e cura.",
	"infernal": "Brasa: Cada golpe queima o inimigo, acumulativo!",
	"slime": "Fusão: Ao morrer, se funde com outra.",
	"natureza": "Espinhos: quem bate nela leva dano de volta!",
	"reino_humano": "Escudo Real: protege mais aliadas conforme o nível!",
}

static func text(hero_id: String) -> String:
	return Lang.t(str(FLAVOR.get(hero_id, "")))
