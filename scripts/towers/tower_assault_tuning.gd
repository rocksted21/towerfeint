extends Resource
## tower_assault_tuning.gd — números do HERÓI ATACA TORRE (vida da torre, ATACAR
## e ESCUDO). Instância em res://tuning/tower_assault_tuning.tres.
## ver docs/notas/towers__tower_assault.md#cabecalho

## Desligado = torre sem vida, sem ATACAR e sem ESCUDO no anel (jogo de antes).
@export var enabled: bool = true

@export_group("Ataque")
## Mana pra mandar o herói atacar (cobrada quando o pré-aviso começa).
@export_range(0, 10, 1) var attack_cost: int = 2
## SÓ NORTE/SUL (09-29): o atacante para em cima ou embaixo da torre, na coluna dela, do lado
## da lane. false = volta o ataque pelos lados (a casa livre mais perto, como a obra).
@export var assault_vertical_only: bool = true
## PRÉ-AVISO: o herói fica parado esse tempo com a linha tracejada e o marcador
## na torre, e só então sai andando (0 = sai na hora). Vale pros dois lados verem.
## ver docs/notas/towers__tower_assault.md#pre-aviso
@export_range(0.0, 4.0, 0.25, "suffix:s") var warn_seconds: float = 1.5
## Quanto tempo o herói fica batendo na torre, contando só com ele do lado dela.
@export_range(1.0, 30.0, 0.5, "suffix:s") var attack_seconds: float = 6.0
## Pausa entre o fim de um golpe e o começo do próximo.
@export_range(0.0, 4.0, 0.1, "suffix:s") var attack_idle_seconds: float = 1.0
## Fração da vida de uma torre NÍVEL 1 que um ataque inteiro tira (0.5 = dois ataques; ver life_lv*).
@export_range(0.05, 1.0, 0.05) var attack_damage: float = 0.5
## Faísca da pancada por herói (id do herói -> cena). Sem entrada = sem faísca.
@export var hit_fx_by_hero: Dictionary = {
	"orc": "res://scenes/Projectiles/Orc_hit1.tscn",
	"vampire": "res://scenes/Projectiles/Vampire_hit1.tscn",
	"infernal": "res://scenes/Projectiles/Infernal_hit1.tscn",
	"slime": "res://scenes/Projectiles/Slime_hit1.tscn",
	"religiosos": "res://scenes/Projectiles/Religioso_hit1.tscn",
}
## Feedback no corpo da torre quando um golpe realmente tira vida.
@export_range(0.05, 0.6, 0.01, "suffix:s") var hit_flash_seconds: float = 0.5
@export_range(0.05, 0.6, 0.01, "suffix:s") var hit_shake_seconds: float = 0.4
@export_range(0.0, 8.0, 0.25, "suffix:px") var hit_shake_pixels: float = 5.0
## Ícone do ATACAR no anel da torre inimiga.
@export_file("*.png") var attack_icon: String = "res://ui/icones/maiores/buff_dano.png"

@export_group("SABOTAR (10-03)")
## Carta SABOTAGEM: o mesmo ATAQUE (aviso, carga, DEFESA segura), mas a pancada APAGA a torre
## em vez de tirar vida. Desligado = a carta some. ver docs/notas/towers__tower_sabotage.md
@export var sabotage_enabled: bool = true
## Mana da sabotagem (cobrada quando o pré-aviso começa, igual ao ATAQUE).
@export_range(0, 10, 1) var sabotage_cost: int = 1
## Viradas INTEIRAS apagada depois da pancada (o resto da virada em que ela acerta vem de brinde).
@export_range(0, 5, 1) var sabotage_turns: int = 1
@export_file("*.png") var sabotage_icon: String = "res://ui/icones/botoes_ui/acao_sabotar.png"
## Balão do herói quando a sabotagem sai (uma frase pra todos) e o aviso em cima da torre apagada.
@export var sabotage_call_line: String = "SABOTAGEM!"
@export var sabotage_alert: String = "SABOTADA!"

@export_group("Carregar (09-29)")
## ATAQUE CARREGADO: ergue, segura energizando e solta UMA pancada em `attack_seconds`.
## Desligado = golpes picados de antes. ver docs/notas/towers__assault_charge.md#cabecalho
@export var charge_enabled: bool = true
## Quadro (base 0) em que cada herói SEGURA a arma: número ou {down/up/side: n}. Vence o da
## folha (`charge_frames` no HERO_AVATAR_ART); sem nenhum = 2 antes do contato.
@export var charge_hold_frames: Dictionary = {}
## Cor da energia por herói (halo e brasas).
@export var charge_colors: Dictionary = {
	"orc": Color(1.0, 0.55, 0.15),
	"vampire": Color(0.95, 0.2, 0.3),
	"infernal": Color(1.0, 0.4, 0.05),
	"slime": Color(0.45, 1.0, 0.35),
	"religiosos": Color(1.0, 0.9, 0.4),
}
## Halo no fim da carga, em tamanhos do herói, e a força dele.
@export_range(0.5, 3.0, 0.05, "suffix:x") var charge_glow_size: float = 1.5
@export_range(0.0, 1.0, 0.05) var charge_glow_alpha: float = 0.6
## Tremor do herói no fim da carga, e brasas subindo em volta.
@export_range(0.0, 4.0, 0.25, "suffix:px") var charge_shake_px: float = 1.5
@export_range(0, 16, 1) var charge_embers: int = 7
## Faíscas na pancada (uma só = golpe picado).
@export_range(1, 6, 1) var charge_hit_bursts: int = 3
## Escudo erguido durante o ataque dura até a pancada (ela quica nele).
@export var charge_shield_holds: bool = true
## HIT STOP (09-29): no contato o herói CONGELA no quadro da pancada, sem parar o jogo. 0 = sem.
@export_range(0.0, 1.5, 0.05, "suffix:s") var charge_hit_stop: float = 1.0
## ONDA (09-29): o ataque é À DISTÂNCIA — o martelo bate no chão e a onda corre até a torre
## nesse tempo. O dano chega junto com ela. 0 = pancada direta (sem onda).
@export_range(0.0, 1.0, 0.05, "suffix:s") var charge_wave_seconds: float = 0.3
@export_range(4.0, 40.0, 1.0, "suffix:px") var charge_wave_width: float = 30.0
## REBATIDA em PIXEL ART (09-29): folha horizontal de quadros quadrados (PixelLab). Vazio = o
## estouro desenhado por código. Toca uma vez no começo do hit stop, `block_fx_scale` x maior.
@export_file("*.png") var block_fx_sheet: String = "res://FX/defesa/rebatida.png"
@export_range(0.5, 4.0, 0.25, "suffix:x") var block_fx_scale: float = 1.0
@export_range(0.2, 1.5, 0.05, "suffix:s") var block_fx_seconds: float = 0.6
## Projétil em pixel art: quadros por segundo da folha "charge_projectile" do herói.
@export_range(4.0, 24.0, 1.0) var projectile_fps: float = 12.0
@export_range(0.5, 4.0, 0.25, "suffix:x") var projectile_scale: float = 1.0

@export_group("Escudo")
## Mana do ESCUDO (sai na hora, o herói não anda).
@export_range(0, 10, 1) var shield_cost: int = 2
## DEFESA EM PESSOA (09-29): o herói corre na investida (sem parar o tempo) até a torre e segura a
## pancada com o escudo. Desligado = o escudo arremessado de antes. ver docs/notas/towers__tower_guard.md
@export var guard_enabled: bool = true
## Cor do escudo provisório (retângulo) até a arte do PixelLab.
@export var guard_shield_color: Color = Color(0.72, 0.8, 0.92)
## Até quantos segundos ANTES da pancada dá pra tocar DEFESA (6 s de carga - 1,5 = 4,5 s pra decidir).
@export_range(0.0, 5.0, 0.1, "suffix:s") var guard_click_cutoff: float = 1.5
## Nos últimos segundos antes da pancada o defensor TRAVA (nenhuma ação) e sai pra chegar no impacto.
@export_range(0.3, 3.0, 0.1, "suffix:s") var guard_lock_seconds: float = 1.0
## Quanto tempo a torre fica sem tomar dano.
@export_range(1.0, 30.0, 0.5, "suffix:s") var shield_seconds: float = 9.0
## ARREMESSO: o herói faz o golpe e joga o escudo do Bastião do Orc na torre; a aura só
## nasce no pouso. 0 = sem golpe (aura na hora). ver docs/notas/towers__tower_shield_cast.md
@export_range(0.0, 2.0, 0.05, "suffix:s") var cast_swing_seconds: float = 0.7
## Em que ponto do golpe o escudo sai da mão.
@export_range(0.0, 2.0, 0.05, "suffix:s") var cast_throw_at: float = 0.35
## O escudo que voa (o do Bastião do Orc, nível 1). Vazio = sem arremesso.
@export_file("*.tscn") var cast_projectile: String = "res://scenes/Projectiles/Projectile_Torre_Orc_Base1_shield.tscn"
## Onde o escudo nasce, a partir do centro do herói desenhado.
@export var cast_hand_offset: Vector2 = Vector2(0.0, -4.0)
## Ícone do ESCUDO no anel da torre sua.
@export_file("*.png") var shield_icon: String = "res://ui/icones/maiores/buff_armor.png"
## Bolha desenhada (PNG parado). Vazio = sem bolha: quem mostra é o efeito animado abaixo.
@export_file("*.png") var shield_bubble: String = ""
## Tamanho da bolha em células (1.0 = uma célula de largura).
@export_range(0.5, 4.0, 0.05) var shield_bubble_cells: float = 1.5
## Deslocamento da bolha a partir do PÉ da torre (o corpo sobe acima do pé).
@export var shield_bubble_offset: Vector2 = Vector2(0.0, -16.0)
## Transparência da bolha (alfa baixo lê como desligado; não descer demais).
@export_range(0.2, 1.0, 0.05) var shield_bubble_alpha: float = 1.0
## Efeito do escudo na torre enquanto vale — a mesma aura animada do escudo das
## tropas (escolhida pelo usuário 2026-09-26).
@export_file("*.tscn") var shield_fx_scene: String = "res://scenes/Tropas/Shared/ShieldAuraEffect.tscn"
## Onde o efeito fica, a partir do pé da torre, e o tamanho (tropa = 1).
@export var shield_fx_offset: Vector2 = Vector2(0.0, -14.0)
@export_range(0.5, 5.0, 0.1) var shield_fx_scale: float = 1.2
## Pulso da bolha (vezes por segundo).
@export_range(0.0, 4.0, 0.1, "suffix:Hz") var shield_pulse_hz: float = 1.2

@export_group("Escudo agendado")
## Desligado (09-28) = toque sem mana só treme o painel de mana; ligado = volta o agendado.
@export var shield_queue: bool = false
## Tocou sem mana: onde o aviso "ESCUDO EM:" + barra de mana encosta (pé da torre + isto).
## ver docs/notas/ui__board_ring__board_ring.md#escudo-agendado
@export var queue_offset: Vector2 = Vector2(0.0, -58.0)

@export_group("Travas entre ações (09-30)")
## Do aviso até a pancada o dono NÃO vende, envia nem evolui a torre atacada: só a DEFESA responde.
## Desligado = volta a corrida de antes. ver docs/notas/towers__marked_tower_lock.md
@export var marked_tower_lock: bool = true
## Herói no ULT: DEFESA apaga. DEFESA armada: ULT apaga. ver docs/notas/match__action_locks.md
@export var ult_blocks_defense: bool = true
## Atacando: obra/envio esperam a pancada e o ULT apaga. Vender é recusado sem fila.
@export var attack_holds_orders: bool = true
## ULT no meio da obra: ela PAUSA sem perder progresso (antes voltava pra zero ou metade).
@export var ult_keeps_obra: bool = true
## Herói na lane (skill/ULT): carta ATAQUE apaga (antes acendia e virava fila escondida).
@export var attack_needs_free_hero: bool = true

@export_group("Vida")
## Regeneração LENTA em PONTOS: fração da vida de uma torre NÍVEL 1 por segundo (0.01 = 100 s pra
## encher do zero; 0 = sem regeneração). ver docs/notas/towers__tower_health.md#regeneracao
@export_range(0.0, 0.2, 0.0025) var regen_per_second: float = 0.01
## Segundos SEM APANHAR antes de a regeneração começar (cada pancada, até no escudo, zera).
@export_range(0.0, 30.0, 0.5, "suffix:s") var regen_delay_seconds: float = 8.0
## VIDA POR NÍVEL: quantas vidas de nível 1 a torre tem (com attack_damage 0.5: 2/3/4 ataques).
## Evoluir mantém a %. ver docs/notas/towers__tower_health.md#vida-por-nivel
@export_range(0.5, 4.0, 0.25, "suffix:x") var life_lv1: float = 1.0
@export_range(0.5, 4.0, 0.25, "suffix:x") var life_lv2: float = 1.5
@export_range(0.5, 4.0, 0.25, "suffix:x") var life_lv3: float = 2.0

@export_group("Queda")
## Onda + poeira quando a torre chega a zero e vira ruína.
@export_file("*.tscn") var fall_fx: String = "res://scenes/Projectiles/OrcBoulderImpact.tscn"
@export_file("*.tscn") var fall_shockwave: String = "res://scenes/effects/TowerUpgradeShockwave.tscn"

@export_group("IA")
## A IA ataca torre? ver docs/notas/towers__tower_assault.md#ia
@export var ai_attacks: bool = true
## Mana que a IA guarda pro INTERROMPER antes de gastar num ataque.
@export_range(0, 10, 1) var ai_keep_mana: int = 2
## Chance de atacar a cada pensada dela (ai_think_seconds, 2,5 s) quando pode.
@export_range(0.0, 1.0, 0.05) var ai_attack_chance: float = 0.35
## A IA ergue ESCUDO quando você bate numa torre dela?
@export var ai_shields: bool = true
## Chance de defender cada ataque seu (decidida uma vez por ataque).
@export_range(0.0, 1.0, 0.05) var ai_shield_chance: float = 0.6
## Segundos de pancada antes de ela reagir.
@export_range(0.0, 6.0, 0.25, "suffix:s") var ai_shield_delay: float = 1.5
## SABOTAR: nota base da jogada na cabeça da IA (o ATAQUE parte de 42) e a chance por pensada
## da IA simples (heróis sem política). ver docs/notas/towers__tower_sabotage.md#ia
@export_range(0.0, 80.0, 1.0) var ai_sabotage_score: float = 30.0
@export_range(0.0, 1.0, 0.05) var ai_sabotage_chance: float = 0.25
## Chance de DEFENDER uma sabotagem cai este tanto (2 de mana pra segurar 1 é troca ruim).
@export_range(0.0, 1.0, 0.05) var ai_sabotage_shield_drop: float = 0.2

@export_group("Anúncio do ataque")
## 09-29: "o ataque tá muito furtivo... quase SEMPRE eu levo o primeiro hit". O herói
## FALA num balão (o da skill) com o ícone do ATAQUE à esquerda, pros dois verem.
## ver docs/notas/towers__tower_assault_call.md
@export var call_enabled: bool = true
## Frase por herói (curta: a fonte pixel é larga). Inglês em lang_en.gd.
@export var call_lines: Dictionary = {
	"orc": "VAI CAIR!",
	"vampire": "VOU MORDER!",
	"infernal": "VAI QUEIMAR!",
	"slime": "GOSMA NELA!",
	"religiosos": "ARREPENDA-SE!",
	"natureza": "RAIZ NELA!",
	"reino_humano": "PELA COROA!",
}
## Herói sem frase na lista.
@export var call_default: String = "AO ATAQUE!"
@export_range(0.5, 6.0, 0.1, "suffix:s") var call_seconds: float = 2.4
@export_range(16, 32, 1) var call_font_size: int = 18
## Ponta do rabinho a partir do centro do herói (negativo = acima), igual à skill.
@export var call_lift: Vector2 = Vector2(0.0, -44.0)
## CAMINHO do ataque: setinhas correndo do herói até a torre (as da carta ATAQUE) e
## cantos pulsando na torre, na cor de quem ataca. Ligado, o tracejado sai.
@export var trail_enabled: bool = true

@export_group("Barra de vida")
## Barra SEMPRE à vista desde a construção (pedido 2026-09-26). Desligado = só ferida.
@export var bar_always: bool = true
@export var bar_width: float = 36.0
@export var bar_height: float = 7.0
## Distância da barra ao PÉ da torre (centro da célula onde a arte pisa; negativo = pra cima).
@export var bar_offset: Vector2 = Vector2(0.0, -2.0)
@export var bar_border_color: Color = Color(0.05, 0.03, 0.08, 0.95)
@export var bar_track_color: Color = Color(0.18, 0.12, 0.16, 0.9)
@export var bar_low_color: Color = Color(1.0, 0.3, 0.2)

@export_group("Prévia do golpe (10-01)")
## Herói rival CARREGANDO a pancada: o pedaço da vida que ela vai tirar (já com o nível do herói)
## pisca na barra da torre; se derruba, caveirinhas em cima. Defesa armada/escudo = some.
## ver docs/notas/rendering__tower_hit_preview.md
@export var hit_preview_enabled: bool = true
## O pedaço que vai sair pisca entre esta cor e o trilho vazio, nesta frequência.
@export var hit_preview_color: Color = Color("ffe58a")
@export_range(0.5, 8.0, 0.25, "suffix:Hz") var hit_preview_hz: float = 2.5
## Pancada que DERRUBA: quantas caveirinhas em cima da barra (0 = nenhuma).
@export_range(0, 5, 1) var hit_preview_skulls: int = 3
## Tamanho do pixel da caveira (7×7 + contorno), em px de mundo; o pulinho delas, em px.
@export_range(0.5, 3.0, 0.5, "suffix:px") var hit_preview_skull_px: float = 1.0
@export_range(0.0, 6.0, 0.5, "suffix:px") var hit_preview_skull_bob: float = 2.0
## Empurrão fino da fileira (parte de logo acima da barra; negativo = mais pra cima).
@export var hit_preview_skull_nudge: Vector2 = Vector2.ZERO
@export var hit_preview_bone_color: Color = Color("fff4d1")
## Olhos da caveira: acendem nesta cor junto com o pisca da barra.
@export var hit_preview_eye_color: Color = Color("ff6579")
