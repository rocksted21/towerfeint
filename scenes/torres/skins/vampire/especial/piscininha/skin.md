# Vampire / Especial / PISCININHA (2026-09-22)

Skin da Banheira de Sangue: piscina inflável de criança, borda azul com
peixinhos, sangue dentro e três patinhos de borracha; ela de óculos escuros.
Registrada no catálogo como `piscininha` (450 cristais, cor 6fc8ff).

## ids do PixelLab
- N1 = `83228dd9-feea-498f-a441-2064293f2e1e` ("Banheira SKIN Piscininha C", tela 56)
  - idle `piscininha_n1_idle` (5q), transborda `piscininha_n1_transborda` (9q — ela afunda no 4-5 e volta)
- N2 = `c03e2c3f-d0dd-4a1b-9e43-bf6d14f9f915` ("Piscininha N2 C", tela 68 — escorregador jorrando sangue)
  - idle `piscininha_n2_idle` (5q), transborda `piscininha_n2_transborda` (9q)
- N3 = `6f0eb877-593d-4fed-9a0a-a8d41f58b404` ("Piscininha N3 B", tela 92 — toboágua de sangue)
  - idle `piscininha_n3_idle` (5q), transborda `piscininha_n3_transborda` (9q)
  Descartados: N2 A (guarda-sol) f22a5d53, N2 B (boia de pato) b2f776cf,
  N3 A (escada+cooler) f3d6fed8, N3 C (cadeira de salva-vidas) 7bb580d2.

## Montagem
`python3 tools/monta_torre_vamp_banheira.py <idle> <attack> <1|2|3> piscininha`
(quadros em arte_ideias/vamp_banheira/skins/piscininha_{c,n2,n3}/). Tamanhos
na grade de 32: N1 50x49, N2 64x63, N3 87x72 — mesma escada da padrão.
Sangue igual ao padrão: Medidor com as cores padrão, bacia medida pelo vermelho.

## O que difere da padrão
Só a arte. Vitrine: kind "tub" (ver ../champanhe/skin.md).
