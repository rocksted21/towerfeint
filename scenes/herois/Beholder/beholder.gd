extends CharacterBody2D
class_name Beholder

## Configuração visual do Beholder para o Arcane Feint.
## Esta cena não depende mais do player.gd legado, que exigia autoloads
## inexistentes neste projeto e impedia o Inspector de carregar.

@export_category("Ataque à Distância")
## Escolha no Inspector uma cena de res://scenes/Projectiles.
@export var projectile_scene: PackedScene = preload("res://scenes/Projectiles/Projectile_StaffInicial.tscn")
