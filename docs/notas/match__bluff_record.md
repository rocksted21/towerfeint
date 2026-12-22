# Notas de `scripts/match/bluff_record.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
bluff_record.gd — A FICHA DO RIVAL (2026-09-23).

O PROBLEMA (playtest): o jogo estava dependendo demais de chute. A obra de
mentira é indistinguível da real POR PROJETO — então, se a evidência não vier
de FORA dela, não existe evidência nenhuma. A ficha é essa evidência de fora:
quantas vezes cada um já MENTIU nesta partida.

SÓ MENTIRA (mesmo dia, 2ª passada). A 1ª versão contava VERDADE também e
desenhava as duas colado no herói; ele reprovou ("ta poluindo mto") e cortou
a verdade: "não precisa das torres reais, as torres reais já estão no campo".
A verdade se lê no tabuleiro; a mentira some sem deixar rastro — é só ela que
precisa de memória.

O QUE CONTA — só blefe RESOLVIDO, nunca o que está de pé:
  - blefe ignorado que caiu sozinho (RitualProgress._reveal_ignored_feint)
  - blefe ABANDONADO (o herói saiu de perto; passa pela mesma função)
  - blefe mordido, endurecido ou não (RitualProgress._try_resolve_interrupt)
O blefe em pé fica fora de propósito: se ele entrasse, o placar entregaria a
resposta.

ONDE APARECE: 2ª linha da caixa do relógio, na dock direita
(scripts/ui/feint_tally_row.gd). Os dois times, pros dois jogadores.

ONLINE: estado que só o host escreve (padrão 1 da checklist do CLAUDE.md) —
entra em NetMatch.build_snapshot / _apply_snapshot pelo par net_state /
load_net_state (br_bl, br_rl), igual InterruptCharges e HeroStun.

A CÉLULA DA ÚLTIMA MENTIRA (3ª passada): on_lie guarda de onde ela veio, pra
máscara do efeito (feint_tally_fx.gd) estourar ali. Vai no retrato plana
(br_bc / br_rc = [x, y]); load_net_state aplica a célula ANTES do número, pra
quem vê o número subir já achar a origem certa.
```
