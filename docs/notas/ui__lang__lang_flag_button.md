# lang_flag_button.gd

## cabecalho
Bandeirinha do idioma no canto SUPERIOR ESQUERDO da tela de título (a engrenagem
e a versão ficam na direita). Pedido de 2026-09-24: "de forma inteligente e sem
roubar muita atenção".

- Mostra a língua ATUAL (BR = português, EUA = inglês (trocada do Union Jack em 2026-09-24: par do pt-BR é o en-US, maior mercado)). Um toque alterna e
  grava em user://lang.cfg via `Lang.set_language` — os rótulos abertos trocam na hora.
- Primeira abertura NÃO pergunta: `Lang.boot` já segue a língua do aparelho.
- Desenhada em `_draw` numa grade 16x11 (cada célula 3px) com contorno tinta —
  emoji de bandeira vira tofu na fonte pixel.
- Fica a 75% de alfa parada e acende em hover/toque, pra não competir com o JOGAR.
- A página IDIOMA das Opções continua existindo; as duas gravam no mesmo lugar.
