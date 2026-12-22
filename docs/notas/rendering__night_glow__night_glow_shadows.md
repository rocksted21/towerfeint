# rendering/night_glow/night_glow_shadows.gd

## cabecalho

Pedido dele (2026-09-25, 3ª rodada da luz da Noite): "desliga a sombra do núcleo lá
na arte dele quando tiver de noite". Quem emite luz não faz sombra — com a sombra
pintada embaixo, o núcleo parecia apagado no meio da própria luz.

Toda cena de núcleo (padrão e skin, `scenes/nucleos/`) tem um filho `Sombra`
(Sprite2D, `tilesets/sombras/sombra_torre.png`). O núcleo nasce em
`TroopBodyLayer/CoreArt_<time>/<cena>` (ver `CoreGate._ensure_node`). O módulo acha a
`Sombra` na varredura da camada (a cada `scan_seconds`, nunca por quadro), guarda o
alpha de fábrica e baixa o `self_modulate.a` junto com o fade da Noite. No Dia
devolve e esquece as referências. Ninguém mais mexe nesse nó (conferido por grep).

Chave: `core_shadow_off` no `tuning/night_glow_tuning.tres`. Medido na NightShot:
alpha 0,00 na Noite e 1,00 depois do commit.
