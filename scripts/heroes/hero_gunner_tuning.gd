@tool
extends Resource
class_name HeroGunnerTuning
## hero_gunner_tuning.gd — os números do ATIRADOR (ver
## scripts/heroes/hero_gunner.gd), o ultimate de LOJA em que o herói entra
## como unidade de ALCANCE em vez de porrada.
## Instância padrão em res://tuning/hero_gunner_tuning.tres.
## ver docs/notas/heroes__hero_gunner.md#tuning

@export_group("Liga/desliga")
## Desligado, quem comprou volta a receber o ultimate normal (o herói melee).
@export var enabled: bool = true

@export_group("A unidade")
## Vida em cima da que ele teria como ALCANCE nível 4. Atirador é de vidro por
## natureza: quem chega nele deve levar vantagem, senão ele vira o melee com
## alcance de brinde.
@export_range(0.25, 3.0, 0.05, "suffix:x o atirador") var hp_mult: float = 0.8
## Velocidade de marcha em cima da tropa. Ele anda ATRÁS da linha, então um
## pouco mais devagar que o herói melee (1,15x) mantém ele coberto.
@export_range(0.2, 3.0, 0.05, "suffix:x a tropa") var speed_mult: float = 0.95

@export_group("A posição")
## Ele entra na ESCOLTA do alcance (TroopEscort: atirador anda atrás da linha
## e espera o melee)? DESLIGADO por padrão — com a escolta ligada ele fica
## protegido atrás de tudo e o inimigo nunca o alcança, que foi a queixa do
## primeiro playtest ("parece que estão ignorando ele"). Sem escolta ele para
## na PRÓPRIA distância de tiro, no meio da briga, e quem quiser calá-lo tem
## que ir até lá.
## ver docs/notas/heroes__hero_gunner.md#escolta
@export var uses_escort: bool = false

@export_group("O tiro")
## O PROJÉTIL. Vazio = o mesmo do atirador do exército dele (o Caçador do Orc,
## o Diabrete do Infernal…), que é o que o jogo já sabe desenhar. Aponte aqui
## um .tscn de scenes/Projectiles pra ele ter tiro próprio.
## ver docs/notas/heroes__hero_gunner.md#projetil
@export_file("*.tscn") var projectile_path: String = ""

@export_group("O preço")
## Ele NÃO pontua no núcleo — é a troca do item: dá suporte a virada inteira
## em vez de cobrar a chegada. Ligar isto devolve a pontuação e o item vira
## buff puro; existe só pra medir.
@export var scores_on_core: bool = false
