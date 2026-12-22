# PLANO — Ranqueada (fila, elo, temporada)

Proposta de 2026-09-20. Nada disto está no código ainda.

Hoje: qualquer partida online soma ponto no LootLocker (`ranking.gd`), inclusive
sala com amigo — dá pra combinar vitória. O plano separa as duas coisas.

---

## 0. Pré-requisito: a conta não pode ser o nome

Hoje `PlayerProfile.my_account_key()` = nome em minúsculas, e é ele que faz o
login de convidado no LootLocker. Quem digitar "lucian" **entra na minha conta
do ranking**. Com prêmio de temporada isso não para de pé.

**Correção:** gerar um `player_uid` (UUID) na primeira vez, guardado em
`user://player_profile.cfg`. O UID é a conta; o nome vira só etiqueta. Uma
linha no login, e destrava tudo o resto.

---

## 1. Duas escadas, separadas

| | SALA (amistoso) | RANQUEADA |
|---|---|---|
| como acha o rival | código / lista | fila automática |
| placar | V/D contra aquele rival (fica) | PONTOS + FAIXA |
| conta pro ranking | **não** | sim |
| revanche | à vontade | só depois de 10 min |

O placar entre rivais nas salas continua exatamente como está — é o "duelo
particular" e é bom. Só perde o vínculo com o leaderboard.

---

## 2. O elo: dois números, um aparece

- **Força (escondida):** é o que a fila usa pra parear.
- **Pontos (na tela):** é o que o jogador vê, sobe e desce.

Por que dois: o Elo puro trata 3 partidas como se fossem 3000 — o cara novo
demora 40 partidas pra chegar no lugar dele, e numa temporada de 2 semanas ele
nunca chega. O Glicko-2 resolve isso medindo a *incerteza*. Não precisa do
Glicko inteiro; basta o K decair:

| partidas da conta | K (quanto a força se mexe) |
|---|---|
| 1-5 | 80 |
| 6-15 | 40 |
| 16+ | 24 |

Efeito: o novo encontra a faixa dele em ~5 partidas em vez de 40.

**Pontos por partida:** +25 / -20 de base, ± até 15 pela diferença de força
(ganhar de alguém mais forte paga mais; perder pra mais fraco dói mais).

---

## 3. As faixas — e o PISO

| faixa | pontos | piso |
|---|---|---|
| PEDRA | 0-299 | 0 |
| BRONZE | 300-599 | 300 |
| FERRO | 600-899 | 600 |
| OURO | 900-1199 | 900 |
| RUBI | 1200-1499 | 1200 |
| MESTRE | 1500+ | 1500 |

Cada faixa tem 3 degraus de 100 (≈4 vitórias por degrau ≈ meia hora de jogo).

**O piso é a peça mais importante da lista inteira.** Chegou em OURO, nunca
mais cai pra FERRO. É o que o Clash Royale faz com os degraus dourados e o LoL
com o piso de tier: sem piso, o jogador perde duas e **para de jogar pra não
perder o que tem** — que é o pior resultado possível pra um jogo com pouca
gente na fila.

Subir de faixa é um momento de tela cheia, com trilha. (Você é DJ: a subida de
faixa é uma virada de música, não um popup.)

---

## 4. Temporada: 14 dias, não 15

**FEITO em 2026-09-21** — ver `docs/notas/ranking__season.md`. Fora o prêmio:
só os cristais estão pagando; emblema, skin e coroa da tabela ainda não existem.

15 dias anda pelo calendário: uma temporada acaba na terça, a outra no
domingo. **14 dias trava no domingo 23:59 e começa segunda.** Hábito de jogador
é semanal — o fim de semana vira sempre a reta final da temporada.

**Virada (reset mole, não zera):**
- pontos: `novo = max(0, antigo - 600)` → todo mundo cai 2 faixas, mantendo a
  ordem de quem estava na frente;
- **força escondida NÃO reseta** → a fila continua certeira desde a partida 1, e
  as primeiras vitórias voltam rápido (a sensação de "tô voando" da virada de
  temporada é isso).

**Prêmio pelo PICO, não pelo fim.** Se o prêmio depende de onde você termina,
quem chegou em RUBI para de jogar nos últimos 3 dias pra não cair. Pelo pico,
ninguém tem medo de jogar — e é justamente nos últimos dias que a fila precisa
de gente.

| pico | prêmio |
|---|---|
| PEDRA | 100 cristais |
| BRONZE | 250 |
| FERRO | 500 |
| OURO | 1000 + emblema da temporada |
| RUBI | 2000 + skin da temporada |
| MESTRE | 4000 + skin + coroa no nome até a próxima |

Top 3 absoluto: nome dourado no VS e na lista de salas. Prestígio custa zero e
vale mais que moeda.

---

## 5. A fila — o problema de verdade

Com 5 jogadores online, faixa apertada = ninguém joga. A fila tem que ser
teimosa:

- **Janela que abre:** ±80 de força no começo, +60 a cada 10s, aos 60s aceita
  qualquer um. Match ruim agora ganha de match perfeito nunca.
- **Não parear com o último rival por 10 min** (mata o "a gente entra na fila
  junto e fica trocando vitória").
- **Jogar enquanto espera:** apertou PROCURAR, pode começar uma partida contra
  a máquina; achou rival, a busca interrompe e a ranqueada assume. É o truque
  do Swords & Soldiers e aqui sai quase de graça — o modo AI já existe.
- **90s sem ninguém:** oferece partida contra bot. Não dá ponto, mas dá cristais
  e conta pra missão do dia. Fila vazia nunca pode ser tela parada.
- **"3 NA FILA AGORA"** na tela de busca: saber que tem gente é metade da
  paciência.
- **HORA RANQUEADA (20h-22h):** cristais em dobro nessa janela. É o item de
  maior retorno da lista inteira pra um jogo pequeno — concentra a população
  toda no mesmo horário *e* cria a hora marcada do dia.

**Como parear sem servidor** (aproveitando o que já existe): quem procura cria
uma sala Photon invisível pro navegador de salas, com propriedades
`mm=1, temporada, forca, tid`. Ao mesmo tempo varre a lista e **só entra em sala
com `tid` menor que o seu** — assim, entre dois jogadores, só um entra e o outro
espera; nunca os dois ao mesmo tempo. O `_publish_room_list` filtra `mm=1` pra
essas salas não poluírem a lista de amistosos.

---

## 6. Voltar todo dia (o resto do gancho)

- **Primeira vitória do dia = cristais em dobro.** O mecanismo de retorno mais
  provado que existe em celular.
- **Missão do dia:** "GANHE 2" → cristais. Uma só, curta, sem lista.
- **Sequência:** 3 vitórias seguidas = +10 pontos extras por vitória enquanto
  durar. Acelera quem é forte a sair da faixa errada — importante numa escada
  com pouca gente.
- **Contagem regressiva no botão:** "ACABA EM 3 DIAS" nos últimos 5 dias.

---

## 7. Manipulação

O que o plano resolve: sala não dá ponto; sem revanche imediata; vitória
repetida contra a mesma conta na temporada paga menos; desistir/cair = derrota
(já existe em `net_surrender.gd`).

O que **não** resolve, e é honesto dizer: os pontos vivem no aparelho e são
enviados pelo próprio cliente. Quem editar `user://ranking.cfg` sobe sozinho.
Conserto de verdade = servidor. Barato agora e certo depois:

> **Enviar o RESULTADO, não o ponto.** Os dois lados mandam
> `{temporada, vencedor_uid, perdedor_uid, duração, semente}`. Hoje o cliente
> calcula os pontos; no dia em que existir servidor, ele recalcula a escada
> inteira do histórico e ninguém precisa reescrever nada. Resultados que não
> batem entre os dois lados ficam marcados.

---

## 8. FASE 2 — a aposta (opcional, mas é o gancho que só ESTE jogo tem)

O Marvel Snap vive de uma coisa: você pode **dobrar** a aposta e pode **recuar**
antes do fim perdendo pouco. Isso transforma a escada num jogo de leitura.

Tower Feint já é um jogo de blefe — cargas de interromper, blefe mordido devolve
carga. A escada podia falar a mesma língua:

- **DOBRAR:** uma vez por partida, qualquer um dobra o valor em pontos. O outro
  vê. Dobrar é dizer "eu tenho". Dobrar sem ter é blefe — e o rival pode recuar
  ou morder.
- **RECUAR:** desiste antes da virada 10 e perde só metade dos pontos (o rival
  ganha metade). Partida perdida termina em 3 minutos em vez de 7 → mais
  partidas por sessão → a escada anda → o jogador volta.

Vale como fase 2, depois que a fila estiver de pé. Mas é o que diferencia esta
ranqueada de qualquer outra.

---

## Ordem de obra

1. **UID de conta** (§0) — sem isso nada de prêmio faz sentido.
2. Separar sala × ranqueada; sala para de somar ponto (§1).
3. Fila por lista de sala Photon + janela que abre + jogar esperando (§5).
4. Força escondida com K decrescente, pontos, faixas com piso (§2, §3).
5. ~~Temporada de 14 dias, reset mole, prêmio pelo pico (§4).~~ **FEITO 2026-09-21.**
6. Primeira vitória do dia, missão, sequência, hora ranqueada (§6).
7. DOBRAR / RECUAR (§8).

Tudo que é número (K, janela da fila, pontos por faixa, prêmios, duração da
temporada) vai num `ranked_tuning.tres` — nada de const no código.

---

## Fontes

- [Designing matchmaking for non-gigantic communities — Joost van Dongen](http://joostdevblog.blogspot.com/2015/09/designing-matchmaking-for-smaller.html)
- [Design Multiplayer Game Matchmaking (janela que expande)](https://chiraghasija.cc/posts/design-multiplayer-game-matchmaking-system-design/)
- [So You Want to Use Glicko-2 for Your Game's Ratings](https://gist.github.com/gpluscb/302d6b71a8d0fe9f4350d45bc828f802)
- [Glicko rating system](https://en.wikipedia.org/wiki/Glicko_rating_system)
- [Clash Royale — Ranked / degraus dourados](https://clashroyale.fandom.com/wiki/Ranked)
- [League of Legends — pisos de tier e reset mole](https://wiki.leagueoflegends.com/en-us/Rank)
- [Marvel Snap — snap e recuo](https://blog.snap.untapped.gg/marvel-snap-wiki-snapping-retreating)
- [Marvel Rivals — reset de temporada](https://boostingmarket.com/blogs/marvel-rivals-rank-reset-explained/)
