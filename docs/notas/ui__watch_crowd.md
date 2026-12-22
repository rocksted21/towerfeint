# ui/watch_crowd.gd

<a id="cabecalho"></a>
## `cabecalho`
A TORCIDA na partida online (2026-09-25, pedido olhando o print da partida:
"do lado esquerdo em cima e do lado direito também temos um espaço vazio").
- Esquerda, embaixo da engrenagem: torcida do AZUL. Direita, embaixo do
  relógio: torcida do VERMELHO. Até 3 nomes por lado, depois "+N".
- A faixa tem ~100px (medido no print: 190px de tela a 1,85x). Fonte pixel 17
  não encolhe (REGRA ZERO), então o nome corta em 5 letras.
- Reação = balãozinho dourado do lado do nome, virado pro tabuleiro, 2,2 s,
  com prazo de morte no próprio tween. Um balão por espectador.
- Aparece pros dois jogadores e pra plateia. Ranqueada não tem plateia e nem
  cria a camada. Redesenha só quando a lista muda ou chega reação.
