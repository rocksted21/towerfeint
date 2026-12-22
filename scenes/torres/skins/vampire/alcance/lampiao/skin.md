# Vampire / Alcance / LAMPIÃO (2026-09-22)

Skin do Coveiro com lampião aceso, grade de ferro e mais lápide — variante do
PADRÃO (`Torre_Vampire_Alcance*.tscn`), gerada na mesma sessão. **Não está
registrada no catálogo ainda** (`scripts/data/tower_skin_catalog.gd` não tem
entrada "alcance" pro Vampiro) — preço/label/cor ficam pro usuário decidir;
a pasta já está pronta pra plugar (`folder: "vampire/alcance/lampiao"`).

## ids do PixelLab (ver arte_ideias/vamp_alcance_n1/ids.md pro histórico completo)
- N1 = `125217c1-a0be-41d2-8553-069d6966cbb7` (tela 52, s2 — lanterna dourada)
- N2 = `2f66dc21-d0d5-4e2c-9061-e15514260616` (tela 60, v3 — lanterna + grama)
- N3 = `745e9f1e-2c3e-4095-810c-c778742728a6` (tela 64, c2 — grade de ferro + 2 lápides)

## Quadro de contato
Mesmo padrão do arquétipo (sem tuning próprio) — attack v3 padrão (N1/N2) e v3
"facing camera" (N3), nenhuma direção up/left/right (torre parada, só sul).

## O que difere da padrão
Só a arte. Projétil (caixão) é o mesmo da torre padrão — esta pasta não trouxe
`Projetil_NivelN.tscn`, então `TowerSkinCatalog.projectile_scene_path` cai em
"" e a torre continua usando `level_N_projectile_scene(_path)` normal.

## Posições
Calculadas do mesmo jeito que a padrão (chão aproximado em y≈24 dentro do
nível, pés ancorados no recorte) — NUNCA visto rodando (ver
feedback_no_game_testing); conferir/ajustar Y no editor se precisar.
