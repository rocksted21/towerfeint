extends RefCounted
## visual_theme.gd — quinto pedaço tirado do arcane_feint_match.gd
## (2026-08-21, continuação do refactor pra desinchar o arquivo gigante).
## Só DADO puro aqui — cor de time e ícones de status/buff — nenhuma
## lógica de desenho mora aqui, isso continua todo em
## arcane_feint_match.gd. O arquivo grande referencia isto com o MESMO
## ver docs/notas/data__visual_theme.md#cabecalho

## Cor de cada time — usada em quase toda função de desenho do jogo (HUD,
## alertas de mundo, projéteis, provocações...).
const BLUE := Color("54c9ff")
const RED := Color("ff6579")
const GOLD := Color("ffd36b")
const NEUTRAL := Color("c9a8ff")

## Placeholder pra quando o PNG do ícone não existir (o usuário troca/move arte com…
## ver docs/notas/data__visual_theme.md#icon-placeholder
static var _ICON_PLACEHOLDER: Texture2D = PlaceholderTexture2D.new()

static func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	push_warning("visual_theme: ícone faltando, placeholder no lugar -> " + path)
	return _ICON_PLACEHOLDER

## Ícones da fileira de status acima da unidade (ver _draw_troop_buff_icons e…
## ver docs/notas/data__visual_theme.md#buff-icon-textures
static var BUFF_ICON_TEXTURES := {
	"shield": _tex("res://ui/icones/shield.png"),
	"tropas": _tex("res://ui/icones/tropas.png"),
	"armor": _tex("res://ui/icones/buff_armor.png"),
	"dano": _tex("res://ui/icones/buff_dano.png"),
	"vida": _tex("res://ui/icones/buff_vida.png"),
	"debuff_armor": _tex("res://ui/icones/debuff_armor.png"),
	"debuff_dano": _tex("res://ui/icones/debuff_dano.png"),
	"debuff_vida": _tex("res://ui/icones/debuff_vida.png"),
	# "medo" (névoa do vampiro, ver _apply_status): AINDA desenha ícone.
	# ver docs/notas/data__visual_theme.md#bloco-4
	"medo": _tex("res://ui/icones/debuff_sorte.png"),
	"preso": _tex("res://ui/icones/debuff_armor.png"),
	# marcha reduzida — arte própria do usuário. Também serve pro "enjoo"
	# (odor do Caixão elite do vampiro, NAUSEA_STATUS).
	"debuff_velocidade": _tex("res://ui/icones/debuff_velocidade.png"),
	# "amaldicoado" (torres do Infernal): reaproveita o ícone de dano
	# amplificado — é o que a maldição faz.
	"amaldicoado": _tex("res://ui/icones/debuff_dano.png"),
	# "queimando" (DOT de fogo do Demônio, BURN_STATUS): reaproveita vida
	# reduzida. Não desenha ícone (corpo em chamas já mostra o stack).
	"queimando": _tex("res://ui/icones/debuff_vida.png"),
	# "corroido" (ácido do Slime, ACID_STATUS): o alvo recebe dano amplificado.
	"corroido": _tex("res://ui/icones/debuff_dano.png"),
	"enjoo": _tex("res://ui/icones/debuff_velocidade.png"),
	# Célula de atributo do herói: "forca"/"defesa" pegam dano/armadura;
	# "velocidade" tem arte dedicada.
	"forca": _tex("res://ui/icones/buff_dano.png"),
	"defesa": _tex("res://ui/icones/buff_armor.png"),
	"velocidade": _tex("res://ui/icones/buff_velocidade.png"),
}
