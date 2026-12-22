extends Resource
class_name HeroHomeTaskTuning
## hero_home_task_tuning.gd — os números do +MANA (MEDITAR) e do +OURO (MINERAR), ver
## hero_home_task.gd. Instância padrão em res://tuning/hero_home_task_tuning.tres.
## ver docs/notas/heroes__base__hero_home_task.md#cabecalho

## Desliga os dois botões e as duas ações de uma vez.
@export var enabled: bool = true

@export_group("+MANA (meditar)")
@export_range(1.0, 30.0, 0.5, "suffix:s") var meditate_seconds: float = 10.0
## Quantas vezes mais rápido a mana enche meditando (2 = dobrado).
@export_range(1.0, 5.0, 0.25) var meditate_regen_mult: float = 2.0
## Mana encheu antes do prazo: a meditação acaba sozinha.
@export var meditate_ends_when_full: bool = true
## PRESO NO CAST (10-01, "ou ouro ou ficar preso nele... com um cast"): meditando nada sai —
## ATAQUE, DEFESA, SKILL, ULT, obra. É o custo que o rival LÊ pela barra. ver #preso
@export var meditate_locks_hero: bool = true
## Preso, mas a DEFESA ainda sai (e quebra a meditação). Desligado = preso de verdade.
@export var meditate_allows_defense: bool = false
## Só medita com pelo menos 1 torre construída (10-02: "senão vira cheat" — sem torre não há o
## que o rival punir). O toque sem torre avisa `no_tower_text` em cima do herói.
@export var meditate_needs_tower: bool = true
@export var no_tower_text: String = "ERGA 1 TORRE"
## Custo em OURO no toque (0 = sem; a outra opção que ele deu). A carta mostra a moeda.
@export_range(0, 100, 5) var meditate_gold_cost: int = 0

@export_group("+OURO (minerar)")
@export_range(1.0, 30.0, 0.5, "suffix:s") var mine_seconds: float = 10.0
## Ouro que cai no FIM da mineração (interrompeu antes = nada, e a mana paga não volta).
@export_range(0, 100, 1) var mine_gold: int = 10
## Custo em mana, pago no toque e mostrado na carta (10-01: "é só colocar o custo de 1 de mana").
@export_range(0, 5, 1) var mine_mana_cost: int = 1
## Mana enchendo enquanto minera (1 = normal; o custo já é a mana paga no toque).
@export_range(0.0, 1.0, 0.05) var mine_regen_mult: float = 1.0

@export_group("Efeito no herói (provisório, por código)")
## RÓTULO junto da barra de cast (10-01, "embaixo da barrinha deveria dizer MEDITANDO").
## Vazio = sem rótulo (o +OURO nasce sem; "MINERANDO" se quiser). Corpo em px de MUNDO (×2 na tela).
@export var meditate_label: String = "MEDITANDO"
@export var mine_label: String = ""
@export_range(6, 16, 1, "suffix:px") var label_size: int = 9
## O RIVAL vê nas TORRES de quem medita (10-02: "melhor colocar nas torres... fica mais intuitivo
## de atacar"): piscando e contando os segundos (%d) que AINDA dá pra sair e pegar sem defesa
## (10-03: era "EXPOSTA"; o tempo do golpe já vem descontado). Vazio = sem aviso nas torres.
@export var exposed_label: String = "SEM DEFESA %ds"
## Altura do aviso acima do pé da torre (px de mundo).
@export_range(0.0, 80.0, 1.0, "suffix:px") var exposed_lift: float = 30.0
@export var exposed_color: Color = Color("ff6b4a")
@export_range(0.5, 6.0, 0.25, "suffix:Hz") var exposed_blink_hz: float = 2.0
## Carta tocada com o herói PRESO: "Erro" + o rótulo treme e fica vermelho por este tempo.
@export_range(0.1, 2.0, 0.05, "suffix:s") var refuse_seconds: float = 0.5
@export var refuse_color: Color = Color("d74755")
## Barra de CAST do lado do campo (azul embaixo dos pés, vermelho em cima da cabeça), px de mundo.
@export var cast_bar_size: Vector2 = Vector2(30.0, 4.0)
@export_range(0.0, 20.0, 1.0, "suffix:px") var cast_bar_gap: float = 4.0
## Meditando: quanto ele sobe do chão e o balanço da flutuação (px de mundo).
@export_range(0.0, 20.0, 0.5, "suffix:px") var levitate_px: float = 6.0
@export_range(0.0, 8.0, 0.25, "suffix:px") var levitate_bob_px: float = 1.5
@export_range(0.1, 3.0, 0.05, "suffix:Hz") var levitate_bob_hz: float = 0.8
@export var meditate_color: Color = Color(0.45, 0.75, 1.0, 1.0)
## Aura atrás do corpo (raio em px de mundo) e quantas faíscas sobem.
@export_range(4.0, 40.0, 1.0, "suffix:px") var aura_radius: float = 16.0
@export_range(0, 12, 1) var meditate_sparks: int = 6
## Minerando: marteladas por segundo e o quanto ele afunda em cada uma.
@export_range(0.5, 4.0, 0.1, "suffix:Hz") var mine_strike_hz: float = 2.2
@export_range(0.0, 6.0, 0.25, "suffix:px") var mine_dip_px: float = 2.5
@export var mine_color: Color = Color(1.0, 0.82, 0.3, 1.0)
@export_range(0, 12, 1) var mine_sparks: int = 5
