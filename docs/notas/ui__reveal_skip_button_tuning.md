# Notas de `scripts/ui/reveal_skip_button_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
reveal_skip_button_tuning.gd — os números do botão de PULAR A REVELAÇÃO
(ver scripts/ui/reveal_skip_button.gd) num Resource editável pelo Inspector,
regra do projeto. Instância padrão em
res://tuning/reveal_skip_button_tuning.tres.

Os valores nascem CASADOS com a plaquinha de ouro do herói
(HeroNameplateTuning.status_pip_*): mesmo corpo de letra, mesmo raio de
canto, mesma sombra. É o que faz o botão ler como o degrau de cima da mesma
coluna em vez de um enfeite novo pousado ali.
```

<a id="bloco-2"></a>
## `bloco-2`

```
A LUZ é a mesma receita dos botões do menu e da seleção de herói (ver o
bloco FILL_* em ui_kit.gd): a moldura CLAREIA e o miolo troca de cor SÓLIDA.
Nada por trás do botão — auréola foi tentada lá e aqui, e nas duas vezes o
que resolveu foi acender o DENTRO.

Quanto a moldura puxa pro branco.
```

<a id="bloco-3"></a>
## `bloco-3`

```
O POP: quanto o botão CRESCE no hover e ENCOLHE no toque. Cor sozinha não
se nota (relato do usuário 2026-09-07: "sem vida, sempre estático") — é o
movimento que lê como resposta, mesmos números dos botões do menu
(UIKit.HOVER_SCALE 1.11 / PRESS_SCALE 0.90).
```

<a id="bloco-4"></a>
## `bloco-4`

```
O botão PARADO respira (2026-09-07, pedido do usuário: "deve ficar pulsando
de leve pra sinalizar que é um botão e que é importante, pra não ficar
parado lá olhando pra tela"). É o mesmo raciocínio do pop de hover: cor
sozinha não se nota, movimento sim — só que aqui ele acontece ANTES de
qualquer gesto, que é justamente quem precisa ser chamado.

De LEVE de propósito: o botão flutua com a cabeça do herói e mora na faixa
do nome; um pulso grande ali vira tremor. Zero desliga.
```

<a id="canto"></a>
## `canto`

Grupo "Canto (tela sem dock)", 2026-09-25 — ver `ui__reveal_skip_button.md#canto`.
Tudo em pixel de TELA (o botão converte pro mundo). `corner_pulse_scale` 1,05 e não
os 1,12 do pulso de cima da cabeça: crescendo 12% no canto ele encostaria no grid.
