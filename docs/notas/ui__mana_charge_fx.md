# Notas de `scripts/ui/mana_charge_fx.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-09-30. Ele, olhando o herói parado em casa: "quero que mostre realmente que o
herói tá ali energizando mana... pulsando, brilhando". O círculo no chão e as
faíscas até o painel já existiam (`hero_house_layer.gd`), mas a BARRA ficava parada.

- **Batida** (herói descansando em casa e barra não cheia): a cada `beat_seconds`
  o pip que está enchendo clareia (`beat_whiten`), ganha contorno aceso, um fio
  branco na frente do enchimento e a fileira inteira ganha um halo.
- **Clarão**: cada pip que FECHA pisca branco e solta um contorno que cresce e some
  (`flash_seconds`). Na casa, a barra fica visível durante o clarão do 5º pip
  (antes ela sumia no instante em que enchia).
- Mesmo desenho no painel (`mana_charge_overlay.gd`, nó filho do SideResourcesHUD
  que redesenha a 20 Hz — REGRA DE OURO 2) e na barra da casa.
- Só desenho: não mexe em regra, nem no retrato online (o cliente já tem
  `mana_b/mana_r` e `resting()` pelo retrato).
- Ajuste: `tuning/mana_charge_fx_tuning.tres`; `enabled` false desliga tudo.
- `mana_cell()` é a conta do pip que o `SideHud.draw_mana_row` também usa.

Backup: `../backups/mana-energizando-2026-09-30/`.
