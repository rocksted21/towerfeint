# Notas da LOJA — `scripts/shop/` (itens, pacotes de herói, ofertas do dia)

Tela em `scripts/ui/store/` (ver `ui__store__store_screen.md`). Compra por
dinheiro de verdade em `shop__crystal_shop.md`.

<a id="tuning"></a>
## `tuning` — `tuning/store_tuning.tres`

- `deal_count` (4), `deal_discount` (0.3), `deal_reset_hour_utc` (3 =
  meia-noite de Brasília).
- `bundle_discount` (0.25), `featured_days` (7): quantos dias um pacote fica
  no DESTAQUE antes de passar a vez.

<a id="item"></a>
## `item` — `store_items.gd`

Item da LOJA = `{"kind": "heroi"/"nucleo"/"torre"/"hino", "hero", "slot"
(só torre), "id", "soon"}`. Preço, nome e cor vêm dos catálogos da janela
SKINS (`hero_skin_catalog`, `core_skin_catalog`, `tower_skin_catalog`): a
LOJA nunca inventa preço de item. `soon` = hino exclusivo sem música ainda —
aparece como HINO EM BREVE, não cobra, não entrega.

<a id="pacotes"></a>
## `pacotes` — `bundle_catalog.gd` (2026-09-25)

Ideia dele, olhando a loja do MTG Arena: "bundle de herói — skin do herói,
torres, núcleo, hino... o Zarak que já tem a skin de gelo, a bundle GLACIAL".
Um pacote por herói com os itens que JÁ existem (ZARAK GLACIAL, GORLAS
CHEFE, VELARA CONDESSA, LUMALI MEL) + o hino como EM BREVE.

- Preço = soma dos itens na janela SKINS com `bundle_discount`; quem já tem
  parte paga só a fração que falta ("desconto de repetido", como o MTG).
- Comprou = marca `pacote:<herói>:<id>` em `owned_cosmetics` (pra entregar o
  hino exclusivo quando existir) e EQUIPA tudo (um toque, igual SKINS).
- Hoje os itens também são vendidos soltos na janela SKINS. Item EXCLUSIVO de
  pacote (torre/núcleo glacial) entra quando a arte existir — aí o catálogo da
  janela SKINS precisa esconder o que é só de pacote.

<a id="ofertas"></a>
## `ofertas` — `daily_deals.gd`

N itens pagos da janela SKINS, sorteados pela semente do DIA (todo mundo vê os
mesmos), com `deal_discount`. Item comprado continua na vitrine como COMPRADO
até virar o dia. O "dia" troca na hora de `deal_reset_hour_utc`.

<a id="compra"></a>
## `compra` — `scripts/progression/offers.gd`

Cobra UMA vez em cristais e entrega vários cosméticos num save só. A posse é a
mesma da janela SKINS (`owned_cosmetics` / `owned_tower_skins`) — comprar
aqui ou lá dá no mesmo, e a nuvem junta por união. `Progression.buy_offer`
ainda equipa cada item.

<a id="aura"></a>
## `aura` — revisão dos pacotes (2026-09-25, olhando o DESTAQUES)

Ele: "contrato é o núcleo, braseiro é a torre, e lanterna é o quê?". LANTERNA era
a 2ª skin de torre BASE do Zarak — duas skins do mesmo encaixe num pacote não
fazem sentido (só uma equipa). Regra nova do pacote: **uma torre por encaixe**
(saíram LANTERNA do Zarak e TONEL da Lumali; Velara fica com MADEIRA na base e
CHAMPANHE na especial) e todo pacote ganhou **AURA** — um efeito em volta do
herói, "um cosmético a mais", ideia dele. AURA e HINO entram como EM BREVE (não
cobram, não entregam) até existirem. Vossan fica sem pacote até ter skin.
