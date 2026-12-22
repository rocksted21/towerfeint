# Notas de `scripts/tools/hero_anim_lab.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_anim_lab.gd — BANCADA DE ANIMAÇÃO DOS HERÓIS.

Pedido do usuário 2026-09-05: "crie pra mim as cenas dos heróis com as
animações que temos lá, pq daí fica mais fácil de eu criar essas animações e
botar no frame certo o hit".

─────────────────────────── O PROBLEMA ───────────────────────────
No jogo o herói NÃO é um nó: o MatchRenderer recorta a folha de sprites
quadro a quadro na hora de desenhar (ver _draw_character_frame). Ótimo em
partida, péssimo pra autorar: não dá play, não passa quadro a quadro, e
descobrir em que quadro o machado encosta virava contar pixel no Aseprite.

E esse número IMPORTA de verdade desde 2026-09-05: é nele que o projétil de
tribo sai da mão do herói no INTERROMPER (ver cancel_strike.gd). Errado por
um quadro, ele "arremessa" com o braço ainda indo pra trás.

─────────────────────────── O QUE ELA FAZ ───────────────────────────
Toca a animação em 12 fps (o SPRITE_FPS do jogo — na velocidade errada o
golpe parece cair em outro lugar), deixa passar quadro a quadro, mostra a
tira inteira numerada COMEÇANDO EM 1 (é assim que a tabela conta, e assim
que um artista conta), marca qual quadro está anotado hoje como o hit — e o
botão ESTE É O HIT copia pra área de transferência a linha exata pra colar
em scripts/data/impact_frames.gd.

Ela não altera arquivo nenhum de propósito: escrever .gd de dentro do jogo é
o tipo de conveniência que um dia apaga a linha errada.

As folhas vêm das cenas geradas por tools/build_hero_anim_scenes.py (rode de
novo quando trocar a arte — ele relê o PNG, não tem número chumbado).
```

<a id="bloco-2"></a>
## `bloco-2`

```
Numerado a partir de 1 — é como impact_frames.gd conta e como um
artista conta olhando a folha. O índice 0 do Godot fica escondido aqui
de propósito: misturar as duas contagens é exatamente o erro que esta
bancada existe pra evitar.
```
