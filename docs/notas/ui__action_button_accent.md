# Notas de `scripts/ui/action_button_accent.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
action_button_accent.gd — o ANEL DE COR e o SELO DE FORMA dos quatro botões
de ação do dock direito (2026-09-05, pedido do usuário: "os ícones não dão a
entender o que eles realmente são... tô pensando em ícones genéricos tipo X
pra interromper").

─── AS TRÊS CAMADAS DE LEITURA ───
O instinto do "X genérico" está certo, mas trocar a arte pelo pictograma
joga fora o pixel art. Então o X entra como TERCEIRA camada, por CIMA da
arte, não no lugar dela:
  1. COR   — anel na borda, uma por verbo (ver ActionButtonTuning). É o que
             o olho lê primeiro a 100px de largura, em movimento.
  2. SILHUETA — o ícone em si, escolhido por forma única, não por pintura
             bonita (ver TowerStats.ACTION_ICONS).
  3. SELO  — o glifo no canto (X, bandeira, círculo, máscara). Sobrevive ao
             ícone ficar escuro demais ou parecido demais com o vizinho.

Detalhe que muda a estratégia: o RÓTULO já está escrito embaixo do botão.
O ícone não precisa se explicar pra um estranho — ele precisa ser
INCONFUNDÍVEL depois que se aprendeu uma vez. Por isso "diferente dos outros
três" vale mais aqui do que "literal".

É um nó FILHO do botão (full rect, MOUSE_FILTER_IGNORE) em vez de um
theme_override: os botões do dock usam o tema do jogo (ver MatchHUD.tscn,
ExtResource "1_theme") e sobrescrever o StyleBox `normal` apagaria a moldura
do tema junto. Como filho, ele desenha por cima sem tocar em nada — e herda
o `modulate` do pai de graça, então botão indisponível já esmaece o anel
junto (ver MatchUI._update_ui).
```

<a id="name-band-h"></a>
## `NAME_BAND_H`

```
Altura da tarja preta do nome no rodapé do botão — o selo tem que parar
ACIMA dela, senão cai em cima da palavra. Cópia de MatchUI.NAME_BAND_H; se
um dia mudar lá, muda aqui (são 25px desde sempre, não vale acoplar dois
arquivos de UI por um número).
```

<a id="apply-swatch"></a>
## `apply_swatch`

```
Mesmo anel, no dock ESQUERDO (2026-09-05, pedido do usuário: "padronizar,
pro player bater o olho e saber o que é cada um dos 4 botões ali").

O dock esquerdo precisa MAIS disto do que o direito, não menos: as quatro
ações são quatro objetos diferentes (máscara, bandeira, selo, espadas), mas
os quatro arquétipos são quatro retratos DO MESMO HERÓI — PORRADA, ELITE,
DISTÂNCIA e ESPECIAL do Gorlas são todos "um orc". A silhueta não tem como
separá-los; a cor tem.

E a cor não é nova: cada Slot_* do MatchHUD.tscn já carrega um nó `Swatch`
(azul / laranja / verde / lilás) que o _style_dock_button esconde desde
sempre. Ler a cor de lá em vez de inventar uma tabela aqui mantém UMA fonte
da verdade — quem quiser trocar a cor de um arquétipo troca no Inspector da
cena, onde já dava pra fazer isso.
```
