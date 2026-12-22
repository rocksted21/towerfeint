# Notas de `scripts/ui/lobby/lobby_hero_picker.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
Botão HERÓI na sala de amigo (2026-09-24). Pedido dele: "precisamos ter um
botão de HEROI pra clicar ali e escolher o herói ali, pq senão tem que ficar
sempre recriando a sala pra mudar de herói".

ONDE: painel da sala aberta (LobbyLayout._current_room), logo abaixo de
VOCÊ/OUTRO. Aparece pros dois lados, host e convidado.

A JANELA é a própria tela de seleção (pedido dele: "usa o layout da tela
de seleção normal, só reaproveite"): HeroStage à esquerda, com BUILDS e
SKINS, e HeroRoster à direita, sobre a mesma tinta de fundo. Embaixo da
fileira, ← VOLTAR e ESCOLHER no lugar de JOGAR/ONLINE. Tocar num retrato só
sobe ele pro palco; ESCOLHER sela. Trancado apaga o ESCOLHER.
BUILDS/SKINS abrem LoadoutModal/SkinsModal novos por cima e são liberados
ao fechar; ao fechar, a build do herói atual é regravada e o convidado
reenvia o estado pro host.

O QUE GRAVA: o mesmo que hero_select._select — herói, ultimate, hino e
build de tropas do herói escolhido.

REDE: convidado reenvia _send_client_state (herói + ultimate) e o host
atualiza MatchConfig.ai_hero em _on_client_hero_received. O herói do host
não precisa viajar agora: ele vai no payload do COMEÇAR (net_payload).
```

<a id="retrato-e-o-botao"></a>
## `retrato-e-o-botao`

```
2026-09-24, mesmo dia do botão: "vamos tirar o botão 'HERÓI: nome do herói'
e deixar pra clicar em cima do herói ali pra trocar de herói".

O botão de texto saiu de LobbyLayout._current_room; o retrato da esquerda
(meu herói) virou um Button flat com o mesmo callback `on["hero"]`. O
retrato do oponente NÃO é clicável. LobbyLayout.set_hero (que só trocava o
texto) saiu junto; quem repinta agora é set_hero_portraits.
```

```
2026-09-24, 2ª rodada: "quando eu entro na sala e clico no meu boneco não
abre, tenho que clicar no do P1" (duas instâncias, sem partida antes). O meu
retrato ficava SEMPRE à esquerda — pro convidado (P2) o "lado dele" é a
direita. Virou tela de VS: P1 (host) à esquerda e P2 à direita nas DUAS
janelas; os dois são Button (_portrait_button) e só o meu (meta "mine")
recebe mouse e abre a seleção.
```

## Porta da RANQUEADA (2026-09-29)
Tocar RANQUEADA no lobby abre esta mesma janela (conta checada antes), com
JOGAR RANQUEADA no lugar do ESCOLHER. O toque grava o herói (`apply`) e só
então vai pra `Ranked.tscn` — `on_pick` roda mesmo sem troca de herói.
VOLTAR fecha e fica no lobby. DESLIGADO 09-29: `RANKED_PICKS_HERO := false` no lobby_screen.gd.
