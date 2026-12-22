# Notas de `scripts/data/tower_skin_catalog.gd`

Texto completo dos comentários que o `.gd` só aponta (`## ver ...#ancora`).

<a id="cabecalho"></a>
## `cabecalho`

```
Reescrito em 2026-09-19 junto com a janela SKINS: saíram os campos que só
serviam ao desenho falso do preview antigo (frame_width, levels, frame_sets,
frame_resources, projectile_regions, target_path, desc). O catálogo aponta a
PASTA da skin; arte e projétil saem dela (TowerLevelArt). Rótulos curtos
(TOTEM, PORRADA, MADEIRA, BRASEIRO, LANTERNA, POTE B, TONEL) — fonte pixel,
celular. Na Porrada Orc, o Totem é o `padrao` gratuito e a arte que estava na
cena principal virou a skin `porrada`, comprável por 450 cristais. Essa skin
reaproveita a cena principal e seus arquivos de nível, sem duplicar os atlas.
```
