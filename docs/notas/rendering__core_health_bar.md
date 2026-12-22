# Notas de `scripts/rendering/core_health_bar.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
core_health_bar.gd — a VIDA do núcleo desenhada como barra, colada nele.

─── POR QUE SAIU O NÚMERO (2026-09-06) ───
O núcleo nasceu com a vida escrita em cima: "30", "27", "24". Ficou jogado —
um algarismo solto flutuando acima da arte, sem dono do espaço, competindo
com o "-N" do golpe pelo mesmo pedaço de tela. E número exige LER e COMPARAR
dois lados; o jogador que motivou o núcleo (partida inteira sem saber o
objetivo) não vai fazer nem uma coisa nem outra.

Barra resolve os dois: ela é uma forma, e forma se compara de relance — dois
retângulos lado a lado dizem quem está ganhando antes de qualquer leitura.
E, seguindo a regra do projeto para rótulo que colide (não empurrar offset,
tirar o texto e dar um dono único ao espaço), a faixa acima do núcleo agora
tem UM dono: a barra. O "-N" continua saindo por cima dela, mais alto.

─── AS TRÊS CAMADAS ───
  1. TRILHO escuro — o tamanho total, sempre visível: sem ele "metade da
     vida" e "barra pequena" viram a mesma imagem.
  2. FANTASMA — durante o pulso do golpe, o pedaço que ACABOU de ser perdido
     fica branco e some junto com o pulso. É o que transforma "a barra está
     menor" em "a barra ENCOLHEU agora, nesta pancada". Sai de
     game.*_core_hit_amount, então não precisa de estado próprio (e o
     cliente online, que preenche esse campo pela queda observada, ganha o
     mesmo efeito de graça).
  3. PREENCHIMENTO na cor do time, com um fio claro no topo.

As MARCAS a cada bar_tick_step de vida dão escala sem escrever nada: o
jogador vê "faltam duas marcas" em vez de precisar do 30 no denominador.
```
