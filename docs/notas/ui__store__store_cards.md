# Notas de `scripts/ui/store/store_cards.gd`

<a id="cabecalho"></a>
## `cabecalho` (2026-09-25)

Um desenho de cartão só pra LOJA inteira: selo em cima (vazio ainda ocupa a
altura, pros cartões ficarem alinhados), arte no meio (cresce com o cartão),
nome, e o preço embaixo.

- Cartão estreito = 246 px (4 por fileira no 1080); largo = 510 px (o pacote
  da semana e o detalhe).
- Fontes pela REGRA ZERO do CLAUDE.md: título 22-26, corpo 18, selo 17. Por
  isso o pacote compacto mostra o conteúdo como ÍCONES (herói, escudo = núcleo,
  martelo = torre, estrela = hino) e o largo mostra a lista com nome.
- Preço cheio aparece RISCADO ao lado do botão (linha desenhada por cima do
  Label no sinal `draw`).
- Botão de dinheiro mostra o preço do Google ou o motivo de não vender; botão
  de cristais vira COMPRADO (azul, travado) quando já é dele.

Lista do pacote largo (2026-09-25, pedido dele): por TIPO, não pelo nome de cada
item — o nome da skin do herói ("GELO"), NÚCLEO, TORRE/TORRES (juntas numa
linha), e AURA/HINO EM BREVE. Tudo daquela linha já é seu = check azul.
