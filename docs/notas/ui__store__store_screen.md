# Notas de `scripts/ui/store/store_screen.gd`

<a id="cabecalho"></a>
## `cabecalho` (2026-09-25)

Pedido dele: "cria o botão da LOJA na seleção de personagens, acha um lugar
bom; faz a página da loja completa, mesmo não funcionando". Referência: loja
do MTG Arena (abas embaixo, cartões grandes com preço no pé).

- **Onde abre**: botão LOJA (roxo, com o cristal) no vão que era vazio à
  esquerda do TUTORIAL, na seleção de herói (`TutorialEntry.build_row` ganhou
  o parâmetro `left`). Também pelo "+" da carteira e pelo "FALTAM N" da janela
  SKINS (abre direto na aba CRISTAIS).
- **Como abre**: `StoreScreen.open(host, aba)` põe um CanvasLayer (layer 40)
  dentro de quem chamou. VOLTAR/ESC fecha e emite `closed`; quem abriu
  repinta (seleção: `HeroSkinCatalog.apply_equipped` + palco; SKINS: carteira
  e páginas).
- **Abas**: DESTAQUES (pacote da semana largo + oferta do dia + o maior
  pacote de cristais), CRISTAIS (dinheiro de verdade), PACOTES (de herói),
  OFERTAS (do dia, com "RENOVA EM").
- Faltou cristal num pacote/oferta: pula pra aba CRISTAIS dizendo quanto falta.
- Tocar na arte de um pacote abre o cartão largo por cima (o detalhe).
- Relógio a cada 30 s (nunca por quadro): repinta a nota "RENOVA EM" e
  remonta tudo quando o dia vira.
- Nada disso foi rodado: é código lido, sem teste no editor.
