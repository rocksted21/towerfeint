extends Node
class_name AudioEventProfile

## Perfil reutilizavel para eventos de herois, tropas e interface.
@export_multiline var descricao: String = "Som deste evento."
@export_category("Som")
@export var som: AudioStream
## Versão em inglês (Falas de herói). Vazio = toca o "som" em qualquer idioma.
## AudioManager.profile_sound escolhe pelo Lang.is_english().
@export var som_en: AudioStream
@export_range(-60.0, 6.0, 0.5, "suffix:dB") var volume_db: float = -12.0
	
