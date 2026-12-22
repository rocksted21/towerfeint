# Púlpito — níveis 1 e 2 estáticos

Nível 1: primeira pose do preview anterior, mais pixelado, em resolução integral após corte das margens (516×666). Nível 2: nova geração de um único quadro no mesmo estilo, em resolução integral após corte (878×1109). Ambos têm transparência real; nenhuma redução de tamanho ou paleta foi aplicada aos PNGs.

Arquivos para animar no PixelLab:

- `tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel1/base_pixelada/base.png`
- `tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel2/base_pixelada/base.png`

Aplicados nas respectivas cenas. Escalas uniformes preservam as proporções e as alturas aparentes de 48 e 58 unidades do mundo, com pé em y=-16. Os clipes de ataque continuam apontando para o mesmo quadro estático para manter o contato e o disparo existentes; nenhuma animação visual foi gerada.

Conferência: `comparacao-camera-2x.png`, render isolado do Godot com câmera 2× e nearest. Não houve teste de partida. Fonte do N2: `nivel2-fonte.png`; ferramenta: image_gen integrada; prompt completo em `prompt-nivel2.md`.

Cenas anteriores e arte original do N2 guardadas em `../backups/pulpito-niveis-1-2-2026-09-24/`, relativo à raiz do projeto. As imagens anteriores do N1 continuam intactas; seu original inicial também está em `../backups/pulpito-original-2026-09-24/`.
