extends RefCounted
## Cena nova não deve herdar arte apenas porque a anterior já a exibiu. Este é
## o inventário pequeno e explícito dos caches estáticos visuais do projeto.
## Não tenta "forçar" o cache interno do Godot: referências de nós já mortos e
## caches nossos são o que pode, com segurança, ser solto nesta fronteira.

const LazyArt := preload("res://scripts/data/lazy_art.gd")
const PixelWordFont := preload("res://scripts/ui/pixel_word_font.gd")
const GameLogo := preload("res://scripts/ui/kit/game_logo.gd")
const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")
const OptionIcon := preload("res://scripts/ui/options/option_icon.gd")
const HeroUltimateButtonFx := preload("res://scripts/ui/hero_ultimate_button_fx.gd")
const RitualTypeGlyph := preload("res://scripts/rendering/ritual_type_glyph.gd")
const RitualStateGlyph := preload("res://scripts/rendering/ritual_state_glyph.gd")
const CoreStatusPip := preload("res://scripts/rendering/core_status_pip.gd")
const CoreHitbox := preload("res://scripts/match/core_hitbox.gd")


## Title, seleção e BUILDS já saíram da árvore quando isto roda. Só os dados
## que precisam sobreviver para montar a próxima partida ficam em MatchConfig;
## nenhuma textura, cena ou widget de menu é preservado.
static func release_menu_art() -> void:
	LazyArt.debug_cache_report("menu antes de liberar")
	LazyArt.release()
	PixelWordFont.release_cache()
	GameLogo.release_cache()
	UIKit.release_cache()
	OptionIcon.release_cache()
	print("[SceneArtLifecycle] caches de título/seleção/BUILDS liberados")


## Idem para a partida. É chamado pela tela de loading de saída, já sem os
## nós do tabuleiro, para a próxima tela não herdar sprites, cenas lazy ou
## texturas geradas por HUD/rituais.
static func release_match_art() -> void:
	LazyArt.debug_cache_report("partida antes de liberar")
	LazyArt.release()
	PixelWordFont.release_cache()
	HeroUltimateButtonFx.release_cache()
	RitualTypeGlyph.release_cache()
	RitualStateGlyph.release_cache()
	CoreStatusPip.release_cache()
	CoreHitbox.forget()
	print("[SceneArtLifecycle] caches da partida liberados")
