# season.gd — a TEMPORADA da ranqueada

<a id="cabecalho"></a>
## `cabecalho`

```
Feita em 2026-09-21 (§4 do docs/PLANO_ranqueada.md). Ciclo de 14 dias com
reset mole, prêmio pelo PICO e contagem regressiva.

Arquivos:
- scripts/ranking/season.gd — RankedSeason: só datas e contas (estático).
- scripts/ranking/season_tuning.gd + tuning/season_tuning.tres — os números.
- Ranking (ranking.gd) — guarda `season`, `peak`, `season_matches`,
  `pending_prize` no user://ranking.cfg, por conta, e roda `refresh_season()`.
- scripts/ui/ranking/season_prize_modal.gd — o anúncio da virada.

`refresh_season()` é barato e idempotente: roda no login da conta, ao começar
uma partida ranqueada e toda vez que Lobby / RANQUEADA / RANKING abrem. Não
existe temporizador nenhum — a virada é descoberta ao olhar o relógio.

Conta NOVA (ou save de antes disto) entra na temporada de agora sem perder
ponto e sem prêmio: `season == RankedSeason.NONE`.
```

<a id="calendario"></a>
## `calendario`

```
14 dias, e não 15, porque 14 é múltiplo de semana: a virada cai sempre na
mesma hora do mesmo dia. `epoch_date` tem que ser uma SEGUNDA-FEIRA — é isso
que faz toda temporada fechar no domingo 23:59. O epoch de hoje é 2026-09-21,
que é segunda.

A virada é no domingo 23:59 no FUSO do aparelho, mas a HORA vem do servidor
(ver #relogio-do-servidor). Até 2026-09-23 era o relógio de parede do
celular, e adiantar o relógio virava a temporada antes.
```

<a id="relogio-do-servidor"></a>
## `relogio-do-servidor`

```
2026-09-23. Toda resposta do LootLocker traz o cabeçalho `Date` (UTC).
ServerClock (scripts/ranking/server_clock.gd) guarda a diferença entre ele e
o relógio do aparelho; RankedSeason.now_unix() = hora do servidor + fuso do
aparelho (bias). Trocar o fuso desloca no máximo algumas horas; trocar a
hora não muda nada.

`refresh_season()` SÓ vira com ServerClock.known() — sem ter ouvido o
servidor nesta abertura do app, espera. O `sync()` chama `refresh_season()`
logo depois do login, então a virada acontece assim que a rede responde.
Antes disso a contagem da tela usa o relógio do aparelho (só texto).

Save com temporada maior que a de agora (relógio adiantado antes desta
correção) não vira pra trás: espera o tempo real passar dela.
```

<a id="lista-na-virada"></a>
## `lista-na-virada`

```
O metadata do leaderboard agora é "V-D-NV-T" (T = índice da temporada).
Quem não abriu o jogo desde a virada continua no servidor com o ponto velho;
`_parse_items` aplica a queda (points_after_reset) nessas linhas na hora de
mostrar, reordena e renumera. A própria posição (`rank`) sai dessa conta.

Não usamos o reset agendado do LootLocker de propósito: ele apagaria a cópia
do servidor, que é o backup de quem troca de aparelho (`_pull_member`).
`_pull_member` ignora cópia do servidor de temporada ANTERIOR à do save.
```

<a id="reset-mole"></a>
## `reset-mole`

```
Na virada: `pontos = max(0, pontos - reset_drop)`, com reset_drop = 600 —
duas faixas. NÃO zera, e por isso mantém a ordem de quem estava na frente.

Aqui o PISO de faixa não vale: a queda é o ponto da coisa. Quem segura é o
`floor_points` global (0). O piso de faixa continua valendo pra DERROTA, que
é outro assunto (ver ranking__ranking.md#piso).

Ficou meses sem abrir? Cai UMA vez só e ganha UM prêmio. Somar as quedas das
temporadas que ele não jogou seria só punir quem voltou.

A força escondida do plano (§2) ainda não existe — hoje a fila não filtra por
elo (skill_buckets_enabled = false), então não há o que preservar na virada.
```

<a id="pico"></a>
## `pico`

```
O prêmio sai do PICO da temporada (`peak`, o maior ponto alcançado), nunca de
onde ela terminou. Se dependesse do fim, quem chegou em RUBI PARA DE JOGAR nos
últimos 3 dias pra não cair — justo quando a fila mais precisa de gente.

`peak_prizes` é indexado pela faixa: 100 / 250 / 500 / 1000 / 2000 / 4000
cristais de PEDRA a MESTRE. Quem não jogou nenhuma partida ranqueada na
temporada (`season_matches == 0`) não ganha nada.
```

<a id="anuncio"></a>
## `anuncio`

```
Os cristais são PAGOS na hora da virada (Progression.grant_crystals), dentro
do `refresh_season()`. O `pending_prize` é só o aviso que ainda não foi lido —
assim ninguém perde cristal por fechar o jogo antes de ver a tela.

SeasonPrizeModal.maybe_open(self) abre no Lobby, logo depois do convite do
Google, e `claim_prize()` apaga o aviso no OK.
```

<a id="contagem"></a>
## `contagem`

```
A linha da temporada fica SEMPRE no ar (mudado no mesmo dia, pedido dele:
"isso tem que ficar em algum lugar do jogo direto na cara"). O que
`countdown_days` (5) controla NÃO é aparecer ou não, é a RETA FINAL:

- dias normais: "TEMPORADA 1   13 DIAS", em cinza (`banner_text`/`days_text`);
- últimos 5 dias: "ACABA EM 3 DIAS" / "ACABA AMANHA" / "ACABA HOJE", em
  dourado (`urgent()` diz quando trocar a cor).

Onde aparece: debaixo do botão RANQUEADA no lobby ONLINE — que é a primeira
coisa da tela —, na tela da fila e no RANKING (junto do PICO).

NÃO existe chave de obra pra virar a temporada. Teve uma nas Opções por
alguns minutos e ele mandou tirar: o lugar disso é o jogo, não o menu de
debug.

"ACABA AMANHA" sem til de propósito: a fonte pixel não tem maiúscula acentuada
(ver o cabeçalho de progression/… e a regra do kit). O `UIKit.pixel_label` já
dobra o acento, mas escrever sem já evita a dúvida.
```
