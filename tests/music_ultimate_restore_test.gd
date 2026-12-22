extends Node
## Faixas curtas de teste: usa os players reais e o finished natural, sem MP3.
class TestManager extends "res://scenes/audio/music_manager.gd":
	var role := ""
	func _net_music_role() -> String:
		return role
	func _connect_net() -> void:
		pass
	func _load_settings() -> void:
		pass

class TestTrack extends MusicTrack:
	var duration := 0.3
	func stream_at(_index: int) -> AudioStream:
		var stream := AudioStreamWAV.new()
		stream.mix_rate = 8000
		stream.format = AudioStreamWAV.FORMAT_8_BITS
		var samples := PackedByteArray()
		samples.resize(int(duration * 8000))
		stream.data = samples
		return stream

var music: TestManager
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func add_track(parent: Node, track_name: String, duration: float, repeats: bool) -> void:
	var track := TestTrack.new()
	track.name = track_name
	track.duration = duration
	track.musicas = ["synthetic"]
	track.loop = repeats
	parent.add_child(track)

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout

func _ready() -> void:
	music = TestManager.new()
	for player_name in ["PlayerA", "PlayerB"]:
		var player := AudioStreamPlayer.new()
		player.name = player_name
		music.add_child(player)
	add_child(music)
	music._audio_unlocked = true
	add_track(music, "Partida_Calma", 10.0, true)
	add_track(music, "Menu", 10.0, true)
	add_track(music, "Ult", 0.3, false)
	add_track(music, "Hino", 0.3, true)
	var group := Node.new()
	group.name = "Herois"
	music.add_child(group)
	var hero := Node.new()
	hero.name = "Test"
	group.add_child(hero)
	add_track(hero, "Ultimate", 0.3, false)

	music.play_match_start()
	await wait(0.9)
	for track_name in ["Ult", "Hino"]:
		music.begin_ultimate_stinger(track_name)
		await wait(0.55)
		check(music._current_track_name == "Partida_Calma" and music._active_player.playing, "Solo did not restore after " + track_name)
	music.begin_ultimate_stinger("Ult")
	await wait(0.1)
	music.begin_ultimate_stinger("Hino")
	await wait(0.55)
	check(music._current_track_name == "Partida_Calma" and music._active_player.playing, "Consecutive ultimates lost original background")
	music.begin_ultimate_stinger("Missing")
	check(music._current_track_name == "Partida_Calma" and music._active_player.playing, "Missing ultimate silenced background")
	music.begin_ultimate_stinger("Ult")
	music.play("Menu")
	await wait(0.55)
	check(music._current_track_name == "Menu" and music._active_player.playing and not music._ultimate_active, "Old ultimate stole menu music")

	music.play_match_start()
	music.role = "client"
	music.begin_ultimate_stinger("Ult")
	await wait(2.1)
	check(music._current_track_name == "Partida_Calma" and not music._ultimate_active, "Delayed client playback did not restore context")
	await wait(1.7)
	check(music._active_player.playing, "Client stayed silent after fallback")
	music._on_net_music("Herois/Test/Ultimate", 0)
	await wait(0.55)
	check(music._current_track_name == "Partida_Calma" and not music._ultimate_active, "Host-only ultimate did not restore client context")
	music._on_net_music("Partida_Calma", 0)
	check(music._active_player.playing, "Host restore did not start music")
	music._on_net_music("Herois/Test/Ultimate", 0)
	music._on_net_music("Menu", 0)
	await wait(0.55)
	check(music._current_track_name == "Menu" and music._active_player.playing and not music._ultimate_active, "Stale network ultimate stole replacement track")
	print("Music ultimate restore: ", failures, " failures")
	music._player_a.stop()
	music._player_b.stop()
	music.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if failures else 0)
