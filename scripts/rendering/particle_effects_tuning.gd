extends Resource
class_name ParticleEffectsTuning
## Ajustes centrais de partículas (2026-09-15). O dicionário usa chaves
## "cena.tscn::Caminho/Do/Emitter": -1 herda o valor da cena; 0 desliga só
## aquele emissor; qualquer inteiro positivo substitui o amount da cena.
## ver docs/notas/rendering__particle_effects_tuning.md#cabecalho

@export_group("Controle automático")
## Estado inicial do botão global; depois o botão salva a preferência em user://.
@export var particles_enabled_by_default: bool = true
@export var adaptive_quality_enabled: bool = true
@export_range(0.25, 10.0, 0.25, "suffix:s") var sample_seconds: float = 2.0
@export_range(1.0, 60.0, 1.0, "suffix:fps") var drop_fps: float = 22.0
@export_range(1.0, 120.0, 1.0, "suffix:fps") var recover_fps: float = 45.0
@export_range(1, 10, 1) var bad_samples_to_drop: int = 2
@export_range(1, 60, 1) var good_samples_to_recover: int = 10
@export_range(0.1, 1.0, 0.05, "suffix:x") var reduced_amount_multiplier: float = 0.5

@export_group("Amount por emissor")
## Chave estável por cena e caminho do nó. -1 mantém o amount original da cena;
## 0 desliga o emissor; valor positivo define o novo amount.
@export var amount_overrides: Dictionary[String, int] = {}


func amount_for(key: String, scene_amount: int) -> int:
	var configured: int = int(amount_overrides.get(key, -1))
	return scene_amount if configured < 0 else configured
