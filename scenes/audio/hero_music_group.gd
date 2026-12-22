extends Node
class_name HeroMusicGroup
## hero_music_group.gd — agrupa TODOS os hinos de UM herói (o padrão + as
## variantes) debaixo de um nó só em MusicManager.tscn ("Herois/Zarak",
## "Herois/Gorlas"...), com UM controle de volume no Inspector que sobe/desce
## o dB das músicas TODAS daquele herói de uma vez — pedido do usuário
## 2026-09-02, depois de eu ter deixado as 17 faixas soltas direto na raiz da
## cena ("que bagunça").
##
## Puramente um contêiner + 1 número. Quem lê `volume_offset_db` é
## MusicManager._play_random_from_playlist: soma este valor ao `volume_db`
## PRÓPRIO do MusicTrack que está tocando (ver music_track.gd) — cada faixa
## continua podendo ter seu volume individual ajustado também, este aqui é só
## o "empurrão" do grupo inteiro.
@export_range(-24.0, 24.0, 0.5, "suffix:dB") var volume_offset_db: float = 0.0
