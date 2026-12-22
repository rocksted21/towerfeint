extends Resource
class_name TurnZeroEntry
## turn_zero_entry.gd — UMA face do caça-níquel do TURNO ZERO (ver
## turn_zero_system.gd), 2026-09-03.
## ver docs/notas/match__turn_zero__turn_zero_entry.md#cabecalho

## Chave lida pelo código pra ligar/desligar o sistema correspondente.
## ver docs/notas/match__turn_zero__turn_zero_entry.md#id
@export var id: String = ""

## Nome curto que aparece dentro do rolo. MAIÚSCULAS e sem acento de
## propósito: a fonte pixel do jogo desenha melhor assim no tamanho do rolo.
@export var label: String = ""

## A regra inteira, em ~5 palavras, no rodapé do rolo quando ele trava.
@export var rule: String = ""

## Frase do letreiro que cruza a tela no momento do resultado. Vazio = usa
## `label`.
@export var banner: String = ""

## PNG opcional pra face (16x16 ou 32x32, pixel art).
## ver docs/notas/match__turn_zero__turn_zero_entry.md#bloco-3
@export_file("*.png") var icon_path: String = ""

## Peso do sorteio. 2.0 sai o dobro das vezes de 1.0. Zero (ou `enabled`
## desmarcado) tira a face do rolo.
@export_range(0.0, 10.0, 0.5) var weight: float = 1.0

## Desmarcar tira a face do sorteio E do desenho do rolo — é como uma face
## futura fica guardada no .tres sem entrar no jogo antes da hora.
@export var enabled: bool = true
