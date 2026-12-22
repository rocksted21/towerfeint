# Notas de `scripts/effects/infernal_lava_pool.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
infernal_lava_pool.gd — a POÇA DE LAVA que a borbulha da Fornalha de Ossos
deixa onde pousa (infernal, melee_especial, 2026-09-05, pedido do usuário:
"talvez o projétil onde estacionar deixe essa lava... e ficaria legal o
efeito no chão do jogo e os inimigos passando em cima e pegando fogo").

TODA A APARÊNCIA MORA NA CENA (PocaLavaInfernal.tscn), não aqui. A 1ª
versão montava as bolhas em código a partir de uma semente, e o usuário
derrubou na hora: "cadê o node de particles lá? assim fica difícil editar".
Agora a cena tem nós de verdade — Brilho, Bolhas/Bolha1..5, Fagulhas — pra
arrastar, recolorir e reescalar no editor, com as 13 variantes do tileset
carregadas no SpriteFrames (é só trocar `animation` no Inspector pra dar
outra cara a uma bolha).

O que sobrou pra este script é só o que NÃO dá pra desenhar no editor: o
prazo de vida, o fade de entrada/saída, e um desencontro de fase entre uma
poça e outra (ver _stagger_bubbles).

Este nó é SÓ TEATRO. Ele não olha tropa, não causa dano e não acende
ninguém: quem faz isso é InfernalCauldronPools, no host, com a lista de
poças vivas. A separação é de propósito e é o padrão 2/4 do CLAUDE.md — o
cliente do online recebe ESTE nó (via HeroUltimateFx.spawn_ex ->
NetMatch.record_ultimate_fx) e desenha a poça idêntica, sem rodar nenhuma
simulação; a vida que a queimadura tira já chega sincronizada.
```

<a id="stagger-bubbles"></a>
## `_stagger_bubbles`

```
Cada bolha começa num quadro diferente, e cada POÇA começa diferente da
vizinha. Sem isto, duas poças lado a lado inflam e estouram no mesmo
instante e o chão pulsa em bloco, que lê como adesivo piscando em vez de
líquido fervendo.

Mexe SÓ no quadro inicial — nada de posição, cor ou escala, que são suas na
cena. Bolha que você acrescentar (ou tirar) em Bolhas entra nisso sozinha.
```

<a id="process"></a>
## `_process`

```
Entra, fica, sai e se apaga sozinha — mesmo contrato de toda cena de VFX do
projeto (ninguém guarda referência nem dá queue_free nela de fora).

O relógio é o `delta` do SceneTree, ou seja, ele PARA junto com o mundo no
congelamento dramático (Engine.time_scale = 0). Isso é o certo aqui: a poça
não deve secar enquanto o quadro está parado. O host conta a duração dela
pelo animation_clock, que congela do mesmo jeito, então os dois relógios não
se separam.
```
