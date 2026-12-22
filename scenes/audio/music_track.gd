extends Node
class_name MusicTrack

## Uma PLAYLIST nomeada dentro de MusicManager.tscn — mesmo esquema do
## AudioEventProfile (ver audio_event_profile.gd): arraste os arquivos de
## música pelo Inspector, nada de mexer em código pra trocar/adicionar
## faixa. Pedido do usuário 2026-08-24: mais de uma música por contexto
## (ex.: "Partida"), sorteada — quando uma acaba, MusicManager sorteia a
## próxima da lista (ver music_manager.gd/_pick_random_stream).
##
## `musicas` virou Array[String] (caminho) em 2026-09-10, não mais
## Array[AudioStream]: o `ext_resource` prendia o mp3 INTEIRO na RAM desde o
## boot (34 faixas = 75 MB), mesmo problema resolvido em scripts/data/
## lazy_art.gd pra textura. `@export_file` continua dando o mesmo seletor de
## arquivo por linha no Inspector — o fluxo de arrastar o mp3 não mudou.
## ver docs/notas/audio__music_manager.md#musicas-vira-caminho
const LazyAudio := preload("res://scripts/audio/lazy_audio.gd")

@export_category("Música")
@export_file("*.mp3", "*.ogg", "*.wav") var musicas: Array[String] = []
@export_range(-60.0, 6.0, 0.5, "suffix:dB") var volume_db: float = -8.0
## Só controla o que acontece quando a lista tem 1 música só: loop=true
## repete ela; loop=false toca uma vez e para (ver Vitoria/Derrota). Com 2+
## músicas, MusicManager sempre encadeia a próxima sorteada — este campo não
## se aplica nesse caso.
@export var loop: bool = true


## AudioStream do índice `indice` da playlist, carregado sob demanda via
## LazyAudio. Índice fora da faixa devolve null (quem chama já trata null).
func stream_at(indice: int) -> AudioStream:
	if indice < 0 or indice >= musicas.size():
		return null
	return LazyAudio.stream(musicas[indice])
