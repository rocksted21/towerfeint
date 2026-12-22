# Notas de `scripts/ui/beat_announce_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
beat_announce_tuning.gd — os números do ANÚNCIO DE VIRADA (2026-09-06).

Pedido do usuário depois de jogar o online: "quero um anúncio melhor de
virada de turno... na verdade eu nem sei se o número do turno está
aparecendo na tela; se estiver, está muito mal feito, eu nem consigo ver".

Ele estava certo nas duas pontas:
  1. O número nascia na fonte de FALLBACK do motor (Arial do sistema), em
     ouro, sem contorno, em cima de um campo de batalha claro. Era um
     "03" solto — nada dizia que aquilo era o TURNO.
  2. Pior: o anúncio contava tempo em `delta` (game.beat_pulse_left), e a
     virada cai exatamente dentro do congelamento dramático, onde
     Engine.time_scale é 0 e delta chega zero. O anúncio ficava preso no
     primeiro quadro — e o primeiro quadro é justamente o de alfa 0 (ele
     nasce em fade-in). Ou seja: durante a fase de decisão inteira o número
     simplesmente NÃO APARECIA, e só voava lá na frente, quando o mundo
     voltava a andar. Ver o cabeçalho de match_beat_flight.gd.

Instância padrão em res://tuning/beat_announce_tuning.tres.
```

<a id="plate-color"></a>
## `plate_color`

```
Fundo da faixa. Escuro e opaco o bastante pra o texto não competir com o
campo de batalha embaixo — este anúncio passa por cima do jogo.
2026-09-07: 0.72 -> 0.9. Com a palavra EVENTO embaixo do número o cartaz
ficou grande o bastante pra pegar placa de herói e barra de vida por baixo, e
no meio-transparente as duas coisas se misturavam (visto na bancada,
tools/EventShot.gd).
```
