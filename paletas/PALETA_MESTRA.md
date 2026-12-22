# Paleta-mestra do Arcane Feint — v2

Arquivo importável: [`arcane_feint_master.gpl`](arcane_feint_master.gpl).

## Estrutura

A paleta tem 55 cores organizadas em onze rampas de cinco tons, sempre da sombra ao brilho:

1. Noite e tinta
2. Azul
3. Vermelho
4. Dourado
5. Roxo
6. Verde
7. Madeira
8. Pedra e metal frio
9. Pele
10. Anil (azul-royal)
11. Fogo

As bases azul `#54C9FF`, vermelho `#FF6579`, dourado `#FFD36B`, roxo `#C9A8FF` e os fundos `#0E0716` e `#1E1730` mantêm os valores já usados na interface. As outras rampas completam sombras e luzes para os materiais e acrescentam cores que a interface não precisava ter.

## Regra de uso

- Para cada material, escolha alguns tons da rampa correspondente; não é necessário usar todos os 55 swatches numa peça.
- Use a rampa noite/tinta nos contornos e sombras mais profundas. Use madeira, pedra/metal e pele para seus materiais. Escolha um acento principal por peça — por exemplo, o azul do time — e use os tons vizinhos dessa mesma rampa para luz e sombra.
- Tente manter cada sprite em torno de 9–16 cores, escolhidas destas rampas. Isso deixa a paleta-mestra ampla o bastante para o jogo, mas cada arte continua simples.
- Preserve contornos seletivos, pixels nítidos, áreas de cor legíveis e poucos detalhes. A paleta ajuda a unificar cores, mas a referência aprovada de pixel art continua guiando forma, escala de pixel, contorno e detalhe.
- Fundo transparente não conta como cor. Magenta de recorte também não faz parte da paleta.

A v2 (2026-09-24) acrescentou Anil e Fogo: o azul da interface puxa pro verde-água e não serve de tecido azul-royal, e a paleta não tinha chama. Esta paleta é uma regra para novas artes e para revisões futuras. Ela não recolore automaticamente os arquivos existentes.

## Swatches

| Rampa | Sombra | Meio-sombra | Base | Luz | Brilho |
|---|---|---|---|---|---|
| Noite/tinta | `#08060F` | `#0E0716` | `#1E1730` | `#36294A` | `#594771` |
| Azul | `#173249` | `#256B91` | `#54C9FF` | `#8BE0FF` | `#D9F6FF` |
| Vermelho | `#4E2535` | `#A43B53` | `#FF6579` | `#FF9AA7` | `#FFE1E5` |
| Dourado | `#563819` | `#9C642B` | `#FFD36B` | `#FFE39A` | `#FFF4D1` |
| Roxo | `#32254E` | `#73569F` | `#C9A8FF` | `#E0CCFF` | `#F5EDFF` |
| Verde | `#203932` | `#46795A` | `#82C979` | `#AFE3A0` | `#E2F4D3` |
| Madeira | `#291A18` | `#573625` | `#89563A` | `#BB804B` | `#E5BA7D` |
| Pedra/metal frio | `#272835` | `#4D5363` | `#81889B` | `#BEC5D1` | `#EDF1F5` |
| Pele | `#4F2D39` | `#96554C` | `#D48B6E` | `#F0B792` | `#FFE1C1` |
| Anil | `#10183F` | `#1B2E86` | `#2A4FC4` | `#5A85EE` | `#B3CAFF` |
| Fogo | `#5A1A12` | `#B8321C` | `#F26B1D` | `#FFA93A` | `#FFE58A` |
