# Notas de `scripts/rendering/ritual_level_pair.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ritual_level_pair.gd — o "1 → 2" da torre em evolução (2026-09-08, desenho
pedido pelo usuário: "deveria ser assim: 1, setinha, 2, na vertical... e a
setinha pulsando indicando pro 2").

─── DE ONDE ISTO VEIO ───
O nível da torre era uma fileira no PÉ dela (TowerBaseBadges), permanente em
toda torre. No mesmo dia ela saiu de cena por poluição visual e passou a
aparecer só em quem está em foco. Aí sobrou a pergunta: e a torre que está
EVOLUINDO, que é justo quando o nível importa?

A primeira tentativa foi acender a fileira do pé durante o ritual. Ficou
ruim, e o print do usuário mostrou por quê: na torre ao SUL o número saía
solto, longe do ícone e da seta, com o bloco do ritual no meio. Duas coisas
dizendo "nível" em lugares diferentes da mesma torre.

A saída foi juntar tudo num desenho só, que já responde MAIS que o número
sozinho: não "está no 1", e sim "vai do 1 pro 2".

─── POR QUE O BLOCO NÃO ESPELHA ───
A pilha do ritual é espelhada entre norte e sul (norte cresce pra dentro,
sul cresce pra fora — ver MatchRenderer._draw_ritual_action_word). Este
bloco NÃO acompanha: o nível NOVO fica sempre EM CIMA e o atual embaixo,
dos dois lados.

É de propósito, e é o único jeito de a leitura sobreviver ao espelho: a seta
aponta pra CIMA e o balanço dela sobe. Espelhar o bloco junto com a pilha
deixaria, na zona sul, o número maior embaixo com a seta apontando pro
menor — "3 vira 2". O que espelha é só ONDE o bloco senta; o que ele diz é
sempre o mesmo.

2026-09-15: a seta cresce com o progresso da evolução até 50% maior e pisca
pela intensidade da cor (I), sem sumir por transparência. Acima de 70%, o
pisca acelera e o clarão fica forte também em LDR/celular. O espaço reservado
ao bloco cresce junto com a seta para manter os níveis sem sobreposição.
```

<a id="level-color"></a>
## `level_color`

```
Cor do número pelo nível (frio -> ouro -> brasa -> branco-quente). Vive aqui
e não em TowerBaseBadges porque as DUAS fileiras que mostram nível — o pé da
torre e este par — têm que concordar: o mesmo 2 não pode ser dourado num
lugar e branco no outro. Nível acima da lista reusa a última cor, então
acrescentar níveis no futuro não quebra nada.
```
