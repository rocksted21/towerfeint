# Notas de `scripts/ui/store/store_pages.gd`

<a id="cabecalho"></a>
## `cabecalho` (2026-09-25)

Cada aba devolve `{"title", "note", "cards"}` e não guarda estado: a tela
chama de novo a cada compra, preço novo da Play, troca de conta ou virada do
dia. Os toques voltam pra tela por `Callable(screen, "buy_...")`.

Nota do canto da aba CRISTAIS: "SÓ NA VERSÃO DA PLAY" fora da Play e
"PAGAMENTO PENDENTE" enquanto um boleto/Pix não compensa.
