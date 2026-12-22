# Notas de `scripts/ui/debug/damage_probe.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
damage_probe.gd — SONDA DE DANO da reta final da partida (2026-09-14).
```

─── O PEDIDO ───
"Debug de dano de tropas e torres, todo dano vai ficar no output. Mas só
comece quando falta 3 minutos pra acabar a partida — é nessa hora que o jogo
não avança, tudo morre."

A partida tem teto de 7 min (`comeback_lane_tuning.tres`,
`match_time_limit_seconds = 420`), então a janela abre aos 4:00 e vale pelos
180 s finais (`WINDOW_SECONDS`). O relógio é o MESMO do teto de tempo
(`game._match_elapsed_seconds`, que já desconta pausa e acompanha o 3x), então
no `speed 3x` a janela abre na hora do JOGO, não na do relógio de pulso.

─── POR QUE NO FUNIL, E NÃO EM CADA ATACANTE ───
`TroopCombatDamage._damage_group` é por onde passa TODO dano que entra numa
tropa — o próprio arquivo já diz isso por causa do número que sobe da cabeça.
Instrumentar lá cobre torre, tropa, ultimate, fogo, ácido, ricochete e
explosão de morte de uma vez, em vez de espalhar print por 43 chamadas.

Três ganchos, uma linha cada:
- `scripts/troops/troop_combat_damage.gd` — `before()` antes do golpe e
  `note_troop_hit()` depois (mais `note_absorbed()` quando a defesa engole
  tudo, que é o outro lado do "nada avança": ninguém morre).
- `scripts/towers/tower_damage.gd` — carimbo de QUAL torre, no `_tower_damage`.
- `scripts/troops/troop_movement.gd` — o golpe no núcleo.
- `scripts/match/match_loop.gd` — o `tick()`, colado no do teto de tempo.

─── QUEM BATEU ───
Duas fontes, nesta ordem:
1. o carimbo da torre, válido só no frame em que foi deixado
   (`Engine.get_process_frames`) — dá `TORRE alcance N2 az(4,3) [orc]`;
2. `get_stack()`, pulando os repasses de `_damage_group`, o que dá
   `troop_lich:_cast:145`. Só responde rodando pelo editor / com depurador;
   sem ele a linha sai `?` e o resto do log continua valendo.

─── O DANO QUE APARECE É O QUE ENTROU ───
`applied` sai da diferença de HP do grupo, então overkill não vira número
inflado — é a mesma conta do número que sobe da cabeça. O que o atacante
PEDIU aparece entre parênteses quando é maior. Os HP estão na escala interna
(x10, `DAMAGE_SCALE`), igual ao número da tela.

─── O FREIO ───
Uma debandada de 60 tropas com print por golpe afoga o output e derruba o fps
— justamente o quadro que a sonda quer observar. `MAX_LINES_PER_SECOND = 120`;
o que passar disso é contado e sai no resumo como "linhas engolidas".

─── O RESUMO É A RESPOSTA ───
A cada 10 s: dano por gaveta (torre / tropa / ultimate / núcleo / outro),
mortos por time, grupos e corpos vivos dos dois lados e o HP dos núcleos. É
essa linha que diz se "tudo morre" é dano demais da torre, tropa nascendo e
morrendo no mesmo lugar, ou dano nenhum entrando.

─── LIGA SOZINHA, E SÓ NO DEBUG ───
Não tem botão nas Opções: `OS.is_debug_build()` decide, igual à regra do
MatchDebug/MemProbe. Em build exportada a sonda nunca imprime. Partida nova
(relógio andando pra trás) fecha a janela e zera os acumulados.

<a id="report"></a>
## `report`

```
damage_probe_report.gd — só a FORMATAÇÃO das linhas da sonda de dano.
```

Separado pra sonda ficar com estado e freio, e o texto poder mudar sem
encostar na medição. Tudo `static`, sem estado. Formato de uma linha:

```
[DMG t=4:32 r=2:28] TORRE alcance N2 az(4,3) [orc] > esqueleto vm x3 N2 | -24 (pediu 30) | hp 120->96  MORREU x1
[DMG RESUMO t=4:40 r=2:20] dano: torre 4820 / tropa 3110 / núcleo 90 | mortos: az 31 vm 28 | vivos: az 6 grupos/18 corpos vm 7/21 | núcleo 18 x 14
```
