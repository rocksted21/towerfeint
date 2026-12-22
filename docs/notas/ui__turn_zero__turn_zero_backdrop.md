# Notas de `scripts/ui/turn_zero/turn_zero_backdrop.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
turn_zero_backdrop.gd — o fundo de RAJADAS do TURNO ZERO (splash, sorteio e
resultado), 2026-09-03.

É a única coisa da abertura desenhada à mão em vez de montada com nós: são
~70 linhas inclinadas correndo pro mesmo lado, e fazer isso com Line2D/
TextureRect custaria 70 nós pra um efeito que dura 4 segundos. `_draw()`
resolve num laço.

A referência é a tela de apresentação de personagem do Enter the Gungeon
(prints mandados pelo usuário 2026-09-03): fundo azul escuro, feixes claros
correndo na diagonal, o boneco entrando por cima. As rajadas correm SEMPRE
pro mesmo lado (esquerda), então o olho lê "velocidade" e não "chuva".
```

<a id="speed"></a>
## `SPEED`

```
Pixels por segundo que o campo inteiro escorre pra esquerda.

Era 320 na 1ª versão e o usuário reclamou na hora ("deixe mais devagar igual
ao mockup"). O mockup andava ~17px/s de padrão; 60 aqui dá a mesma leitura
com o espaçamento (STEP) deste desenho. Rápido demais o fundo vira ruído e
rouba a atenção do nome do herói, que é o que a tela existe pra mostrar.
```
