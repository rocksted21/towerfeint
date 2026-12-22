extends Resource
class_name ActionHintsTuning
## action_hints_tuning.gd — DICAS DE AÇÃO (2026-09-28): DEFENDA / ATAQUE /
## CAPTURE / EVOLUA em cima da torre, com o custo desenhado. Somem de vez
## depois que o jogador faz a ação uma vez. Instância em res://tuning/action_hints_tuning.tres.
## ver docs/notas/ui__action_hints__action_hints.md#cabecalho

## A CHAVE: desligado = nenhuma dica.
@export var enabled: bool = true

@export_group("Memória")
## Desligado (padrão): as 4 dicas voltam em TODA partida; fez a ação, some só até o fim dela.
## Ligado: lembra entre partidas quem já fez cada ação (arquivo no aparelho).
@export var remember: bool = false
## TESTE: marque pra esquecer tudo ao começar a partida (as 4 voltam).
@export var forget_on_start: bool = false

@export_group("Ritmo")
## Segundos de partida (mundo andando) antes da 1ª dica periódica.
@export_range(0.0, 120.0, 1.0, "suffix:s") var first_delay: float = 15.0
## Folga entre uma dica periódica e a próxima (dicas diferentes).
@export_range(2.0, 180.0, 1.0, "suffix:s") var gap_seconds: float = 5.0
## Depois que sai da tela, em quanto tempo a MESMA dica volta, se o jogador ainda não fez a ação.
@export_range(5.0, 180.0, 1.0, "suffix:s") var repeat_seconds: float = 20.0
## Quanto tempo a dica periódica fica de pé.
@export_range(1.0, 20.0, 0.5, "suffix:s") var show_seconds: float = 6.0
@export_range(0.05, 1.0, 0.05, "suffix:s") var fade_seconds: float = 0.25

@export_group("Textos")
@export var defend_text: String = "DEFENDA"
@export var attack_text: String = "ATAQUE"
@export var capture_text: String = "CAPTURE"
@export var evolve_text: String = "EVOLUA"

@export_group("Cores")
@export var defend_color: Color = Color("9cc4ff")
@export var attack_color: Color = Color("ff6a5a")
@export var capture_color: Color = Color("ffd36b")
@export var evolve_color: Color = Color("7dff9a")

@export_group("Caixa")
@export_range(10, 32, 1) var font_size: int = 18
@export_range(4.0, 24.0, 1.0) var pad: float = 10.0
## Largura de cada pip de mana no custo.
@export_range(6.0, 30.0, 1.0) var pip_width: float = 14.0
@export_range(4.0, 16.0, 1.0) var pip_height: float = 9.0
@export_range(8.0, 32.0, 1.0) var coin_size: float = 16.0
