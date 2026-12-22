# Notas de `scripts/ui/hero_select_online_sync.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_select_online_sync.gd — o que a tela de personagens faz quando ainda
existe uma sessão online viva por baixo dela (fluxo pós-partida):
sincronizar a escolha dos dois lados sem passar pelo lobby de novo, e
cortar a sessão de verdade só quando alguém aperta VOLTAR.

Pedido do usuário (2026-09-04): depois do apito final os dois jogadores
caem aqui sozinhos, sem botão de revanche — ver net_endgame.gd. Esta tela
vira o "aperto de mão": quem aperta JOGAR primeiro espera o outro escolher;
quando os dois escolheram, a partida recomeça direto, sem tela de conexão
nenhuma (a sala da Fusion nunca caiu — NetManager é autoload). Só o VOLTAR
desta tela derruba a sala de verdade.

─── POR QUE ISTO REPETE O LOBBY EM VEZ DE SÓ TROCAR DE CENA ───
A primeira versão fazia cada lado chamar change_scene_to_file("cena2.tscn")
por conta própria assim que os dois estavam prontos. Parecia funcionar e
montava DUAS PARTIDAS DIFERENTES: quem decide herói vermelho, mapa,
sistemas completos e handicap é o HOST, num payload só (MatchConfig.
net_payload / NetManager.start_match) — o cliente que monta o tabuleiro com
os próprios valores começa com outro herói inimigo e outro mapa que o host,
e o retrato do host chega em cima de um mundo que não bate. Pior:
hero_select._on_play_pressed sorteia `ai_hero` aleatório antes de chamar
mark_ready(), então o host jogaria contra um herói sorteado em vez do que o
convidado escolheu.

Então o caminho é EXATAMENTE o do lobby, só sem a tela:
  1. os dois lados anunciam "escolhi" (send_endgame "ready"), e o cliente
     manda junto o herói/ultimate dele (send_client_hero, mesmo canal do
     lobby);
  2. o HOST, quando os dois estão prontos, escreve o herói do convidado em
     MatchConfig.ai_hero e dispara NetManager.start_match(net_payload());
  3. `match_starting` chega nos DOIS lados e é ele quem troca de cena — o
     cliente aplicando apply_net_payload antes, igual lobby_screen.
```

<a id="peer-hero-id"></a>
## `_peer_hero_id`

```
Herói/ultimate que o CONVIDADO anunciou. Guardado em vez de escrito direto
em MatchConfig porque hero_select._on_play_pressed sorteia `ai_hero` no
instante do clique — o que chegou antes seria jogado fora. Aplicado só na
hora de montar o payload (ver _start_if_both_ready).
```

<a id="bloco-3"></a>
## `bloco-3`

```
Recados que podem ter chegado ANTES desta tela existir (ver os
trincos post_match_* em NetManager._fusion_endgame/_fusion_client_hero):
o outro lado escolhe primeiro e aperta JOGAR enquanto este lado ainda
está saindo da partida. Sem ler o trinco aqui, o "ready" dele teria
caído num sinal sem ouvinte e os dois esperariam pra sempre.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Mesmo canal que lobby_screen._send_client_state usa ao conectar: sem
o herói, o host montaria a partida contra o sorteio aleatório dele
(hero_select._on_play_pressed) em vez do personagem que o convidado
acabou de escolher aqui.

O PERFIL (send_client_profile) não se repete: iniciante/veterano e o
"aceito jogar simplificado" já foram acertados no lobby e valem pra
sala inteira — MatchConfig.run_full_systems/veteran_handicap_team
continuam com o que o host decidiu lá, e é isso que volta no payload.
```

<a id="leave-session"></a>
## `leave_session`

```
VOLTAR desta tela é a única saída que derruba a sala de verdade — ver
cabeçalho. Seguro chamar mesmo fora de uma sessão (primeira vez na tela,
antes de qualquer lobby): NetManager.stop() não faz nada se não havia nada
pra derrubar.
```
