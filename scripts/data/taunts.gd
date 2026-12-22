extends RefCounted
## taunts.gd — quarto pedaço tirado do arcane_feint_match.gd (2026-08-21,
## continuação do refactor pra desinchar o arquivo gigante). Só TEXTO puro
## — bancos de frase de provocação — nenhuma lógica (ver _pick_taunt em
## arcane_feint_match.gd, que sorteia sem repetir a última escolha do MESMO
## banco).
## ver docs/notas/data__taunts.md#cabecalho

## Provocações do INTERROMPER que acerta um blefe (ver _mark_cancelled_ritual): um…
## ver docs/notas/data__taunts.md#bluff-cancel-taunts
const BLUFF_CANCEL_TAUNTS := [
	"ERA FEINT!",
	"MORDEU A ISCA!",
	"OBRIGADO PELOS 30!",
	"PAGOU PRA VER!",
	"CAIU FEINTINHO!",
	"NADA AQUI KKK",
]
## Provocação espelhada: o FEINT termina sem ninguém cancelar (ver
## _complete_project) — quem NÃO mordeu a isca é que ri agora, do blefador que
## torrou ouro numa isca que ninguém comeu.
const BLUFF_SURVIVED_TAUNTS := [
	"NÃO CAÍ NESSA!",
	"VI DE LONGE KKK",
	"BLEFOU À TOA!",
	"GASTOU À TOA!",
	"NÃO COMPRO!",
]
