# Notas de `scripts/ui/hero_select/skins/skin_shop_page.gd`

Texto completo dos comentários que o `.gd` só aponta (`## ver ...#ancora`).

<a id="cabecalho"></a>
## `cabecalho`

```
A página-mãe das 4 categorias da janela SKINS. Contrato pras subclasses:
_entries() (lista do catálogo), _equipped_id(), _state(id) em
"equipped"/"owned"/"shop", _buy(id), _equip(id), _showcase_build() e
_showcase_show(id), _refresh_top() (faixa de abas em cima, opcional).

Um toque só compra E equipa (feedback_clique_extra_e_bug: "se não sobrou
decisão, o último clique sela"). Sem cristais o botão nem liga e diz
"FALTAM N" — o jogador sabe o que falta sem ler nada.
```
