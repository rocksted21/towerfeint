# Notas de `scripts/troops/monk_penance.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
PENITÊNCIA do Monge (Religiosos, 2026-09-22). Nasceu da conversa em que o
usuário derrubou "monge só regenera": "saco de pancada? como que ele vai
sobrepujar as lutas quando tiver na lane inimiga?". A regra aprovada:

- o Monge bate normal (punho, dano da porrada comum);
- cada golpe que ele TOMA (dano que entrou de verdade, ver o funil
  TroopCombatDamage._damage_group) soma 1 na carga, até "penance_hits"
  (troop_registry.gd, hoje 3);
- com a carga cheia o PRÓXIMO soco sai `strike_mult` (3x) e zera a carga.
  Reusa a marca grande do combo do Gnoll (_spawn_x_slash_effect) — provisório,
  a marca própria (luz dourada) ainda não existe;
- o corpo DOURA conforme a carga (self_modulate, mesmo molde da tinta do
  Núcleo de Runas em troop_visuals.gd): a leitura de "vai explodir" é a cor.

Quanto mais apanha, mais devolve — é o que vence a briga longa na lane
inimiga, onde a base de todo outro herói só troca golpe 1 por 1.

Só entra quem tem "penance_hits" nos stats; todo mundo sai na 1ª linha.
A tinta roda por quadro e lê SÓ a tropa (penance_stacks/penance_need), sem
buscar stats — regra dos 60 FPS.
```

<a id="tuning"></a>
## `tuning`

```
res://tuning/monk_penance_tuning.tres — enabled, strike_mult (3.0), tint_max
(0.55), tint_color (dourado 1.0/0.86/0.35). O número de golpes pra encher
mora no troop_registry ("penance_hits") porque é stat da tropa, não regra.
```

<a id="niveis"></a>
## `níveis do Monge` (2026-09-22)

```
Os TRÊS são personagens do PixelLab (v3 + tools/amacia_contorno.py), em
escada de tamanho: N1 32px (character 2d90a157, monge encapuzado), N2 40px
(688521af, monge jovem careca com uma ombreira) e N3 48px (b84b9346, o
"herói B", inquisidor de punhos) — o usuário
viu ele na grade ao lado do Monge e disse "ele ficaria ótimo pra ser uma tropa,
poderia ser o nv3", que resolve a queixa "tem que ter diferença imponente".

O AnimatedSprite2D é CENTRADO e tem UMA posição pros 3 níveis, então o pé
precisa ficar sempre 15 px abaixo do centro da célula: a arte do N2 sobe 4 px
dentro do quadro de 40 e a do N3 sobe 8 px dentro do de 48 (feito na hora de
montar as folhas, não no gerador de cena).
```

<a id="folhas-cortadas"></a>
## `folhas cortadas` (corrigido 2026-09-22)

```
Ele: "tudo bugada as animações, um monte de attack cortado, o monge nv3 com a
cabeça cortada".

CAUSA: `animate_character` v3 devolve o ataque numa TELA MAIOR que a do
personagem (32->40, 40->52, 48->64/68). As folhas foram montadas em célula do
tamanho do PERSONAGEM, então o que passava invadia o quadro vizinho e o que
passava da borda sumia.

CORREÇÃO: tools/monta_folhas_pixellab.py monta qualquer tropa do PixelLab a
partir dos quadros crus — célula = maior quadro do conjunto (crescendo se o
deslocamento ainda cortar alguém), todo quadro CENTRADO e a folha inteira
deslocada pra o pé ficar 15 px abaixo do centro. Os crus saem do zip
`https://api.pixellab.ai/mcp/characters/<id>/download`.

Células que ficaram: Monge 40/52/64, Cultista 44, Padre 44/52/68, Líder 40 —
por isso `_personagem_novo` agora LÊ o lado da própria folha em vez de receber
32/40/48 chumbado, e o "foot" da tropa é metade da célula do nível 1 + 15.
```
