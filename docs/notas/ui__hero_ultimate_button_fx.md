# Notas de `scripts/ui/hero_ultimate_button_fx.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_ultimate_button_fx.gd — VFX do botão de ULTIMATE no dock esquerdo
(LeftDock/Slot_HeroSkill). Só a APARÊNCIA do botão conforme carrega; a
carga MORREU em 2026-09-06 (o ultimate virou um uso por partida liberado o
jogo inteiro, ver HeroUltimateSystem.BUTTON_TITLE): sobraram DISPONÍVEL e
GASTO — e, desde 2026-09-06, DORMINDO (tenho o uso, mas a janela dele é o
combate; ver TurnPhaseTuning.ultimate_combat_only). Este arquivo cuida do
brilho/pulso/partículas; a moldura que racha e
o contador 1/1 são do hero_ultimate_seal.gd. Os dois moram fora do
MatchUI.gd pra não inchá-lo (ele já vive estourado).

Pedido do usuário 2026-09-01: "o botão tá muito tímido... quanto mais ele
enche mais brilha e pulsa, e quando bate 10 de vida faz um efeito de
explosão... as partículas podem vazar pra fora da dock, mostrando que tá
carregada". Três pedaços, todos aqui dentro:
 1. UPDATE(): brilho/pulso enquanto o uso está DISPONÍVEL (com a carga fora,
    isso é a partida inteira até ele gastar).
 2. _burst(): estouro de partículas + pop elástico de escala na primeira
    vez que o botão fica disponível (detectado comparando com o frame
    anterior via meta no botão — sem precisar HeroUltimateSystem avisar
    ninguém).
 3. _leak_emitter(): partículas ambiente vazando enquanto PRONTO — nascem
    como filhas do LeftDock (não do botão: o botão tem clip_contents=true,
    ver MatchUI._style_dock_button, e cortaria tudo bem na borda) pra
    conseguirem sair da moldura do botão e chamar o olho mesmo com o resto
    da HUD ao redor.

Estado por-botão vive em meta (set_meta/get_meta) direto no Button — mesmo
padrão que MatchUI._flash_button_click já usa pro tween de clique, sem
precisar de uma classe com instância só pra isso.
```

<a id="glow"></a>
## `_glow`

```
Anel de brilho atrás do ícone (ver MatchUI._style_dock_button — o ícone
mora no índice 0 do botão; o glow entra ATRÁS dele, empurrando o ícone pra
1). Preenche o botão inteiro e usa blend ADD: um TextureRect comum só
"clareia" por cima do ícone, com ADD ele acende de verdade contra o fundo
escuro do dock. Fica preso ao clip_contents do botão de propósito — isto
aqui é o brilho INTERNO; quem vaza pra fora é o _leak_emitter.
```

<a id="leak-emitter"></a>
## `_leak_emitter`

```
Partículas ambiente que vazam da dock enquanto o ultimate está PRONTO —
nascem no LeftDock (Panel sem clip_contents), centradas no botão, e vão
subindo/derivando pra fora da moldura em loop contínuo (emitting fica
ligado o tempo todo que o botão estiver pronto, ver update() abaixo).
```

<a id="burst"></a>
## `_burst`

```
Estouro de 1x no instante em que a carga bate 100% — partículas radiais
fortes num flash só (one_shot) + pop elástico de escala no próprio botão.
O nó de partícula se auto-destrói ao terminar (mesmo padrão dos VFX de
tabuleiro em hero_ultimate_fx.gd — ninguém guarda referência).
```

<a id="sleep"></a>
## `sleep`

```
Desliga TUDO sem tocar no estado: usada quando o botão sai de cena (a tela
de preparação do Turno Zero, ver MatchUI._update_hero_skill_button). Existe
porque as partículas de "pronto" não moram no botão e sim no LeftDock (ver
_leak_emitter) — esconder o botão sozinho deixaria fagulha saindo do nada.
```

<a id="update"></a>
## `update`

```
Chamada 1x por frame por MatchUI._update_hero_skill_button.
`is_ready`/`used` iguais a HeroUltimateSystem.is_ready()/is_used().

O parâmetro `charge` (0..1) MORREU em 2026-09-06 junto com a carga por dano
no núcleo — o ultimate virou um uso por partida liberado o jogo inteiro
(ver HeroUltimateSystem.BUTTON_TITLE). Sobraram dois estados, e é melhor
assim: DISPONÍVEL (brilha e pulsa o tempo todo, chamando pro clique que o
jogador pode dar quando quiser) e GASTO (apagado). O "estouro ao encher"
(_burst) continua existindo, agora no ÚNICO instante em que ainda faz
sentido: a primeira vez que o botão fica disponível na partida.
```

<a id="bloco-7"></a>
## `bloco-7`

```
AINDA TENHO O USO, MAS NÃO É A HORA: fase de decisão (o ultimate só
acende no COMBATE desde 2026-09-06, ver
TurnPhaseTuning.ultimate_combat_only) ou show de alguém rolando.
APAGADO, não neutro — é o que o usuário pediu, e é o que separa este
botão dos outros quatro do dock, que estão acesos justamente agora.

Apagado mas NÃO cinza-morto como o `used` lá em cima: fica um azul
frio meio escuro, e a moldura dourada continua inteira por baixo (o
selo desenha ela como filha do botão, então este modulate escurece as
duas juntas). "Dorme" e "acabou" precisam ser lados diferentes.
```
