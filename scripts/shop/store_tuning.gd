extends Resource
class_name StoreTuning
## store_tuning.gd — os números da LOJA (ofertas do dia e pacotes de herói),
## editável em res://tuning/store_tuning.tres. Os pacotes de CRISTAIS (dinheiro
## de verdade) moram em crystal_shop_tuning.tres.
## ver docs/notas/shop__store.md#tuning

@export_group("Ofertas do dia")
## Quantos itens entram na vitrine do dia.
@export_range(1, 8) var deal_count := 4
## Desconto das ofertas do dia (0.3 = 30% a menos que na janela SKINS).
@export_range(0.0, 0.9, 0.05) var deal_discount := 0.3
## Hora (UTC) em que as ofertas trocam. 3 = meia-noite de Brasília.
@export_range(0, 23) var deal_reset_hour_utc := 3

@export_group("Pacotes de herói")
## Desconto do pacote sobre a soma dos itens (0.25 = 25% a menos).
@export_range(0.0, 0.9, 0.05) var bundle_discount := 0.25
## Dias que um pacote fica no DESTAQUE antes de passar a vez pro próximo.
@export_range(1, 30) var featured_days := 7
