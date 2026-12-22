extends Resource
class_name RevealSkipButtonTuning
## reveal_skip_button_tuning.gd — os números do botão de PULAR A REVELAÇÃO
## (ver scripts/ui/reveal_skip_button.gd) num Resource editável pelo Inspector,
## regra do projeto. Instância padrão em
## res://tuning/reveal_skip_button_tuning.tres.
## ver docs/notas/ui__reveal_skip_button_tuning.md#cabecalho

@export var enabled: bool = true

## O que está escrito. Curto de propósito: a placa tem a largura da cabeça de
## um herói, e um verbo já diz tudo — quem chegou aqui está vendo a revelação
## correr.
@export var label: String = "PASSAR"
## Corpo da fonte em px. Inteiro obrigatoriamente (Press Start 2P é pixel de
## verdade, ver nameplate_text.gd) — meio pixel de corpo borra a letra.
@export_range(6, 24, 1) var glyph_height: float = 10.0
## Folga entre a letra e a moldura.
@export var padding: Vector2 = Vector2(10.0, 6.0)
## Folga fina entre o pé do botão e a LINHA DE BASE do nome (que é onde ele
## mora desde 2026-09-07). Ajuste fino: zero já o deixa exatamente na faixa da
## palavra, que foi o lugar pedido.
@export_range(-20.0, 20.0, 1.0) var gap_above_plate: float = 0.0
## Quanto ele nasce ABAIXO do lugar final e sobe deslizando na entrada.
@export_range(0.0, 30.0, 1.0) var slide_in: float = 6.0

@export_group("Moldura")
@export_range(0.0, 12.0, 0.5) var corner_radius: float = 5.0
@export_range(0.0, 4.0, 0.5) var border_width: float = 2.0
## Quanto a moldura puxa da cor do TIME pra cor de "pronto". 0 = cor de time
## pura (igual à plaquinha de ouro), 1 = ouro puro.
@export_range(0.0, 1.0, 0.05) var border_tint: float = 0.35
@export var background_color: Color = Color(0.06, 0.07, 0.12, 0.92)
@export var ready_color: Color = Color(1.0, 0.85, 0.35, 1.0)
@export var shadow_offset: Vector2 = Vector2(0.0, 2.0)

@export_subgroup("Aceso (só no hover/clique)")
## A LUZ é a mesma receita dos botões do menu e da seleção de herói (ver o bloco…
## ver docs/notas/ui__reveal_skip_button_tuning.md#bloco-2
@export_range(0.0, 1.0, 0.05) var hover_border_lift: float = 0.55
## Quanto o fundo escuro vira a cor acesa (UIKit chama isso de FILL_HOVER_MIX).
@export_range(0.0, 1.0, 0.05) var hover_fill_mix: float = 0.6
## A cor acesa parte da cor do TIME; isto é o quanto ela puxa pro ouro antes de
## entrar no fundo. 0 = cor de time pura.
@export_range(0.0, 1.0, 0.05) var hover_glow_tint: float = 0.4
## O REFLEXO por dentro da borda de cima: altura em px e força.
@export_range(0.0, 12.0, 0.5) var hover_sheen_height: float = 3.0
@export_range(0.0, 1.0, 0.05) var hover_sheen_alpha: float = 0.3
## Quanto a letra puxa pro branco.
@export_range(0.0, 1.0, 0.05) var hover_ink_lift: float = 0.5
@export_range(0.5, 30.0, 0.5) var hover_attack: float = 12.0
@export_range(0.5, 30.0, 0.5) var hover_release: float = 7.0
## O POP: quanto o botão CRESCE no hover e ENCOLHE no toque.
## ver docs/notas/ui__reveal_skip_button_tuning.md#bloco-3
@export_range(1.0, 1.4, 0.01) var hover_scale: float = 1.11
@export_range(0.7, 1.0, 0.01) var press_scale: float = 0.90

@export_subgroup("Pulso parado (chamando o dedo)")
## O botão PARADO respira (2026-09-07, pedido do usuário: "deve ficar pulsando de leve…
## ver docs/notas/ui__reveal_skip_button_tuning.md#bloco-4
@export_range(1.0, 1.15, 0.01) var idle_pulse_scale: float = 1.12
## Batidas por segundo. ~0,8 Hz é ritmo de respiração; acima de 1,5 vira
## piscada nervosa.
@export_range(0.0, 3.0, 0.05) var idle_pulse_speed: float = 1.0
## Quanto o miolo acende no pico do pulso, na mesma receita do hover
## (hover_fill_mix) só que numa fração dela — o pulso é um aceno, não a luz.
@export_range(0.0, 0.5, 0.01) var idle_pulse_glow: float = 0.30

@export_group("Canto (tela sem dock)")
## Com o anel ligado o PASSAR mora no canto de baixo à ESQUERDA, a vaga do
## ULTIMATE (que só existe no combate) — longe do toque do herói (EMOTE).
## Desligado = volta pra baixo da plaquinha de ouro. ver docs/notas/ui__reveal_skip_button_tuning.md#canto
@export var corner_in_ring: bool = true
## Distância da borda esquerda e da de baixo, em pixel de TELA. 10 = fora da
## moldura-relógio da janela (recuo 3 + traço 5), que passa rente à borda.
@export var corner_margin: Vector2 = Vector2(10.0, 16.0)
## Corpo da letra no canto, em pixel de TELA (piso de botão: 18).
@export_range(16, 28, 1) var corner_glyph_px: int = 18
## Folga entre a letra e a moldura (tela). A de lado encolhe sozinha, até
## `corner_min_pad`, antes de a caixa passar da coluna da base pro 1º grid.
@export var corner_padding: Vector2 = Vector2(10.0, 16.0)
@export_range(0.0, 12.0, 0.5) var corner_min_pad: float = 4.0
## Respiro mínimo entre a caixa e o 1º grid (tela).
@export_range(0.0, 20.0, 0.5) var corner_board_gap: float = 1.0
## Moldura no canto (tela): mais fina que a de cima da cabeça pra letra respirar.
@export_range(0.0, 6.0, 0.5) var corner_border_px: float = 2.0
## O pulso parado no canto é mais curto: crescendo 12% ele encostaria no grid.
@export_range(1.0, 1.15, 0.01) var corner_pulse_scale: float = 1.05

@export_group("Vida do botão")
## Entrada e saída, em unidades de "cheio" por segundo.
@export_range(0.5, 20.0, 0.5) var appear_speed: float = 6.0
@export_range(0.5, 20.0, 0.5) var vanish_speed: float = 10.0
## Quanto o botão afunda no toque, e quão rápido ele volta.
@export_range(0.0, 8.0, 0.5) var press_drop: float = 2.0
@export_range(1.0, 20.0, 0.5) var press_release: float = 8.0
