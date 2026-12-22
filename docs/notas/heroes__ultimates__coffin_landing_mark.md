# Notas de `scripts/heroes/ultimates/coffin_landing_mark.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
coffin_landing_mark.gd — A MARCA NO CHÃO de onde uma coisa pesada vai cair.

─────────────── POR QUE ISTO EXISTE (2026-09-07) ───────────────
Pedido do usuário sobre a NOITE DE SANGUE: "esses caixões estão aparecendo
do nada, sei lá, tá estranho". Estavam mesmo — nasciam 130px acima do ponto
de queda e chegavam ao chão em 0,34s, tempo curto demais pro olho registrar
de onde vieram. O que faltava não era efeito de queda, era AVISO: uma coisa
pesada que vai cair primeiro faz sombra.

A marca abre no instante em que o caixão sai da mão da Velara e fecha no
instante em que ele encosta — ou seja, ela é o próprio tempo de voo
desenhado no chão. Sem asset: é uma elipse escura com um anel na cor do
herói, desenhada na unha, porque um PNG de sombra teria que casar com a
perspectiva de cada mapa e isto não tem que casar com nada.

Serve pra qualquer coisa que despenca — o meteoro do Zarak
(infernal_meteor.gd) é o próximo candidato natural.
```
