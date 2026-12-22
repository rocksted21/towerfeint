# Notas de `scripts/rituals/feint_lock.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
feint_lock.gd — "OU BLEFA, OU INTERROMPE" (2026-09-22).

O PROBLEMA. O stun estava fazendo dois trabalhos ao mesmo tempo: "você leu
errado" (mordeu mentira / blefou e ninguém mordeu) e "pedágio por sair do
blefe". Como HeroStun usa `maxi`, quando as duas causas caíam na mesma virada
o jogador pagava UMA vez só. Daí os dois furos que ele achou jogando:

  1) P1 blefa, P2 blefa, P2 interrompe o blefe de P1.
     P2 levava o stun da mordida e mais nada — o blefe do P2 saía DE GRAÇA,
     porque a punição que ele já ia pagar absorvia a do blefe abandonado.

  2) P1 constrói de verdade, P2 blefa, P2 interrompe P1.
     O blefe virava CAMUFLAGEM barata: 1 virada de stun do P2 contra a torre,
     o progresso e o ouro do P1 (cancel_refund_ratio = 0).

A REGRA QUE RESOLVE OS DOIS: blefe e interromper não coexistem. Com um blefe
seu de pé (vaga ativa OU vaga de pausa), INTERROMPER está desligado — botão
apagado no dock, clique recusado, IA e rede idem. Se o blefe for mordido ou
revelado nesta virada, a trava continua até a próxima virada mesmo depois que
o projeto sai da vaga. `BluffRecord.lied_this_beat` mantém esse estado e o
sincroniza pela rede. O stun continua bloqueando também a virada seguinte ao
abandono do blefe.

Ao revelar ou ter o blefe mordido, o mesmo time não pode interromper durante
essa virada. O projeto mordido pode resolver como obra real, mas isso não
apaga a trava de interrupção do blefador.

ONDE ELA MORA. Um lugar só: `InterruptCharges.can_spend` chama
`FeintLock.blocks_interrupt` antes de qualquer outra conta. Todo mundo já
pergunta pro can_spend (match_ui_hud, order_planning, ritual_progress,
ai_brain, net_match, teaching_puppet), então dock, IA, online e resolução
concordam sozinhos — mesmo padrão de `FeintAffordability.opening_rush` dentro
de `foe_can_bite`. Os pontos que mostram TEXTO têm a checagem repetida só pra
não anunciar uma recarga que não é o problema: `_interrupt_now`, o commit do
alvo em order_planning e `_try_resolve_interrupt`.

A trava vale inclusive com as cargas desligadas (`tuning.enabled = false`):
ela é regra de design, não economia de carga.
```

<a id="ultimate"></a>
## `ultimate` (2026-09-23)

```
OU BLEFA, OU ULTIMATE. Mesma regra, outro verbo: com blefe seu de pé o
ULTIMATE apaga (TurnPhase.can_use_ultimate, que é quem o botão, a IA e o host
online perguntam). Antes, ultimate com blefe de pé derrubava a mentira na
hora (_drop_abandoned_feint) — era revelação, não leitura. Agora é leitura:
ultimate disparado com obra de pé = obra de verdade. Tocar no botão apagado
mostra a mesma caixinha do INTERROMPER, do lado de dentro da dock esquerda
("OU BLEFA, OU ULTIMATE!", InterruptLockNotice kind "ultimate").

blocks_chest: a terceira, do BAÚ DA ULTIMATE (ver
docs/notas/events__ult_chest.md).
```
