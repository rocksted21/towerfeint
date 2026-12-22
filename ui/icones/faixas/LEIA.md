# Emblemas de faixa (ranqueada)

Esta pasta contém os seis emblemas pixel art usados pelo `TierBadge`:

`pedra-v2.png`, `bronze-v2.png`, `ferro-v2.png`, `ouro-v2.png`, `rubi-v2.png`
e `mestre-v2.png`. Os arquivos sem `-v2` foram preservados como versões antigas.

Todos têm 64×64 px e fundo transparente. A folha de origem `tier-badges-v2-atlas.png`
fica nesta pasta. Para recortar os PNGs, rode
`godot --headless --path . --script res://tools/generate_tier_badges.gd` na
raiz do projeto. A escada de cores e ornamentos está em
[`docs/notas/ui__faixas_arte.md`](../../../docs/notas/ui__faixas_arte.md).
