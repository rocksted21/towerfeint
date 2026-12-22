class_name FeintVocabulary
extends RefCounted
## feint_vocabulary.gd — A PALAVRA do blefe, num lugar só.
## ver docs/notas/ui__feint_vocabulary.md#cabecalho
const VERB := "MENTIR"

## "MENTIR" sozinho, ou "MENTIR: CAPTURAR" com o complemento. Infinitivo no
## complemento de propósito — é o mesmo tom de REVEAL_VERBS
## (arcane_feint_match.REVEAL_VERBS: "CAPTURAR TORRE", "EVOLUIR TORRE").
static func action(suffix: String = "") -> String:
	return VERB if suffix.is_empty() else "%s: %s" % [VERB, suffix]

## Rótulo de botão de menu com o preço em moeda no fim, no formato que o resto
## do menu de contexto já usa.
static func menu_label(suffix: String, cost: int) -> String:
	return "%s  •  %d" % [action(suffix), cost]
