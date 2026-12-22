# Notas de `scripts/ui/speed2x_button_fx.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
2026-09-18. O usuário aprovou o ícone (raio, PixelLab) e pediu pra pensar as
animações antes de implementar: "teriam que ser 3? ou duas só?".

A resposta que ele topou: DOIS looks persistentes, não três.
  apagado   fora de combate (JANELA — "no turno do player esse botão fica
            desligado, apagadinho, esmaecido"), ou ninguém votou ainda.
  aceso     alguém votou (eu ou o parceiro) — pulso rápido e forte, pedido
            explícito depois de eu propor um pulso lento: "pode fazer com
            que o player não repare direito... pode deixar mais rápido e
            forte".
Mais um LAMPEJO de um tempo só, na borda exata em que o parceiro confirma
(os dois votos ficam true ao mesmo tempo) — e depois volta pro MESMO aceso
de antes, não um terceiro estado permanente ("dá um pulso no ícone e deixa
ele como estava quando estava pedindo o clique").

POR QUE SÓ NO COMBATE
O botão existe pra não esperar parado vendo uma tropa sozinha atravessar a
lane — isso só acontece durante o COMBATE (`TurnPhase.locked_by_phase()`).
Na JANELA (decisão) ele não faz sentido: o jogador está ocupado decidindo, e
apagar o botão ali é o oposto do resto do dock (que acende na JANELA e apaga
no combate) de propósito — é a mesma exceção que JUNTAR e INTERROMPER já
fazem, cada um do seu jeito.

SEM FUNDO
"ele nem precisa de fundo... pode ser o ícone solto lá mesmo, só uma sombra
leve atrás" — por isso MatchUI._make_ui zera os quatro estilos do Button
(StyleBoxEmpty) e desenha uma cópia preta e deslocada do próprio ícone atrás
dele (`IconShadow`), em vez do retângulo padrão dos outros botões de dock.

POR QUE TWEEN E NÃO SPRITESHEET
Só existe UM frame de arte (o raio do PixelLab); toda a animação é
scale+position por cima dele via Tween (mesmo padrão de
MatchUIDock._flash_button_click), sem gerar quadros novos. Mais barato e
mais simples de ajustar amplitude/velocidade sem voltar no PixelLab.

2ª PASSADA (mesmo dia)
O usuário testou e pediu três ajustes:
  1. Tirar o texto "1x"/"2x" de vez — o ícone já fala sozinho
     (`_style_dock_button(..., show_name=false)`).
  2. Acender ao passar o mouse (cresce + brilha; o som "Hover" já vinha de
     `MatchUI._add_ui_hover_sound`, chamado pra este botão desde a 1ª versão).
  3. O pulso de escala+cor da 1ª versão "ficou feio... duro" — trocado por um
     HOP de verdade: sobe com leve esticada, desce com leve achatada (feito
     mola, easing OUT na subida / IN na descida), na METADE da velocidade
     (cada perna foi de 0,12s pra 0,24s). O lampejo de confirmação virou um
     hop maior (TRANS_BACK/BOUNCE) em vez do flash branco-amarelo antigo.
```

<a id="pedido-na-cara"></a>
## `pedido-na-cara`

```
2026-09-25. "quando eu clico pra pedir speed2x pro oponente... a notificação
está ruim, tem que ser mais na cara, tem que pular mais forte."
  - Pedido do ADVERSÁRIO (vermelho, esperando eu aceitar): um pulo grande de
    chegada (arrival_*) e depois um pulo forte em loop (request_*), em vez do
    pulso leve de 3 px. O pulso leve continua pro MEU pedido e pro 2x ligado.
  - Trava: "se eu ficar clicando muito e ele aceitar, ainda posso dar mais um
    clique sem querer e parar o speed2x". Cada clique aceito ignora os
    seguintes por click_lock_sec; quando o 2x LIGA, o botão ignora cliques
    por accepted_lock_sec. Relógio de parede (Time.get_ticks_msec), porque o
    2x mexe no Engine.time_scale.
Números em res://tuning/speed2x_button_tuning.tres (TuningHub).
```
