# Notas de `scripts/rituals/ritual_freeze.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ritual_freeze.gd — pedaço de ritual_system.gd (quebra de 2026-09-08): o
congelamento dramático (INTERROMPER, RELÍQUIA, LEILÃO), os cacos da barra
cancelada e o descongelamento. Acessado via game.ritual_system.<método> —
os métodos aqui continuam expostos como wrappers em ritual_system.gd pra
ninguém de fora precisar saber que o código foi dividido.
```

<a id="begin-dramatic-freeze"></a>
## `begin_dramatic_freeze`

```
Para o jogo inteiro por game.INTERRUPT_FREEZE_SECONDS (ou `seconds`, se
vier). Usa Engine.time_scale = 0 em vez de um "if congelado" espalhado pelo
código: assim TUDO para de uma vez, inclusive tweens e animações que não
passam pelo game._process. O áudio não é afetado por time_scale.
`kind` decide a cena que vai rodar por cima (cancel/dash/reveal/ultimate/
auction) — ver _update_freeze/_update_freeze_audio.
```

<a id="bloco-3"></a>
## `bloco-3`

```
TEM QUE SER AQUI, depois de freeze_until_ms/started_ms/kind/focus
escritos — senão o retrato de rede sai com a identidade nova do
congelamento mas sem o prazo, e o cliente nunca mais reconhece esse
congelamento como novo (ver NetMatch._apply_freeze_window).
```

<a id="begin-auction-payout"></a>
## `begin_auction_payout`

```
CENA DE PAGAMENTO DO LEILÃO (Rising Sun): o vencedor paga o próprio lance e
ele vai INTEIRO pro perdedor. Congela o mundo por ~4s e liga o rio de
moedas (ver auction_payout_scene.gd) — a conta do ouro já foi feita pelo
chamador, isto é só o teatro por cima.
```

<a id="bloco-5"></a>
## `bloco-5`

```
CARÊNCIA DE REDE: enquanto ela vale, NÃO se toca em Engine.time_scale —
nem no zero puro, nem na rampa (a rampa (1-t)² já derruba o tempo pra
~0,5 em poucos frames, devagar demais pro anúncio da pausa chegar a
tempo no cliente). Ver arcane_feint_match.begin_net_freeze_grace.
```

<a id="bloco-6"></a>
## `bloco-6`

```
PARADO — mas não MUDO. `Engine.time_scale = 0` também congela a
Fusion (roda num _process, delta 0 é tick nenhum). NetFreezePulse
devolve tempo normal por 1 quadro a cada ~0,4s, só no host online,
pra a conexão não morrer numa janela de decisão de 20s.
```
