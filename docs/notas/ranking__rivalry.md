# rivalry.gd — placar contra cada rival

## cabecalho
Feito 2026-09-17. Pedido: "na tela de herói vs herói mostra o placar de
vitória e derrotas contra aquele player... a tela mostra pros dois".

- O rival é identificado pelo NOME que já chega no lobby, em minúsculas
  (`PlayerProfile.account_key`).
- Placar salvo por nome do rival em `user://rivalry.cfg`.
- O HOST põe o placar dele no `net_payload` (chave `h2h`, por TIME). O cliente
  aplica em `apply_net_payload`. Assim os dois leem o MESMO número, e no fim o
  cliente grava o número do host + o resultado (os dois saves convergem).
- O rival é travado no começo da partida (`_match_uid`): se ele cair, a vitória
  ainda é gravada contra ele.
- Aula e partida guiada não contam.

## vs
`scripts/ui/turn_zero/turn_zero_rivalry.gd`: nome do jogador embaixo do nome do
herói e "3 x 2" embaixo do VS (azul à esquerda nos dois aparelhos). O placar
some junto com o VS quando o baú do evento entra.
