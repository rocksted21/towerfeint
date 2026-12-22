extends "res://scenes/Projectiles/projectile_slime.gd"
## projectile_slime_filhote.gd — o FILHOTE que o Slime Chefe arremessa
## (2026-09-05, pedido do usuário: "fazer ele disparar projeteis de slimes...
## sim, projeteis mesmo e nao tropa"). Ver scripts/troops/slime_boss_spit.gd
## pra quem dispara e quantos por nível.
##
## Herda de projectile_slime.gd só pelo que já está resolvido lá: o
## play_impact() (splat da mesma gosma que voou) e o fade que não corta o
## rastro no ar. O que este arquivo acrescenta são as duas coisas que um
## projétil de PARTÍCULA não precisa e um projétil com CORPO precisa:
##
##   1. a skin por nível — Slime1/2/3 do mesmo sheet da tropa, escolhida pelo
##      `level` que o lançador injeta (ver TroopAbilities.
##      _launch_beholder_projectile: ele preenche `level` em qualquer projétil
##      que exponha a propriedade, e ignora quem não expõe);
##   2. o corpo fica DE PÉ. O lançador gira o nó inteiro na direção do voo
##      (projectile.rotation = travel_direction.angle()) — o que é certo pra
##      um dardo e ridículo pra uma bolota viva, que chegaria de cabeça pra
##      baixo em qualquer tiro pra trás. O sprite desfaz essa rotação a cada
##      frame e só espelha o X pra olhar pra onde está indo.

## Nível do Chefe que cuspiu — 1/2/3, escolhe qual das três slimes aparece.
## Preenchido de fora no instante do lançamento; o valor padrão cobre o caso
## de alguém instanciar a cena na mão (editor, teste).
var level: int = 1:
	set(value):
		level = clampi(value, 1, 3)
		_apply_level_skin()

@onready var _body: AnimatedSprite2D = $Corpo

func _ready() -> void:
	_apply_level_skin()

func _apply_level_skin() -> void:
	# O setter pode rodar ANTES do _ready (o lançador preenche `level` logo
	# depois do instantiate) — sem o nó ainda, sai fora; o _ready refaz.
	if _body == null:
		return
	_body.play("lvl%d" % level)

func _process(_delta: float) -> void:
	if _body == null:
		return
	# Desfaz a rotação do PAI (ver o comentário do cabeçalho) e olha pro lado
	# certo: voo pra esquerda espelha o sprite, que no sheet anda pra direita.
	_body.rotation = -rotation
	_body.flip_h = cos(rotation) < 0.0
