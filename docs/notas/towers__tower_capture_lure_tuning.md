# Notas de `scripts/towers/tower_capture_lure_tuning.gd`

No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_capture_lure_tuning.gd — os números do CHAMARIZ DA RELÍQUIA
(2026-09-21): a torre neutra respirando pra dizer "me clica".

Regra do projeto: valor de tuning vira Resource editável pelo Inspector, não
const espalhada pelo script. Instância padrão em
res://tuning/tower_capture_lure_tuning.tres. Quem lê é
scripts/towers/tower_capture_lure.gd.
```

<a id="glow-color"></a>
## `glow_color`

```
A cor pra onde o corpo da torre é puxado no auge da respirada. Ouro morno de
propósito: é a mesma língua do estandarte e da seta de posse da relíquia
(ForgeOwnerArrow, chip do tower_hint_chips) — o jogador aprende UMA cor pra
"isto se toma", em vez de mais um sinal novo pra decorar.

É um lerp a partir do modulate base, então funciona nos dois casos: a
relíquia neutra sai do cinza e CLAREIA; a relíquia já capturada pelo rival
sai do branco e AMARELA. Nos dois o olho pega o movimento.
```
