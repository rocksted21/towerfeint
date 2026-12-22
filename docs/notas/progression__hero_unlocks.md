# Notas de `scripts/progression/hero_unlocks.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
hero_unlocks.gd — HEROI TRANCADO NA SELECAO. HISTORICO (2026-09-09 a
2026-09-22).

LIBERADA em 2026-09-22 (pedido do usuario): TAUGHT_GATE esta vazio, Lumali
joga normal como os outros tres. O resto desta nota descreve o mecanismo
como ele funcionava enquanto a porta existia — fica pra quando/se um novo
eixo de heroi trancado usar a mesma peca.

O PEDIDO ORIGINAL: "por que libera o slime Lumali... deixa ele bloqueado la
na selecao" — a resposta a pergunta "o que o veterano ganha por ensinar?".

E o primeiro eixo de metaprogressao do jogo que NAO se compra jogando sozinho.
Todos os outros (variantes por construcoes, ultimates por vitorias de heroi,
hinos, emotes por nivel) sao coisas que se moem em partida. Este so abre
fazendo uma coisa pelo OUTRO: entrar como veterano numa sala de PRIMEIRA VEZ e
ficar ate o fim.

VALE MESMO PERDENDO. O que se esta pagando e o tempo de quem ensinou, nao a
vitoria — e um veterano que precisasse GANHAR do novato pra receber seria
exatamente o incentivo errado.

Onde cada peca mora:
  • a contagem: ProgressionStore.taught_matches (conta/"ensinou" no
    user://progression.cfg);
  • quem soma: Progression.note_taught_match(), chamada em
    match_ui_game_over quando MatchConfig.teaching_as_veteran();
  • a regra (quem esta trancado e por quanto): a const TAUGHT_GATE aqui;
  • a cara de trancado: scripts/ui/hero_select/hero_card_lock.gd — silhueta
    preta, "???" no lugar do nome e a META no chip, o mesmo padrao do codex;
  • o aviso DESBLOQUEADO: entra em Progression._all_unlocked_ids como
    "heroi:slime", e ProgressionCatalog sabe dar rotulo e "onde".

TAUGHT_GATE tem UM heroi de proposito. O eixo e novo e e bom que a primeira
porta seja barata (uma aula) — se ela virar tres, o veterano desiste antes de
ver o premio.
```
