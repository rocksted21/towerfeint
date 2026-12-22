extends Resource
class_name UiRefreshTuning
## ui_refresh_tuning.gd — cadência do REDESENHO das camadas de HUD (ver
## ui_refresh.gd), editável no Inspector.
## Instância padrão em res://tuning/ui_refresh_tuning.tres.
## ver docs/notas/ui__ui_refresh.md#cabecalho

@export_group("Cadência")
## Quantas vezes por segundo o HUD se redesenha/reveste. 0 = todo quadro
## (comportamento antigo, o knob de revert). A lógica continua por quadro;
## só o desenho espera.
@export_range(0.0, 60.0, 1.0, "suffix:Hz") var hz: float = 20.0
