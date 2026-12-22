# Notas de `scripts/net/net_endgame.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
net_endgame.gd — o que acontece DEPOIS do apito final numa partida online.

─── REDESENHO 2026-09-04 (pedido do usuário) ───
Antes esta tela tinha 3 botões (revanche por acordo mútuo / trocar de
personagem / sair). Um bug de FORA daqui (hero_select.gd não derrubava a
sessão no VOLTAR — ver hero_select_online_sync.gd) deixava o lobby travado
cinza depois de qualquer volta durante um teste. Aproveitando a correção,
o usuário pediu um fluxo mais simples e automático:
  1. O apito final já mostra o herói vencedor dançando (victory_hero_stage).
  2. Depois de alguns segundos os DOIS jogadores caem sozinhos na tela de
     personagens — sem precisar apertar nada. Não precisa trocar mensagem
     nenhuma pra isso: os dois lados reagem ao MESMO game_over (estado
     sincronizado pelo host), então os dois relógios de espera disparam
     juntos.
  3. A tela de personagens virou o novo "aperto de mão" — ver
     hero_select_online_sync.gd: quem escolhe primeiro espera o outro; só
     quando os dois escolheram a partida recomeça, DIRETO pro cena2.tscn,
     sem passar pelo lobby de novo (a sala da Fusion nunca caiu no meio
     disso — NetManager é autoload).
  4. A ÚNICA saída que derruba a sala de verdade é o VOLTAR da tela de
     personagens, ou o "Sair do Jogo" abaixo pra quem não quer nem esperar
     o dançarino.

Continua RefCounted com teardown() pelo mesmo motivo de sempre: sinal de
autoload (NetManager) segurando um objeto vivo depois que a cena dele
morreu — ver arcane_feint_match.gd::_exit_tree().
```

<a id="bloco-2"></a>
## `bloco-2`

```
O outro lado já tinha sumido ANTES desta tela nascer (desconexão no meio
da partida — ver NetMatch._on_peer_left, que acaba a partida ali mesmo).
Sem isto o relógio de 4s levaria este jogador pra tela de personagens pra
esperar pra sempre a escolha de alguém que não está mais na sala.
```

<a id="bloco-3"></a>
## `bloco-3`

```
"quit" do outro lado ("Sair do Jogo" aqui, ou VOLTAR na tela de
personagens dele). Sem escutar isto, o aviso chegava numa tela que não
ouvia ninguém: o `peer_left` da Fusion só aparece quando a sala percebe
a saída (pode demorar), então até lá este lado seguiria o relógio de 4s,
cairia na tela de personagens e ficaria esperando pra sempre uma escolha
de alguém que já foi embora.
```

<a id="wait-then-advance"></a>
## `_wait_then_advance`

```
Espera o dançarino da vitória aparecer e manda os dois pra seleção de
personagem sozinho — sem sinal de rede nenhum, porque o game_over que
disparou esta tela já chegou sincronizado nos dois lados (ver
MatchUI._show_game_over_screen / core_death_sequence.gd).
```
