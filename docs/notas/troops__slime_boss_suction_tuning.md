# Notas de `scripts/troops/slime_boss_suction_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
slime_boss_suction_tuning.gd — números da SUCÇÃO do Slime Chefe (ver
slime_boss_suction.gd), num Resource editável pelo Inspector (regra do
projeto: valor de tuning vira .tres).
Instância padrão em res://tuning/slime_boss_suction_tuning.tres.

PEDIDO DO USUÁRIO (2026-09-05): "essa sim vamos caprichar!! quero que nessa
skill, quando ele for atacar, bater no quinto frame, volte para o 4, faça
isso várias vezes, é quando ele fica de boca bem aberta... eu quero que você
faça ele sugando algo, igual o Kirby... pode sugar as slimes vivas, e cuspir
elas como projétil causando dano e elas voltarem com vida ainda batendo nos
inimigos... sugando inimigo também e cuspindo de volta".

O CHEFE TEM DUAS SKILLS, e só duas (a faxina de 2026-09-05 tirou o
suga-vida, o ácido, a gosma e o "bebe o dano dos vizinhos"):
  1. NINHADA — o tiro normal dele é uma slime arremessada (slime_boss_spit.gd)
  2. SUCÇÃO — esta: abre a boca, puxa corpos do campo e cospe de volta
```

<a id="bloco-2"></a>
## `bloco-2`

```
--- A BOCA (o pedido do "frame 5 volta pro 4") ------------------------
A animação de ataque do Chefe tem 10 quadros; o gesto de boca aberta é o
4º-5º. Durante a sucção o sprite PARA de tocar e fica alternando só entre
estes dois índices, o que lê como a boca abrindo e fechando com força em
vez de um clipe de ataque rodando em loop.
Índices base-0: 3 é o "quarto quadro" e 4 é o "quinto" na contagem do
usuário. Ver TroopVisuals._slime_suction_frame.
```

<a id="mouth-offset"></a>
## `mouth_offset`

```
ONDE fica a boca, em pixels, contados do centro do corpo do Chefe (X
positivo = à frente; o sinal é espelhado sozinho quando ele encara o outro
lado). É a posição do nó do efeito, e o sopro invertido nasce mais 60px à
frente DISSO (ver SlimeSuctionBreath.tscn) e converge até aqui.

2026-09-05, relato do usuário: "o efeito que você colocou está em cima do
slime, ele precisa estar mais à frente da boca". Estava em (0,0) — o centro
do sprite —, então a corrente terminava DENTRO do corpo em vez de na boca.

Medido em pixels LOCAIS do corpo, antes da escala que TroopVisuals aplica
nele (a tropa especial é desenhada maior, e ainda incha quando está de
bochecha cheia) — o efeito acompanha as duas coisas de graça, por ser filho.
```

<a id="bloco-4"></a>
## `bloco-4`

```
(O ARCO do cuspe não mora aqui: a altura vem da metadata "travel_arc_height"
da própria cena do projétil, Projectile_Slime_Filhote.tscn, que é onde todo
projétil do jogo declara a curva do voo dele — ver
TroopAbilities._launch_beholder_projectile.)
```
