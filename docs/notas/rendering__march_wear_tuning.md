# Notas de `scripts/rendering/march_wear_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
march_wear_tuning.gd — o RASTRO DA MARCHA (ver march_wear_layer.gd),
2026-09-08. Instância padrão em res://tuning/march_wear_tuning.tres.

O problema: com a arena unificada, o miolo do mapa virou uma faixa lisa —
bonita nas bordas e vazia no meio, que é justo onde o jogo acontece. Em vez
de encher de enfeite parado (que competiria com tropa e torre pela leitura),
a lane passa a GUARDAR o que aconteceu nela: onde se marchou fica pisado,
onde se morreu fica manchado.

Nada aqui foi jogado ainda além de um print — o Inspector existe pra
calibrar sem código novo.
```

<a id="bloco-2"></a>
## `bloco-2`

```
GRANULADO: o quanto cada ponto do rastro pode ser mais fraco que o vizinho.
Sem isto a marca sai como uma FAIXA reta de ponta a ponta (a tropa anda em
linha), com borda dura em cima e embaixo — lê como risco de renderização, e
não como chão pisado. O sorteio é por POSIÇÃO e não por instante, então o
mesmo ponto tira sempre o mesmo número: a sujeira fica parada em vez de
cintilar quadro a quadro. 0 = faixa lisa, 1 = puro chuvisco.
```

<a id="max-tropas-pisando"></a>
## `max_tropas_pisando` e o sumiço mais rápido (2026-09-16)

Pedido do usuário na auditoria de FPS: *"não precisa ter rastro todas tropas..
limitar isso.. ter um teto"* e *"deixar menos tempo também"*.

- **Só as 20 tropas que entraram por ÚLTIMO pisam** (*"deixa apenas pras
  últimas que entraram em campo... vai renovando"*). Toda tropa nova é
  adicionada no FIM de `game.troops` e a fusão de pelotões preserva a ordem,
  então as últimas 20 da lista são sempre as mais novas: quando chega uma leva,
  as antigas param de marcar. 0 = todas pisam, o comportamento de antes. A
  MANCHA de morte continua valendo pra qualquer tropa.
- **Sumiço pela metade do tempo** (valores no `.tres`):
  `passagem_sumico_por_segundo` 0.012 -> 0.024 (pisada no teto de 0.56 some em
  ~23 s em vez de ~47 s) e `mancha_sumico_por_segundo` 0.004 -> 0.008 (mancha de
  0.66 some em ~80 s em vez de ~2 min 45 s).

O custo grande NÃO era a pisada (~0,4 ms com 85 tropas): era desenhar e
envelhecer, todo quadro, os até 4.000 pontos guardados. Isso foi resolvido na
camada — ver rendering__march_wear_layer.md#grid-e-textura. O teto e o sumiço
mais rápido são redução a mais, e diminuem quantos pontos ficam vivos.

Exemplo dele que fixou o número: *"se tem 20 tropas andando e spawna 5 novas,
então tira o rastro das 5 primeiras que nasceram... não precisa ser perfeito,
esse rastro é um detalhe só"*. As marcas que as antigas já deixaram não são
apagadas na hora: somem pelo sumiço normal (~23 s).
