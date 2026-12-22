extends RefCounted
## tower_stats.gd — terceiro pedaço tirado do arcane_feint_match.gd
## (2026-08-21, continuação do refactor pra desinchar o arquivo gigante).
## Só DADO puro aqui — stats de torre por nível/arquétipo, e as 3
## habilidades especiais (Vampiro x4, Orc Caverna) — nenhuma lógica de
## combate mora aqui, isso continua todo em arcane_feint_match.gd
## ver docs/notas/data__tower_stats.md#cabecalho
const CELL := 32.0
const LazyArt := preload("res://scripts/data/lazy_art.gd")

## Cada nível define dano, cadência e quantidade de tiros da torre.
## ver docs/notas/data__tower_stats.md#tower-level-stats
const TOWER_LEVEL_STATS := {
	1: {"damage": 4, "cooldown": 1.5, "shots": 1},
	2: {"damage": 6, "cooldown": 1.0, "shots": 1},
	3: {"damage": 5, "cooldown": 1.0, "shots": 2},
	# Nível 4 (2026-09-01): SÓ o Altar/Forja central chega aqui, na virada 100 (ver…
	# ver docs/notas/data__tower_stats.md#bloco-3
	4: {"damage": 7, "cooldown": 0.85, "shots": 2},
}
## Pivô 2026-08-20: melee_base/melee_especial deixaram de causar dano — viram torres…
## ver docs/notas/data__tower_stats.md#tower-support-stats
const TOWER_SUPPORT_STATS := {
	# Balanceamento 2026-08-24 (pedido do usuário: "o upgrade não vale a pena"): levar…
	# ver docs/notas/data__tower_stats.md#bloco-5
	"melee_base": {
		# "reduction" virou PORCENTAGEM em 2026-08-29 (inteiro base 100, ver
		# TroopCombat._apply_armor_defense). Era 0/1/2 SUBTRAIDO do dano — e com
		# dano base 1 isso significava imunidade total ja no nivel 2.
		1: {"shield_stacks": 1, "reduction": 0, "ricochet_damage": 1},
		2: {"shield_stacks": 2, "reduction": 15, "ricochet_damage": 2},
		3: {"shield_stacks": 3, "reduction": 25, "ricochet_damage": 3},
		# Ver o nível 4 de TOWER_LEVEL_STATS acima: só o Altar alcança.
		4: {"shield_stacks": 4, "reduction": 32, "ricochet_damage": 4},
	},
	# O pior upgrade do jogo até 2026-08-24: subir pro nível 2 custava 30 de ouro e…
	# ver docs/notas/data__tower_stats.md#bloco-6
	"melee_especial": {
		# "damage_bonus" virou PORCENTAGEM em 2026-08-29 (inteiro base 100, ver
		# TroopCombat._troop_attack_multiplier). Era somado fixo no ataque, e com
		# ataque base 1 um +4 significava +400%.
		1: {"damage_bonus": 20, "execute_bonus": 0},
		2: {"damage_bonus": 35, "execute_bonus": 0},
		3: {"damage_bonus": 60, "execute_bonus": 2},
		# Ver o nível 4 de TOWER_LEVEL_STATS acima: só o Altar alcança.
		4: {"damage_bonus": 80, "execute_bonus": 3},
	},
}
## Identidade de combate de cada arquétipo (ver GAME_DESIGN.md §6, "Identidade dos 4…
## ver docs/notas/data__tower_stats.md#tower-range-cells
const TOWER_RANGE_CELLS := {
	"melee_base": 2,
	"melee_especial": 2,
	# "especial" caiu de 4 pra 3 grids em 2026-08-30, no mesmo dia da padronização…
	# ver docs/notas/data__tower_stats.md#bloco-8
	"alcance": 6,
	"especial": 2,
}
## Exceção da padronização: a torre neutra (Altar/Forja do meio do mapa) fica
## com o alcance CIRCULAR que sempre teve — ela não mora numa zona de
## construção, então não tem footprint de 2 fileiras pra medir o quadrado.
const NEUTRAL_TOWER_RANGE := 48.0 + 2.0 * CELL
## "range" aqui é só o valor em PIXEL do mesmo alcance de TOWER_RANGE_CELLS (N * CELL…
## ver docs/notas/data__tower_stats.md#tower-archetype-stats
const TOWER_ARCHETYPE_STATS := {
	"melee_base": {"range": 2.0 * CELL, "target_mode": "nearest"},
	# "all" desde 2026-09-11 (o LEQUE): a elite alcança uma janela total de 5
	# grids na lane e, em troca,
	# pega TODOS os da janela de uma vez — inclusive no buff de aliado, que
	# antes vestia um por rajada. Ver tower_range_shape.gd.
	"melee_especial": {"range": 2.0 * CELL, "target_mode": "all"},
	"alcance": {"range": 6.0 * CELL, "target_mode": "highest_hp"},
	"especial": {"range": 2.0 * CELL, "target_mode": "all", "cooldown_multiplier": 3.0},
}
## ÍCONE + frase de cada ARQUÉTIPO de torre (os 4 botões do dock esquerdo, ver…
## ver docs/notas/data__tower_stats.md#archetype-icon-set
const ARCHETYPE_ICON_SET := preload("res://tuning/tower_archetype_icons.tres")

## Caminho do ícone do arquétipo — a ÚNICA porta pra esse PNG. Todo mundo passa
## por aqui (dock, selo no mapa, loadout, codex) justamente pra não existir
## lugar nenhum que continue apontando pro arquivo velho depois de uma troca.
static func archetype_icon(slot: String) -> String:
	var path: String = ARCHETYPE_ICON_SET.path(slot)
	return path if path != "" else str(ARCHETYPE_ICONS.get(slot, ""))

const ARCHETYPE_ICONS := {
	"melee_base": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon1.png",
	"melee_especial": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon26.png",
	"alcance": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon22.png",
	"especial": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon21.png",
	"mina": "res://ui/icones/moeda.png",
}
## Ícones de botão POR HERÓI (orc/vampire/slime/infernal — mesmos ids de…
## ver docs/notas/data__tower_stats.md#hero-button-dir
const HERO_BUTTON_DIR := "res://ui/icones/botoes_ui/"
const SLOT_ICON_STEM := {
	"melee_base": "base",
	"melee_especial": "elite",
	"alcance": "distancia",
	"especial": "especial",
}

## Resolve o PNG do botão pro herói.
## ver docs/notas/data__tower_stats.md#hero-button-icon
static func hero_button_icon(hero_id: String, stem: String, arq: String, fallback: String) -> String:
	var dir := HERO_BUTTON_DIR + hero_id + "/"
	var cands: Array[String] = []
	if arq != "":
		cands.append(dir + stem + arq + ".png")
		cands.append(dir + stem + arq + ".png.png")
	cands.append(dir + stem + ".png")
	cands.append(dir + stem + "1.png")
	if fallback != "":
		cands.append(fallback)
	for c in cands:
		if ResourceLoader.exists(c):
			return c
	return fallback
## Ícones dos 4 botões de AÇÃO do dock direito (feint/capturar/profanar/ interromper).
## ver docs/notas/data__tower_stats.md#action-icons
const ACTION_ICONS := {
	"feint": "res://ui/icones/botoes_ui/acao_feint.png",
	"capture": "res://ui/icones/botoes_ui/acao_capturar.png",
	# 2026-09-08: acao_sabotar.png (novo, feito no PixelLab) substitui a caveira…
	# ver docs/notas/data__tower_stats.md#bloco-14
	"profane": "res://ui/icones/botoes_ui/acao_sabotar.png",
	"interrupt": "res://ui/icones/botoes_ui/acao_interromper.png",
	# JUNTAR (2026-09-14, ver scripts/match/wave_hold.gd): portão trancado — a
	# leva está presa atrás dele. Não é uma ação selecionável como as quatro de
	# cima; está aqui porque quem veste o botão é o mesmo _style_dock_button.
	"hold": "res://ui/icones/botoes_ui/acao_juntar.png",
	# SPEED2X (2026-09-18, ver scripts/match/speed2x_vote.gd): mesmo motivo do
	# "hold" acima — não é ação selecionável, está aqui só por reusar o vestuário.
	"speed2x": "res://ui/icones/botoes_ui/acao_2x.png",
	# VENDER (2026-09-18): o cifrão dourado feito no PixelLab pro botão solto do
	# canto esquerdo (ver scripts/ui/sell_mode_button.gd). Esta É uma ação
	# selecionável — o botão arma "sell" e o alvo é o toque seguinte.
	"sell": "res://ui/icones/botoes_ui/acao_vender.png",
	# EVOLUIR e ENVIAR na dock direita (2026-09-23): os MESMOS ícones que eles
	# tinham no menu da torre (TowerUpgradeIconRow), pra repetição ensinar.
	"upgrade": "res://ui/icones/diversos/buff-skill-pixel-art-icons/PNG/Icon46.png",
	"send": "res://ui/icones/buff_velocidade.png",
}
## Uma linha CURTA por arquétipo (mira celular: pouca palavra, fonte grande) —
## vira tooltip do botão do dock e cabeçalho do arquétipo na seção TORRES da
## janela de loadout.
const ARCHETYPE_DESC := {
	"melee_base": "Linha de frente, corpo a corpo.",
	"melee_especial": "Elite corpo a corpo, pressiona a linha.",
	"alcance": "Tiro de longe na maior vida.",
	"especial": "Bloqueia a lane enquanto vive.",
}
## VARIANTES DE TORRE (2026-08-31) — pedido do usuário: dar builds diferentes sem…
## ver docs/notas/data__tower_stats.md#tower-variants
const TOWER_VARIANTS := {
	"melee_base": {
		# MURALHA — o nome já diz: tanque. Vida extra, marcha normal, serve de
		# parede pro que vem atrás.
		"muralha": {
			"arq": "_arq1",
			"label": "MURALHA", "icon": "🛡",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon16.png",
			"desc": "Parede. Vida +50%, marcha normal.",
			"hp_scale": 1.5, "move_speed_scale": 1.0, "behavior": "screen",
		},
		# PÓLVORA — corre para furar a linha; a morte dela deve compensar a vida curta.
		# ver docs/notas/data__tower_stats.md#bloco-16
		"polvora": {
			"arq": "_arq2",
			"label": "PÓLVORA", "icon": "💥",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon31.png",
			"desc": "Corre 2× e tem metade da vida. Ao morrer, causa 20/30/40 de dano por nível a todos os inimigos em raio 2,25 células.",
			"hp_scale": 0.5, "move_speed_scale": 2.0, "behavior": "rush",
			"animation_mode": "run_attack",
			"death_blast_damage": 20, "death_blast_radius": 2.25, "polvora_burst": true,
		},
		# ENTULHO (2026-09-02) — 3a variante do Bastiao.
		# ver docs/notas/data__tower_stats.md#bloco-17
		"ariete": {
			"arq": "_arq3",
			"label": "ARÍETE", "icon": "🦬",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon13.png",
			"desc": "Empurra o inimigo e abre espaço na lane.",
			"hp_scale": 1.15, "move_speed_scale": 1.0,
			"ram": true, "ram_distance": 0.7, "ram_duration": 0.2,
			# TRAVA ANTI-STUN-LOCK (2026-09-21): segundos em que o empurrado
			# fica IMUNE a um novo empurrão. Sem isto, cada golpe do aríete
			# jogava o alvo pra trás antes de ele conseguir revidar — ele
			# apanhava sem nunca bater (ver TroopRamPush.pushable). A imunidade
			# também cai sozinha no instante em que o empurrado ACERTA um
			# golpe, então o aríete volta a empurrar assim que o outro teve a
			# vez dele.
			"ram_recover": 0.6,
		},
		# GÊMEOS (2026-09-18) — a vaga que a FALANGE deixou ao virar variante da
		# ESPECIAL. Único eixo de QUANTIDADE do jogo: a leva inteira sai em
		# dobro, cada corpo com metade da vida. Ver TowerReinforcements (quem
		# duplica a lista de níveis) e docs/notas/data__tower_stats.md#bloco-18.
		"gemeos": {
			"arq": "_arq4",
			"label": "GÊMEOS", "icon": "👥",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon35.png",
			"desc": "Nasce em dobro, com metade da vida cada.",
			"gemeos": true, "hp_scale": 0.5,
		},
	},
	# ELITE (melee_especial).
	# ver docs/notas/data__tower_stats.md#bloco-19
	"melee_especial": {
		# ESCOLTA — rebalanceada 2026-09-02 (pedido do usuário: "pra que dois tanks?
		# ver docs/notas/data__tower_stats.md#bloco-20
		# GUME — o corpo elite bate mais forte, vida normal. Vidro-canhão que
		# executa e arranca pedaço; o reposicionamento lateral pertence apenas
		# à DOBRA-BRIGA.
		"gume": {
			"arq": "_arq1",
			"label": "GUME", "icon": "🗡",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon30.png",
			"desc": "Golpeia forte e executa inimigos abaixo de 30%.",
			"attack_mult": 1.4, "execute_ratio": 0.3,
		},
		# SOMBRA (2026-09-02) — a elite atravessa o alcance da torre inimiga sem ser mirada…
		# ver docs/notas/data__tower_stats.md#bloco-21
		"sombra": {
			"arq": "_arq3",
			"label": "SOMBRA", "icon": "🌀",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon23.png",
			"desc": "Ao entrar no alcance: 2s sem alvo das torres. +30% velocidade; -15% vida.",
			"untargetable_time": 2.0, "hp_scale": 0.85,
			"move_speed_scale": 1.3, "attack_interval_mult": 0.77, "animation_speed": 1.3,
		},
		# CARRASCO (2026-09-02) — executa quem ja esta muito ferido em vez de gastar mais um…
		# ver docs/notas/data__tower_stats.md#bloco-22
		"dobra_briga": {
			"arq": "_arq3",
			"label": "DOBRA-BRIGA", "icon": "⚔⚔",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon27.png",
			"desc": "Pode dividir uma briga 2 contra 1.",
			"dobra_briga": true, "attack_mult": 1.1,
		},
		"rouba_posto": {
			"arq": "_arq4",
			"label": "ROUBA-POSTO", "icon": "🔄",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon14.png",
			"desc": "Toma a frente da luta e manda o aliado continuar.",
			"rouba_posto": true,
		},
	},
	# DISTÂNCIA (alcance). Eixo cadência x pancada, igual ao que o usuário
	# curtiu: tiro raro e forte OU tiro fraco em rajada.
	"alcance": {
		"certeiro": {
			"arq": "_arq1",
			"label": "CERTEIRO", "icon": "🎯",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon4.png",
			"desc": "Tiro raro, longo e forte. +60%.",
				"attack_mult": 1.6, "attack_interval_mult": 1.5, "range_mult": 1.0,
			# Sniper de verdade: mira a MAIOR ameaça no alcance — tropa "especial" primeiro…
			# ver docs/notas/data__tower_stats.md#bloco-23
			"target_mode": "threat",
		},
		# COBERTURA (2026-09-18) — a defensiva do slot, na vaga do ATOLEIRO. O
		# alcance do Atoleiro virou raiz da tropa (ver TroopReach.RANGED_SLOT_
		# RANGE), então a variante não vale mais por distância: ela INTERCALA os
		# disparos — um no inimigo, o seguinte no aliado da frente, que ganha uma
		# carga de escudo. Metade do DPS, a linha da frente engolindo um golpe
		# inteiro a cada troca. Ver TroopRangedFire._fire_cover_shot.
		"cobertura": {
			"arq": "_arq4",
			"label": "COBERTURA", "icon": "🛡",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon16.png",
			"desc": "Um tiro sim, um não: blinda o aliado da frente.",
			"cover": true, "cover_shield_stacks": 1,
		},
		"vigia_cruzado": {
			"arq": "_arq3",
			"label": "VIGIA CRUZADO", "icon": "🏹",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon31.png",
			"desc": "Ataca a outra lane e faz os aliados de lá atacarem 20% mais rápido por 1,5s.",
			"cross_lane_support": true, "support_damage_mult": 0.65,
			"support_cooldown": 1.8, "support_buff_duration": 1.5,
			"support_attack_speed": 1.2,
		},
		"ricochete": {
			"arq": "_arq4",
			"label": "RICOCHETE", "icon": "🔱",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon35.png",
			"desc": "Acerta primeiro a lane atual e salta para um inimigo da outra lane.",
			"ricochet": true, "ricochet_damage_mult": 0.65,
		},
	},
	# ESPECIAL. A tropa especial já é o bloqueador único da lane (HP alto,
	# trava respawn enquanto viva). FORTALEZA leva isso ao extremo; AVANÇO
	# abre mão da parede por pressão.
	"especial": {
		"fortaleza": {
			"arq": "_arq1",
			"label": "FORTALEZA", "icon": "🏰",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon6.png",
			"desc": "Muralha máxima. Vida +120%.",
			"hp_scale": 2.2, "move_speed_scale": 1.0,
		},
		# Rebalanceada 2026-09-02 (pedido do usuário: "do que adianta andar rápido e morrer…
		# ver docs/notas/data__tower_stats.md#bloco-26
		"avanco": {
			"arq": "_arq2",
			"label": "AVANÇO", "icon": "⚡",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon18.png",
			"desc": "Dano +50% e ataca mais rápido.",
			"hp_scale": 0.65, "move_speed_scale": 1.35,
			"attack_mult": 1.5, "attack_interval_mult": 0.7, "core_damage_bonus": 3,
		},
		# CISAO (2026-09-02) — o bloqueador morre e vira dois corpos menores: o inimigo…
		# ver docs/notas/data__tower_stats.md#bloco-27
		"eco_guerra": {
			"arq": "_arq3",
			"label": "ECO DE GUERRA", "icon": "👻",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon14.png",
			"desc": "Projeta um holograma que golpeia a outra lane e desaparece.",
			"eco_guerra": true, "echo_damage_mult": 0.55,
		},
		# FALANGE (2026-09-18) — veio do PORRADA, onde era redundante com a
		# MURALHA (as duas eram "o corpo que aguenta"). No bloqueador ela é a
		# AMARRA da lane: engole 30% de todo golpe que os aliados DAQUELA LANE
		# levam, onde quer que eles estejam (ver troop_phalanx_aura.gd). Nasceu
		# como aura de raio no mesmo dia e não funcionou — a especial é lenta e
		# fica atrás, nunca estava perto de ninguém. É a peça do meio da build
		# tank (PORRADA muralha + ESPECIAL falange + ALCANCE cobertura).
		"falange": {
			"arq": "_arq4",
			"label": "FALANGE", "icon": "⚔",
			"icon_path": "res://ui/icones/classes/barbarian-skills-pixel-art-icon-pack/PNG/Icon35.png",
			"desc": "Come 30% do dano que a lane toda leva.",
			"phalanx": true, "phalanx_damage_share": 0.3,
		},
	},
}
## Variante PRÉ-SELECIONADA no seletor de construção (o jogador ainda alterna com um…
## ver docs/notas/data__tower_stats.md#tower-variant-default
const TOWER_VARIANT_DEFAULT := {
	"melee_base": "muralha",
	"melee_especial": "gume",
	"alcance": "certeiro",
	"especial": "fortaleza",
}
## Dano do estouro da PÓLVORA (ver TOWER_VARIANTS.melee_base.polvora) por NÍVEL DA…
## ver docs/notas/data__tower_stats.md#polvora-blast-damage-by-level
const POLVORA_BLAST_DAMAGE_BY_LEVEL := {
	1: 20,
	2: 30,
	3: 40,
	4: 50,
}
## Torres com DOIS atiradores lado a lado — hoje só a Torre_Orc_Alcance (dois goblins…
## ver docs/notas/data__tower_stats.md#tower-shooter-pairs
const TOWER_SHOOTER_PAIRS := [
	{"marker": "Tiro_Esquerda", "body": "Golem"},
]
## Brutamontes: quanto a torre empurra o grupo pra trás (em células) e quantos
## segundos a mais ela soma ao attack_clock do alvo (atrasando o próximo golpe).
const TOWER_STAGGER_PUSHBACK := 0.35
const TOWER_STAGGER_DELAY := 0.5
## Brutamontes do ORC especificamente (melee_especial, ver _orc_brute_punch em…
## ver docs/notas/data__tower_stats.md#orc-brute-stats
const ORC_BRUTE_STATS := {
	1: {"damage": 3},
	2: {"damage": 5},
	3: {"damage": 7},
}
## Espaço reservado no grid por arquétipo (largura, altura em células) — decidido em…
## ver docs/notas/data__tower_stats.md#tower-footprints
const TOWER_FOOTPRINTS := {
	"melee_base": Vector2i(1, 2),
	"melee_especial": Vector2i(1, 2),
	"alcance": Vector2i(2, 2),
	"especial": Vector2i(3, 2),
	# MINA DE OURO (10-02): uma coluna, como a base (ver gold_mine.gd).
	"mina": Vector2i(1, 2),
}
## Quanto da reserva a ARTE realmente preenche hoje — diferente do footprint acima…
## ver docs/notas/data__tower_stats.md#tower-single-cell-at-level-1
const TOWER_SINGLE_CELL_AT_LEVEL_1 := ["melee_base", "melee_especial"]
## Herói cuja torre usa o FORMATO de alcance de outro arquétipo (tamanho e
## lugar continuam do slot dela). 2026-09-30: a especial do Vossan cura com a
## pomba no alcance da base. ver docs/notas/data__tower_stats.md#range-shape-by-hero
const RANGE_SHAPE_BY_HERO := {
	"religiosos": {"especial": "melee_base"},
}
## Torres do Vampiro (2026-08-21): em vez do genérico escudo/arma que todo outro herói…
## ver docs/notas/data__tower_stats.md#vampire-grave-stats
const VAMPIRE_GRAVE_STATS := {
	1: {"members": 1, "damage": 2},
	2: {"members": 1, "damage": 3},
	3: {"members": 1, "damage": 4},
}
const VAMPIRE_GRAVE_TROOP_TYPE := "zombie"
## O alcance próprio da lápide (VAMPIRE_GRAVE_RANGE, 3 grids) saiu na padronização de…
## ver docs/notas/data__tower_stats.md#vampire-revive-walk-in-duration
const VAMPIRE_REVIVE_WALK_IN_DURATION := 0.5
## melee_especial ("Caixão elite" -> Emboscada, ver _vampire_mist_fire): pulsa numa…
## ver docs/notas/data__tower_stats.md#vampire-mist-stats
const VAMPIRE_MIST_STATS := {
	1: {"damage": 3},
	2: {"damage": 6},
	3: {"damage": 10},
}
## alcance ("Caixão arremessado", ver _vampire_ranged_fire): redesenhado 2026-08-27…
## ver docs/notas/data__tower_stats.md#vampire-ranged-stats
const VAMPIRE_RANGED_STATS := {
	1: {"shot_cooldown": 3.0},
	2: {"shot_cooldown": 2.0},
	3: {"shot_cooldown": 1.0},
}
## Núcleo de Runas: torre ESPECIAL do Infernal.
## ver docs/notas/data__tower_stats.md#vampire-special-stats
const INFERNAL_SPECIAL_STATS := {
	1: {"shots": 1, "shot_cooldown": 2.0},
	2: {"shots": 2, "shot_cooldown": 1.7},
	3: {"shots": 3, "shot_cooldown": 1.3},
}
const INFERNAL_SPECIAL_SHOT_STAGGER := 0.1
## especial do orc ("Entrada da Caverna", ver _orc_cave_fire): puxa o grupo inimigo…
## ver docs/notas/data__tower_stats.md#orc-cave-pull-duration
const ORC_CAVE_PULL_DURATION := 0.5
## CARGAS por VIRADA (2026-09-18, pedido do usuário — não é mais cooldown
## repetindo a partida inteira): nível 1 puxa 1 vez na virada e para, sem
## respiro nenhum antes dessa 1ª puxada; nível 2/3 ganham mais cargas na
## MESMA virada, espaçadas por ORC_CAVE_SECOND_PULL_DELAY. Zera a cada
## virada nova — ver _orc_cave_fire.
## ver docs/notas/data__tower_stats.md#orc-cave-stats
const ORC_CAVE_STATS := {
	1: {"charges": 1},
	2: {"charges": 2},
	3: {"charges": 3},
}
## Respiro entre uma carga de puxão e a próxima, na MESMA virada (níveis 2/3).
const ORC_CAVE_SECOND_PULL_DELAY := 5.0
## Cadência de VARREDURA (não é cooldown de disparo): de quanto em quanto
## tempo a torre olha se já tem alvo/carga liberada — pequeno de propósito
## pra 1ª carga da virada sair assim que um inimigo entra no alcance.
const ORC_CAVE_SCAN_INTERVAL := 0.5
## Zoeira da caverna chamando o inimigo pra dentro (mesma família das
## provocações de BLUFF_CANCEL_TAUNTS/BLUFF_SURVIVED_TAUNTS, ver _pick_taunt).
const ORC_CAVE_TAUNTS := [
	"ow cola na grade aqui",
	"tem espaço pra mais um",
	"ow chega ai rapidão",
	"vem da um salve aqui",
]
## Torres do Infernal (2026-08-22): tema "maldição", diferente da necromancia do…
## ver docs/notas/data__tower_stats.md#infernal-curse-damage-mult
const INFERNAL_CURSE_DAMAGE_MULT := 1.5
## "cooldown" (2026-08-23, pedido do usuário: "diminuiu o cooldown dela de tiros, tá…
## ver docs/notas/data__tower_stats.md#infernal-altar-stats
const INFERNAL_ALTAR_STATS := {
	1: {"damage": 2, "curse_duration": 3.0, "cooldown": 0.85},
	2: {"damage": 3, "curse_duration": 3.5, "cooldown": 0.7},
	3: {"damage": 4, "curse_duration": 4.0, "cooldown": 0.55},
}
## alcance ("Diabrete"/Imp): sopro visual de dragão, um alvo por disparo.
## ver docs/notas/data__tower_stats.md#infernal-imp-stats
const INFERNAL_IMP_STATS := {
	1: {"curse_chance": 0.4, "curse_duration": 2.0},
	2: {"curse_chance": 0.55, "curse_duration": 2.5},
	3: {"curse_chance": 0.7, "curse_duration": 3.0},
}
## O alcance próprio do Diabrete (INFERNAL_IMP_RANGE, 2 grids) saiu na padronização de…
## ver docs/notas/data__tower_stats.md#infernal-imp-cooldown
const INFERNAL_IMP_COOLDOWN := 0.18 * 3.0
## melee_especial ("Fornalha de Ossos", 2026-08-27 — era a estante de livros/"Ossos…
## ver docs/notas/data__tower_stats.md#infernal-cauldron-stats
const INFERNAL_CAULDRON_STATS := {
	1: {"damage": 2, "shots": 1, "burn_damage": 1, "burn_duration": 2.0},
	2: {"damage": 2, "shots": 2, "burn_damage": 1, "burn_duration": 2.0},
	3: {"damage": 2, "shots": 4, "burn_damage": 1, "burn_duration": 2.0},
}
## Borbulha de fogo (ver Projectile_Infernal_Borbulha.tscn/…
## ver docs/notas/data__tower_stats.md#infernal-cauldron-projectile-scene
## A Fornalha existe só para o herói Infernal. Manter a cena como `preload`
## fazia seus quatro sprites de FX entrarem até em Orc x Vampire no boot.
const INFERNAL_CAULDRON_PROJECTILE_PATH := "res://scenes/Projectiles/Projectile_Infernal_Borbulha.tscn"

static func infernal_cauldron_projectile_scene() -> PackedScene:
	return LazyArt.scene(INFERNAL_CAULDRON_PROJECTILE_PATH)
## Respiro entre uma borbulha e a seguinte dentro da MESMA rajada — mesma
## ideia da salva antiga (INFERNAL_ELITE_SHOT_STAGGER): cada uma sai
## separada, não tudo de uma vez.
const INFERNAL_CAULDRON_SHOT_STAGGER := 0.35
## Quanto tempo o Cultista fica na animação "down_pray" depois de disparar
## antes de voltar pro "down_idle" — ver _infernal_cauldron_fire.
const INFERNAL_CAULDRON_PRAY_DURATION := 0.6

## Torre elite do Orc ("Furioso", melee_especial, 2026-08-22): o buff de arma genérico…
## ver docs/notas/data__tower_stats.md#orc-bastion-stats
const ORC_BASTION_STATS := {
	# Um único escudo de ataque por ativação. O número conta SALTOS adicionais,
	# então 0/1/2 ricochetes acertam até 1/2/3 inimigos no total.
	# `ricochet_range` (2026-09-18, pedido do usuário: "range mto curto") cresce
	# 1 grid por nível a partir do nível 2 — nível 1 não ricocheteia mesmo, o
	# valor aqui não é usado.
	1: {"ricochets": 0, "ricochet_damage": 2, "ricochet_range": 1.0},
	2: {"ricochets": 1, "ricochet_damage": 4, "ricochet_range": 2.0},
	3: {"ricochets": 2, "ricochet_damage": 6, "ricochet_range": 3.0},
}

const ORC_WEAPON_CHARGE_STATS := {
	# A espada fica com a tropa. O nível troca sua aparência e aumenta o bônus;
	# `charges` é quantos aliados recebem/atualizam a espada por ativação.
	1: {"weapon_level": 1, "damage_bonus": 60, "execute_bonus": 0, "charges": 1},
	2: {"weapon_level": 2, "damage_bonus": 80, "execute_bonus": 0, "charges": 2},
	3: {"weapon_level": 3, "damage_bonus": 100, "execute_bonus": 0, "charges": 3},
}

## --- Torres do Slime (2026-08-26) -------------------------------------- Mesmo…
## ver docs/notas/data__tower_stats.md#bloco-49

## Poça Pegajosa (melee_base). Corrosão substituiu o slow em 2026-10-01;
## duração fixa de 3s e +20% de dano recebido, sem stacks.
## nível 2 ataca 100% mais rápido que o normal (2x a cadência do nível 1),
## nível 3 ataca 250% mais rápido (3.5x) — cooldown = base / multiplicador.
## A animação do arremesso acompanha (ver slime_head_throw_tuning speed_scale
## em slime_tower.gd::_slime_pool_fire), senão o pote fica lento na arte e
## rápido no dano.
## ver docs/notas/data__tower_stats.md#slime-pool-stats
const SLIME_POOL_STATS := {
	1: {"shot_cooldown": 2.4},
	2: {"shot_cooldown": 2.4 / 2.0},
	3: {"shot_cooldown": 2.4 / 3.5},
}
## O alcance próprio da Poça (SLIME_POOL_RANGE) e do Cuspidor
## (SLIME_ACID_RANGE) saíram na padronização de 2026-08-30 — as duas usam o
## quadrado do arquétipo delas, ver TOWER_RANGE_CELLS.

## Cuspidor Ácido (melee_especial).
## ver docs/notas/data__tower_stats.md#slime-acid-stats
const SLIME_ACID_STATS := {
	1: {"damage": 9, "shot_cooldown": 0.75},
	2: {"damage": 18, "shot_cooldown": 0.5},
	3: {"damage": 30, "shot_cooldown": 0.5},
}
## Catapulta de Gosma (alcance).
## ver docs/notas/data__tower_stats.md#slime-catapult-stats
const SLIME_CATAPULT_STATS := {
	1: {"damage": 4, "radius": 1.2, "goo_duration": 3.0, "shot_cooldown": 1.8},
	2: {"damage": 6, "radius": 1.6, "goo_duration": 4.0, "shot_cooldown": 1.5},
	3: {"damage": 8, "radius": 2.0, "goo_duration": 5.0, "shot_cooldown": 1.2},
}

## Núcleo Gelatinoso (especial).
## ver docs/notas/data__tower_stats.md#slime-core-stats
const SLIME_CORE_STATS := {
	1: {"damage": 4, "troop": "slime_padrao", "goo_duration": 1.5, "shot_cooldown": 3.6},
	2: {"damage": 6, "troop": "slime_ranged", "goo_duration": 2.0, "shot_cooldown": 3.1},
	3: {"damage": 6, "troop": "slime_melee_elite", "goo_duration": 2.5, "shot_cooldown": 2.7},
}
## Nível visual/stat da tropa que a Rainha pare (uma por vez, ver SlimeTower._slime_core_fire).
## ver docs/notas/data__tower_stats.md#slime-core-troop-type
const SLIME_CORE_TROOP_LEVEL := 2
