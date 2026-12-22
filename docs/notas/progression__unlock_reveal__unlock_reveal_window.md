# unlock_reveal_window.gd

## cabecalho

Pedido do usuário em 2026-09-24: o "DESBLOQUEADO!" morava espremido no painel
da tela de fim de partida, em letra miúda, junto do XP. "Tem que fazer uma
janela própria pra isso, pra mostrar pro jogador que ele GANHOU ALGO, que ele
PROGREDIU no jogo, que ele tem algo pra mudar, fazer build. Um aviso forte."
E depois: "só das coisas que desbloqueou". XP, nível e cristais continuam na
tela de fim (`ProgressionResultPanel`).

Fluxo:

1. `MatchUIGameOver._show_game_over_screen` monta a tela de fim normalmente e
   chama `UnlockRevealWindow.open_if_pending(game, not online)`.
2. Sem nada em `Progression.pending_unlocks()`, não acontece nada.
3. Com novidade, a janela (CanvasLayer 11, acima da tela de fim que é 10)
   espera `delay_s` em tempo de parede pra deixar o VITÓRIA/DERROTA ser lido,
   e aí sobe: clarão dourado, painel estourando, cartões entrando um a um,
   título pulsando, som `ConquistaEvento`.
4. Os ids só viram "vistos" (`mark_unlocks_seen`) quando a janela desenha. Quem
   sai da tela de fim antes do atraso vê a janela na próxima partida.

Botões:

- **VER BUILDS**: sai da partida pra HeroSelect com o herói no palco e a
  janela de BUILDS aberta na página da novidade (variante já na aba do
  arquétipo). O recado atravessa a troca de cena em `BuildsJump`. Quando a
  única novidade com destino é um HERÓI, vira **VER HERÓI** (abre a seleção
  com ele no palco, sem janela). O TURNO ZERO não tem destino, então fica só o OK.
- **OK**: fecha e devolve a tela de fim.
- No ONLINE não existe VER BUILDS: sair dali derrubaria a sala/revanche. O
  selo NOVO do BUILDS ([[project_selo_novo_builds]]) guia depois.

Variante usa a arte da torre; o resto usa o ícone da página do BUILDS (os
mesmos da trilha), pintado de ouro. A linha de baixo é
`ProgressionCatalog.where_of` (a do evento foi encurtada pra "Eventos nas
próximas partidas", que já tinha tradução).

Antes disso, o tutorial/sala que não "conta" (`counts_this_match` falso)
escondia o bloco inteiro, inclusive o desbloqueio. Agora a janela sai sempre
que houver pendente, conte a partida ou não.

## tuning

`res://tuning/unlock_reveal_tuning.tres`: atraso, número de cartões, clarão,
estouro do painel/cartões, pulso do título e os dois sons (vazio = mudo).

## antes da tela de fim

2026-09-24, 2º pedido: "esses modais têm que aparecer ANTES da tela de game
over" (caso do tutorial -> LUMALI). A tela de fim nasce escondida
(`visible = false` na CanvasLayer dela) e o OK da janela a revela. O hino do
vencedor já toca por baixo. Atraso padrão caiu de 1,4s pra 0,4s.
