# Notas de `scripts/ui/first_match/first_match_coach_tuning.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
first_match_coach_tuning.gd — os numeros da guia da primeira partida.
Recurso editavel no Inspector (tuning/first_match_coach_tuning.tres), padrao
do projeto: valor de tuning nao mora em const de codigo.

So o BEAT 2 por enquanto (placa "ERGA SUA TORRE"). Cada beat novo do
cronograma ganha seu proprio @export_group aqui.

REGRA ZERO: os corpos de fonte sao em pixel de TELA (a placa e desenhada numa
CanvasLayer, sem o zoom da camera). call_headline_size padrao 26, call_body_
size 18 — os mesmos pisos da tabela do CLAUDE.md. Se o texto nao couber
grande, e o texto que encurta (call_headline / call_body), nunca a fonte.

call_screen_nudge_y e NEGATIVO por padrao (-34): sobe a placa a partir do
centro da zona de construcao pra ela nao encostar no herói estacionado na
fileira de baixo (ver project_heroi_estacionado_no_dock na memoria).
```

## call_dim_alpha / call_wrap_slack (2026-09-13)

- `call_dim_alpha` (0.78) — quanto a tela escurece atrás das placas da AULA DO
  COMBATE, pra o texto ser a única coisa em foco. 0 desliga.
- `call_wrap_slack` (16 px) — folga extra entre o texto quebrado e a borda,
  além das margens de borda. É a gordura que garante que a frase não encoste no
  vidro do celular.
