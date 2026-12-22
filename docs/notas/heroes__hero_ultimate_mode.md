# Notas de `scripts/heroes/hero_ultimate_mode.gd`

<a id="cabecalho"></a>
## `cabecalho`

Um lugar só pra responder "que entrada o herói faz quando a cena do ultimate
baixa". Antes disso o `HeroUltimateSystem._finish` perguntava direto pro
MAESTRO (`"maestro" if HeroMaestro.selected(team) else ""`), e cada item novo
de loja ia somando um `if` num arquivo que não é dono de nenhum deles.

Regra hoje: **um item por vez**, porque o slot de ultimate é um só. A ordem
da função é o desempate se dois estiverem ligados (só acontece com as chaves
de obra das Opções ligadas juntas).

O próximo item entra aqui em duas linhas: a constante e o `if`.

<a id="label"></a>
## `label`

O card da entrada e o botão do dock mostram o nome da variante equipada
("MAESTRO", "ATIRADOR" etc.). No modo padrão mostram "GUERREIRO" para todos os
heróis, em vez dos nomes legados dos golpes específicos de cada herói.

O motivo é do usuário (2026-09-21): *"assim quando um herói ultar, o outro já
sabe qual é o ult"*. O ultimate é público, vale 1 por partida e demora uma
cena inteira pra acontecer — esconder qual deles é não cria blefe, só tira do
adversário a chance de reagir (correr pra defender a torre no caso do
MAESTRO). O blefe deste jogo é o ritual, não o ultimate.

A etiqueta sai do **catálogo da loja** (`UltimateSkinCatalog`), e não de uma
lista nova aqui: o que o jogador comprou é exatamente o que ele lê na partida.
