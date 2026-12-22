@tool
extends Resource
class_name HeroMaestroTuning
## hero_maestro_tuning.gd — os números do MAESTRO (ver
## scripts/heroes/hero_maestro.gd), o ultimate de LOJA em que o herói desce,
## PARA na lane e rege uma torre da própria faixa em vez de marchar.
## Instância padrão em res://tuning/hero_maestro_tuning.tres.
## ver docs/notas/heroes__hero_maestro.md#tuning

@export_group("Liga/desliga")
## Desligado, quem comprou o MAESTRO volta a receber o ultimate normal (o
## herói marchando). É a chave de segurança pra tirar o item do ar sem mexer
## na loja.
@export var enabled: bool = true

@export_group("As torres inimigas")
## Quantas torres inimigas da faixa ele toma de uma vez, sorteadas (2026-09-30:
## era 1 só, "muito fraco"). Com menos que isso na metade, toma as que houver.
@export_range(1, 5, 1, "suffix:torres") var tower_count: int = 3
## ELA PASSA A ATIRAR PRA ELE enquanto ele estiver vivo ali: a torre troca de
## dono, mira as tropas de quem a construiu, e volta pro dono original no
## instante em que ele cai. Desligado, ela só fica CALADA (o selo do Surto),
## que foi a primeira versão — "tá só desligando a torre, não tá fazendo ela
## atacar" (usuário, 2026-09-21).
@export var steal_tower: bool = true
## Só com `steal_tower` DESLIGADO: quantas viradas de selo ele carimba na
## torre a cada varredura. O selo é
## descontado por virada (tower_arcane_events), e renovar de meio em meio
## segundo é o que mantém ela calada enquanto ele está lá — 1 basta; 2 dá
## folga pra uma virada virar no meio da varredura.
@export_range(1, 4, 1, "suffix:viradas") var silence_beats: int = 2
## Folga, em células, pra ele PARAR na frente da torre em vez de em cima dela.
@export_range(0.1, 1.5, 0.05, "suffix:células") var stop_slack_cells: float = 0.45
## Chegando, ele ENCOSTA na torre: sobe (ou desce) até a beirada da faixa que
## fica de frente pra zona dela — o mais perto que dá sem sair da lane, ~1
## grid. Desligado, ele para na altura em que estava marchando.
@export var hold_steps_to_edge: bool = true
## Quanto dura esse passo até a beirada. É curto de propósito: é um passo, não
## uma segunda caminhada.
@export_range(0.05, 2.0, 0.05, "suffix:s") var hold_step_seconds: float = 0.35

@export_group("O herói")
## Casa -> centro -> faixa, antes da marcha até as torres.
@export_range(0.2, 3.0, 0.05, "suffix:s") var entry_seconds: float = 1.1
## Marcha do Maestro, que atravessa sem entrar nas brigas.
@export_range(1.0, 3.0, 0.05, "suffix:x a tropa") var travel_speed_mult: float = 1.8
## Vida em cima da que ele já teria como tropa nível 4 (ver
## HeroLaneUnitTuning.hp_mult). Ele atravessa o campo e para de pé em
## território inimigo — este é o botão pra compensar isso sem mexer no
## ultimate normal.
@export_range(0.5, 4.0, 0.05, "suffix:x a entrada") var hp_mult: float = 1.35

@export_group("O traço de luz")
## O arco elétrico (scenes/events/conexao_evento.tscn, o mesmo da relíquia)
## ligando a torre ao herói. Desligado, ninguém vê quem está regendo quem.
@export var link_enabled: bool = true
## O arco sai na cor do herói (HeroUltimates.color_for). Desligado, fica
## branco como o do evento de mapa.
@export var link_uses_hero_color: bool = true
## Altura da ponta no lado do herói: o corpo dele tem ~64px e o pé fica na
## posição da tropa, então o arco precisa subir pro tronco.
@export_range(-48.0, 12.0, 1.0, "suffix:px") var link_hero_lift_px: float = -20.0

@export_group("A plaquinha DOMINADA")
## Texto curto ("DOMINADA") em cima de UMA das torres tomadas: o adversário
## pode nunca ter visto o ultimate, e o raio sozinho não explica. As outras se
## denunciam pela barra de vida, que troca de dono.
@export var seal_enabled: bool = true
@export_range(6, 24, 1, "suffix:px") var seal_font_size: int = 12
## Altura da plaquinha em relação à torre (negativo = pra cima).
@export_range(-80.0, 0.0, 1.0, "suffix:px") var seal_lift_px: float = -30.0

@export_group("O aviso na torre")
## A torre pulsa na cor do herói enquanto está calada. É o que responde "qual
## delas?" sem texto nenhum na tela.
@export var tower_pulse_enabled: bool = true
## Ida e volta do pulso.
@export_range(0.2, 3.0, 0.05, "suffix:s") var tower_pulse_seconds: float = 0.9
## Quanto da cor do herói entra no pulso (0 = nada, 1 = a torre inteira vira a
## cor dele).
@export_range(0.0, 1.0, 0.05) var tower_pulse_strength: float = 0.55

@export_group("A pose")
## A pose dele enquanto segura a torre. "maestro" é a animação NOVA (a criar no
## PixelLab, `maestro_side` na cena de cada herói); enquanto ela não existe,
## "attack" é o que mais parece um herói canalizando — "idle" faz ele parecer
## travado, que foi a primeira queixa do usuário (2026-09-21).
## ver docs/notas/heroes__hero_maestro.md#pose
@export_enum("attack", "maestro", "idle") var pose_mode: String = "attack"

@export_group("A varredura")
## Segundos entre as conferências (torre vendida, capturada, calada, herói
## morto). Nunca por quadro — regra do projeto.
@export_range(0.1, 3.0, 0.05, "suffix:s") var sweep_seconds: float = 0.5
