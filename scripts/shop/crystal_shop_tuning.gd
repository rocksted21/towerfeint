extends Resource
class_name CrystalShopTuning
## crystal_shop_tuning.gd — os PACOTES DE CRISTAIS vendidos por dinheiro de
## verdade (Google Play), editável em res://tuning/crystal_shop_tuning.tres.
## O PREÇO não mora aqui: quem manda é o Play Console, e o Google mostra na
## moeda de cada país. Aqui fica só quantos cristais cada pacote entrega.
## ver docs/notas/shop__crystal_shop.md#tuning

## Id do produto no Play Console (produto no app, CONSUMÍVEL). Tem que ser
## IGUAL lá e aqui — e o Google não deixa reaproveitar id apagado.
@export var product_ids: PackedStringArray = PackedStringArray(["cristais_p", "cristais_m", "cristais_g", "cristais_gg"])
## Cristais de cada pacote, na mesma ordem dos ids.
@export var crystal_amounts: PackedInt32Array = PackedInt32Array([500, 1100, 2400, 6500])
## Selo em cima do cartão de cada pacote ("" = sem selo), mesma ordem.
@export var badges: PackedStringArray = PackedStringArray(["", "+10%", "+20%", "+30%"])

@export_group("Editor")
## Rodando pelo EDITOR a loja finge a Play: preço de mentira e a compra entra
## na hora, pra ver a tela no Mac. Export (APK/AAB) nunca finge.
@export var fake_in_editor := true
## Preço de mentira do editor, na ordem dos ids.
@export var fake_prices: PackedStringArray = PackedStringArray(["R$ 4,99", "R$ 9,99", "R$ 19,99", "R$ 49,99"])

## Cristais do pacote `product_id`; 0 = não é pacote desta loja.
func crystals_of(product_id: String) -> int:
	var i := product_ids.find(product_id)
	if i < 0 or i >= crystal_amounts.size():
		return 0
	return crystal_amounts[i]
