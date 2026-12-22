# net/spectate_match.gd

<a id="cabecalho"></a>
## `cabecalho`
A partida vista pela PLATEIA. Quem assiste roda a partida como o convidado
(`online_local_team = "red"`, `net_match` no papel `client`), e esta camada
tira o que é de jogador:
- **tampa** (Control de tela inteira, camada 150) come todo toque enquanto a
  partida corre; no fim some, pra tela de placar funcionar. O toque no
  tabuleiro também é barrado na fachada (`arcane_feint_match._input/_unhandled_input`);
- **HUD do jogador escondida** a cada 0,5 s (docks, 2x, disputa, menu de torre);
- **selo** ASSISTINDO + VIRADA N + SAIR no alto (SAIR / voltar = larga a sala);
- **fim**: sem prêmio, ranking, placar de rival nem janela de desbloqueio
  (`match_ui_game_over` sai antes), volta pra sala em `END_RETURN_SECONDS`
  continuando na plateia;
- a tela de loading não espera ninguém (`LoadingPeerGate.needed`);
- desistência e revelação dizem AZUL/VERMELHO, nunca VOCÊ/INIMIGO.

`enter()` limpa o payload antes de montar a partida: sem `h2h` (placar de
rival), sem ranking, e aula vira partida simplificada comum (mesmo tabuleiro,
sem placa de lição). O `first_match_coached` do aparelho é guardado e volta
quando a sala nasce (`clear`).

Pendências conhecidas (não pesam no jogo dos dois):
- a skin do herói VERMELHO sai a do save de quem assiste (o convidado não
  manda a própria pra plateia);
- emote na partida não aparece pra plateia;
- aviso flutuante que o host escreve em primeira pessoa aparece igual.

<a id="lances"></a>
## `lances`
Os botões de reação (KKKK / UAU! / BOA!, no canto de baixo, onde era a dock)
só aparecem num LANCE, por `watch_react_window_seconds`:
- cena de cancelamento (`freeze_kind == "cancel"`): ERA FEINT! ou interromper
  que acertou — detectada por `freeze_started_ms` novo;
- dano grande num núcleo: `watch_react_core_damage` de vida dentro de
  `watch_react_core_window_seconds`, uma vez por núcleo por virada.
Uma reação por lance (tocar apaga os botões) e no máximo
`watch_reacts_per_beat` por virada — contado aqui E no dono da sala (lá é o
que vale). Tudo lido do estado que a partida já tem, a cada 0,5 s
(`watch_moments.gd`).

