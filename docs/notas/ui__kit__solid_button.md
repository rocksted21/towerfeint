# Notas de `scripts/ui/kit/solid_button.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
2026-09-22. Nasceu pro JOGAR da ranqueada (ver ui__lobby__ranked_banner.md).

O UIKit tem UMA linguagem de botão: pílula de CONTORNO com miolo escuro
(UIKit.pill_style). Ela é ótima enquanto há dois ou três botões na tela; na
tela ONLINE havia oito, e o resultado foi o print de 2026-09-22 — "tá sem
peso, sem importância". Contorno não cria hierarquia: cria repetição.

O SolidButton é o contrário disso: miolo na cor CHEIA, texto escuro por
cima e um degrau de sombra da própria cor escurecida (não é borrão — é
`shadow_offset` de 5px, que lê como tecla). Apertado, o degrau some e o botão
afunda sem mexer no layout.

REGRA DE USO: um por tela. Dois botões preenchidos na mesma tela viram dois
contornos — o peso vem da diferença, não da tinta. Se aparecer um segundo
candidato, ele vira pílula comum.

O texto escurece ou clareia sozinho conforme a luz da cor (`_ink`): dourado
e ciano pedem tinta preta, roxo escuro pediria branca.
```

<a id="pill"></a>
## `pill` — a PÍLULA ACESA (2026-09-25)

Com a regra de cor (ver `docs/notas/ui__title_screen.md#regra-de-cor`) o
SolidButton foi parar no JOGAR do título e da seleção de herói, no meio de
pílulas contornadas. Ele olhou o print: "arruma esse botão de JOGAR que ele tá
bufado assim amarelo". O bloco cheio com degrau e borda clara pesava demais ali.

`SolidButton.pill(...)` (mesma assinatura do `build`) = a pílula do kit, mesma
forma das vizinhas, com o miolo meio aceso (`PILL_MIX` 0.38 do dourado sobre o
fundo da pílula), borda dourada cheia de 3px e texto creme. Hover/apertado/
travado são os do kit. É o principal em toda tela de pílulas (título, seleção,
sala de amigo, conta, prêmio de temporada, fim de partida...). O bloco cheio
(`build`) ficou só no JOGAR grande da ranqueada.
