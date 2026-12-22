# Notas de `scripts/ui/lobby/ranked_banner.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
2026-09-22, o mockup A do canvas "Mockups ONLINE / RANQUEADA" virando código.
O porquê está em ui__lobby__lobby_layout.md#a-fila-e-a-tela.

A ORDEM DENTRO DO CARTAZ é a ordem da pergunta que o jogador faz: QUEM SOU
(emblema + nome da faixa), QUANTO TENHO (pontos, corpo 40), QUANTO FALTA
(barra + "+160 PRA OURO") e só então O BOTÃO. Inverter isso — botão em cima —
deixa o resto parecendo legenda.

O que NÃO entra aqui:
- V/D. O da temporada mora na tela TEMPORADA e o da vida toda na RANKING;
  são dois números diferentes e não podem aparecer juntos
  (ver ui__season_screen.md#quase-la).
- O delta da partida ("+25 na vitória"). Ele depende da força do rival
  (Ranking._match_delta) e sairia mentindo com um número fixo.

SEM CONTA o cartaz não mostra zeros: mostra o emblema apagado, "SEM CONTA" e
"ENTRE PRA VALER PONTO". O botão JOGAR continua no lugar e é ele que abre a
tela de conta (lobby_screen._on_ranked_pressed já fazia isso) — a porta é o
mesmo botão, não um aviso separado.

O emblema é o TierBadge e usa os PNGs da nova família (medidas em
ui__faixas_arte.md#medidas).

REPINTA por sinal, nunca por quadro: `Ranking.changed` e `Account.changed`,
conectados no lobby_screen.
```
