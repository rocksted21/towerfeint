# net_charge_ghosts.gd

## cabecalho

Bug relatado em 2026-09-25: no online, no CLIENTE, o esqueleto do Caixão elite
do vampiro sumia antes de encostar na tropa inimiga.

Causa: o esqueleto é uma "tropa" (`outro == "charging"`) que o host tira de
`game.troops` no quadro do contato. O cliente desenha as tropas ATRASADO
(jitter buffer, `net_troop_buffer.gd`, ~60–300 ms atrás do host), mas apagava
o corpo assim que o retrato novo chegava sem ele. Correndo a 3x a velocidade
de tropa, nesse atraso o esqueleto ainda estava visivelmente longe do alvo.
De quebra, a explosão de ossos (`_spawn_bone_impact_effect`) é host-only e
nunca aparecia no cliente (padrão 2 do checklist do online).

Conserto: quando um `charging` sai do retrato, o cliente não libera o corpo —
guarda como fantasma e deixa ele terminar a corrida sozinho até a posição
DESENHADA do alvo (`charge_target_id`, que o host agora manda no retrato; o
`charge_target` vivo continua em `_SKIP_KEYS`, padrão 6). No contato solta a
explosão de ossos localmente e some. Dano/HP não mudam: continuam vindo do
host pelo retrato.

## tick

- Alvo: posição desenhada do alvo pelo `charge_target_id`. Se o alvo também
  sumiu (morreu), corre até o último `outro_target_*` recebido.
- Mesma velocidade (`charge_speed`) e mesmo raio de contato
  (`TroopMovement.CHARGE_COLLISION_RADIUS`) do host.
- `MAX_LIFE_SECONDS` (0,6 s) é o teto pra nunca ficar preso.
- Só anda com o mundo correndo (chamado no mesmo ramo de
  `_interpolate_troop_positions`).
