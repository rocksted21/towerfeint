# Fórmula para refazer uma torre em nova conversa

1. Anexe duas imagens: primeiro, a torre do nível anterior que já está aprovada; segundo, a torre ORIGINAL do nível que você quer refazer.
2. Peça uma única imagem estática e diga qual referência controla o estilo e qual controla a forma/conceito.
3. Peça para manter a identidade e os elementos reconhecíveis da original, redesenhando-os na linguagem visual da aprovada.
4. Especifique fundo liso de cor-chave para transparência e peça para manter a saída em resolução integral, sem reduzir para 32×32, 50×50 ou outra grade.
5. Na integração, recorte somente o fundo e ajuste a escala uniforme no Godot para o tamanho desejado no mundo. Nunca reduza o PNG-fonte só porque a câmera está em zoom 2×.

## Prompt reutilizável

```text
Gere UMA única imagem estática para a torre [ARQUÉTIPO] de pixel art do meu jogo, nível [N].

Referência 1: [TORRE APROVADA DO NÍVEL ANTERIOR]. Use como guia obrigatório de estilo: forma dos pixels, contornos, personagem, paleta, materiais, iluminação e perspectiva.
Referência 2: [TORRE ORIGINAL DO NÍVEL QUE VAMOS REFAZER]. Use como guia obrigatório da forma e dos elementos que identificam a torre a ser redesenhada.

Redesenhe a torre da referência 2 para parecer uma evolução clara da referência 1. Preserve os elementos reconhecíveis e a silhueta marcante da referência 2. Faça a torre pertencer à mesma família visual da referência 1: mesma densidade de pixels quadrados e legíveis, contorno escuro seletivo e fino, áreas de cor organizadas, paleta enxuta e câmera compatível. Mantenha [PERSONAGEM E OBJETOS QUE DEVEM CONTINUAR]. Para o próximo nível, acrescente apenas [2 OU 3 SINAIS VISUAIS CONCRETOS DE UPGRADE].

O jogo usa tiles de 32×32 e câmera com zoom 2×. Isso informa o tamanho em que a arte aparece no jogo; NÃO reduza a imagem gerada para 32×32, 50×50 nem aplique downsampling. Gere uma única imagem em resolução integral e preserve seus pixels originais. Vou ajustar apenas a escala uniforme de exibição na cena do Godot.

Composição: uma torre inteira, centralizada, uma única pose idle. Fundo totalmente uniforme magenta #FF00FF para eu remover e salvar transparência.

Não gere spritesheet, quadros extras ou animação. Não troque o conceito da torre nem apague suas características originais. Não faça ilustração suave, vetorial, fotorealista ou cheia de minúcias; siga de perto o pixel art da referência 1. Sem checkerboard, cenário, sombra externa, texto ou marca d'água.
```

## Fontes dos prompts desta revisão

- N2: `prompt-nivel2.md`.
- N3: `prompt-nivel3.md`.

## Resultado desta revisão

- N2 se baseou no N1 pixelado aprovado e na imagem original de N2.
- N3 se baseou no novo N2 e na imagem original de N3.
- Ambos são imagens estáticas e foram aplicados às cenas existentes. A cena e a arte original antes do primeiro redesenho continuam em `../backups/pulpito-niveis-1-2-2026-09-24/`.
- `comparacao-tres-niveis-2x.png` mostra os três níveis em uma conferência isolada, com câmera 2× e filtro nearest. A arte não foi testada em uma partida.
