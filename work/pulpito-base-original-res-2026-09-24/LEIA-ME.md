# Base estática — resolução do preview preservada

Pedido final: uma imagem apenas, sem animações, preservando o preview aprovado em vez de reduzi-lo a 50×50.

## Arquivo aplicado

`tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel1/base_preview/base.png`: 499×658 RGBA, extraído da primeira pose da geração integrada image_gen. Só o fundo magenta e as margens foram removidos; não houve redimensionamento, redução de paleta ou repintura dos pixels opacos. A igualdade das cores com a fonte foi conferida pixel a pixel.

O PNG tem 48.876 cores opacas distintas preservadas da geração. É a resolução da imagem produzida pelo gerador, não uma declaração de grade nativa de pixel art 499×658.

## Exibição

Na cena `scenes/torres/Torre_Religiosos_Alcance.tscn`, o sprite usa escala uniforme 0,0729483283, altura de 48 unidades do mundo, posição (-1, -40), pé em y=-16 e filtro nearest. As proporções do preview foram preservadas: largura de aproximadamente 36,401 unidades, mais estreita que a arte anterior esticada a 46×48.

Com câmera 2×, o conteúdo ocupa aproximadamente 72,802×96 pixels do viewport. O stretch da janela pode ampliá-lo depois. Preservar a fonte não elimina a amostragem necessária para apresentá-la nesse tamanho; evita descartar permanentemente seus detalhes no arquivo.

Os clipes existentes apontam todos para a mesma imagem estática. Seus nomes, contagem e duração de quadros continuam compatíveis com o disparo no quadro 3; nenhuma animação visual foi criada.

## Conferência e backup

`comparacao-camera-2x.png` é uma captura de render real isolado no Godot com câmera 2×. À esquerda: versão anterior 50×50. À direita: base atual, com fonte preservada. Não é uma captura de partida.

O original anterior à tarefa está em `../backups/pulpito-original-2026-09-24/`, relativo à raiz do projeto. A cena com a primeira tentativa está salva em `cena-antes.tscn.txt`. As imagens de ambas as versões anteriores permanecem intactas.

Os scripts locais reproduzem o recorte, a aplicação e a conferência. `project.godot` serve apenas à conferência isolada; não altera configurações do jogo.
