# Notas de `scripts/ui/first_match/coach_core_lesson.gd`

<a id="cabecalho"></a>
## `cabecalho` — a aula do CORE (2026-09-25)

Pedido do usuário depois de jogar com um amigo: o tutorial passava batido pelo
INTERROMPER e pelo MENTIR ("esse é o CORE do jogo"). O amigo só entendeu quando
o usuário explicou ao vivo que era pra ficar cancelando e mentindo, que mentir
faz o outro perder a carga, que o INTERROMPER só sai com a carga cheia (5
tracinhos, +1 por turno) e que isso se LÊ na plaquinha do rival.

Proposta aprovada ("sim isso... é o que falta"), cada cartão com mundo parado:

1. SUA CARGA — holofote na sua plaquinha (etapa `charge_mine`, antes do INTERROMPER)
2. INTERROMPER — "Cancele a torre dele!"
3. CARGA DELE — holofote na plaquinha dele (`charge_foe`, antes do MENTIR)
4. MENTIR — "Finja uma torre / Ele cancela? Perde a carga"
5. ELE CAIU! — espera a cena do golpe, para o mundo, holofote na régua zerada
6. LEIA A PLAQUINHA DELE — "Cheia: MINTA / Vazia: CONSTRUA" (`read_plate`), depois o FINALE

Pra o cartão dizer a verdade, a guia acerta as cargas (partida guiada é solo):
a sua ganha 1 se estiver vazia no `charge_mine`; a dele fica com EXATAMENTE 1
no `charge_foe`, então a mordida zera a régua (`InterruptCharges.lesson_set`).

O holofote recorta `game.hero_plate_rect[team]`, carimbado por
`HeroStatusStrip.draw` a cada desenho (mesmo esquema do `hero_gold_anchor`).
Véu, setona e anéis vêm de graça porque o coach devolve a plaquinha em
`marker_world_rect()`.

## Depois da aula (mesmo pedido)

- IA DIDÁTICA só no tutorial: nunca blefa (a partida inteira,
  `AiBrain._add_feint_options`) — o INTERROMPER do jogador sempre acerta obra
  de verdade; e com carga na mão SEMPRE morde a mentira dele
  (`post_lesson_bite`, via `force_ai_interrupt`). Sem carga ela não morde:
  senão a plaquinha dele mentiria. O dia fica aberto até a mordida
  (`holds_combat_for_bite`, teto `CombatPhase.max_seconds`).
- Dicas sem parar o tempo: `foe_charge_notice.gd` (toda noite, até selar a
  jogada, na plaquinha dele: CUIDADO! ELE TEM CARGA / SEM CARGA! CONSTRUA) e
  `interrupt_now_notice.gd` (no dia, ele erguendo e você com carga: ELE ESTÁ
  ERGUENDO! INTERROMPA!). As duas com setinha (`coach_side_notice`).

Chaves no `first_match_coach_tuning`: `charge_lesson_enabled`,
`post_hints_enabled`, `post_lesson_bite`. Nada testado ao vivo na entrega.
