class_name Lang
extends RefCounted
## lang.gd — idioma do jogo (PORTUGUÊS / ENGLISH). O texto-fonte continua em
## português no código; o inglês sai de lang_en.gd pelo TranslationServer, e
## todo Label/Button já se traduz sozinho. Texto desenhado à mão (_draw) passa
## por Lang.t(). Escolha salva em user://lang.cfg; página IDIOMA nas Opções.
## ver docs/notas/ui__lang__lang.md#cabecalho

const SETTINGS_PATH := "user://lang.cfg"
const PT := "pt"
const EN := "en"
## Ordem da página IDIOMA. Cada língua escrita nela mesma: quem não lê
## português acha o ENGLISH.
const CHOICES := [PT, EN]
const NAMES := {PT: "PORTUGUÊS", EN: "ENGLISH"}
const TranslationScript := preload("res://scripts/ui/lang/lang_translation.gd")
const TableEn := preload("res://scripts/ui/lang/lang_en.gd")

static var _code := ""
static var _english := false
static var _translation: Translation = null

## Chamado uma vez pelo DisplaySettings._ready. Sem escolha salva, segue a
## língua do aparelho (português -> PT; qualquer outra -> EN).
## ver docs/notas/ui__lang__lang.md#boot
static func boot() -> void:
	if not _code.is_empty():
		return
	var saved := ""
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		saved = str(cfg.get_value("lang", "code", ""))
	if not CHOICES.has(saved):
		saved = PT if OS.get_locale_language() == PT else EN
	_apply(saved)

static func code() -> String:
	boot()
	return _code

static func is_english() -> bool:
	return _english

static func set_language(new_code: String) -> void:
	if not CHOICES.has(new_code) or new_code == _code:
		return
	_apply(new_code)
	var cfg := ConfigFile.new()
	cfg.set_value("lang", "code", new_code)
	cfg.save(SETTINGS_PATH)

## Pro texto que não passa por Label (draw_string, glifo a glifo). Em
## português devolve o próprio texto sem custo nenhum.
static func t(text: String) -> String:
	if not _english or text.is_empty():
		return text
	return String(TranslationServer.translate(text))

static func _apply(new_code: String) -> void:
	_code = new_code
	_english = new_code == EN
	if _english:
		if _translation == null:
			var built = TranslationScript.new()
			built.setup(TableEn.TABLE)
			_translation = built
		TranslationServer.add_translation(_translation)
	elif _translation != null:
		TranslationServer.remove_translation(_translation)
	# Troca de locale avisa todo nó (NOTIFICATION_TRANSLATION_CHANGED): os
	# rótulos abertos trocam de língua na hora.
	TranslationServer.set_locale(new_code)
