extends RefCounted
class_name DockTeamTint
## Cor das MOLDURAS dos dois docks laterais da HUD (MatchHUD.tscn LeftDock /
## RightDock).
## ver docs/notas/ui__dock_team_tint.md#cabecalho
const VisualTheme = preload("res://scripts/data/visual_theme.gd")
## `team` = time do jogador LOCAL.
## ver docs/notas/ui__dock_team_tint.md#apply
static func apply(hud: CanvasLayer, team: String) -> void:
	var color: Color = VisualTheme.RED if team == "red" else VisualTheme.BLUE
	# São QUATRO molduras desde 2026-09-06 (cada dock quebrou em bloco de cima
	# e bloco de baixo, ver MatchHUD.tscn) — quem sabe os nomes é DockFrames,
	# aqui só se pinta o que ele devolver.
	for frame in DockFrames.all(hud):
		# duplicate(): os StyleBoxFlat da cena são sub-recursos COMPARTILHADOS
		# entre nós; mexer no original pintaria qualquer outro painel que use
		# o mesmo estilo. Cada moldura passa a ter a própria cópia.
		var style := frame.get_theme_stylebox("panel")
		if style == null:
			continue
		var own := style.duplicate() as StyleBoxFlat
		own.border_color = color
		frame.add_theme_stylebox_override("panel", own)
