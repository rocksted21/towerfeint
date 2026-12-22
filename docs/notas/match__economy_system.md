# Notas de `scripts/match/economy_system.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
economy_system.gd — quem ESCREVE a renda e os custos de ação da partida a
cada virada, a partir de res://tuning/economy_tuning.tres (ver EconomyTuning,
que explica por que a economia é em degrau e por que os custos sobem junto).

Peça separada, e não mais um punhado de linhas em arcane_feint_match.gd, pela
regra do projeto (ver feedback_modular_code): o arquivo da partida já é o
maior do repositório e economia é assunto próprio.

─── POR QUE ESCREVER NOS CAMPOS EM VEZ DE PERGUNTAR ───
Os custos são lidos como `game.INTERRUPT_COST` em uns 30 lugares. Trocar
tudo por `game.economy.interrupt_cost()` seria mexer em order_planning,
tower_context_menu, net_match, ai_brain, tutorial e emote_system de uma vez,
por nenhum ganho — e cada um desses é um lugar onde dá pra esquecer um.
Aqui os campos continuam onde sempre estiveram; só passam a ser reescritos.

─── ONLINE ───
Nada disto precisa viajar. Host e cliente calculam do MESMO `beat`, que já
anda no retrato (ver NetMatch.build_snapshot), então os dois chegam no mesmo
número sozinhos. O cliente aplica no `client_process` pelo mesmo motivo que
o host aplica no `_start_beat`: sem isso a HUD dele mostraria o preço da
fase 1 a partida inteira, enquanto o host cobra o da fase 2.
Renda, ritmo E preços moram todos no EconomyTuning desde 2026-09-06 (a antiga
PriceTuning foi dissolvida — preço só quer dizer algo lido junto da renda).
Este sistema reescreve os campos do `game` todo beat pra HUD e cobrança nunca
discordarem.
```
