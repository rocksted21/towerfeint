# Notas de `scripts/account/account.gd`

Nasceu em 2026-09-20, junto com a ranqueada (ver `docs/PLANO_ranqueada.md` §0)
e com a tarefa de painel `docs/TAREFA_conta_google.md`.

<a id="cabecalho"></a>
## `cabecalho`

```
QUEM É O JOGADOR, num lugar só.

Antes disto a identidade era o NOME DIGITADO: `PlayerProfile.my_account_key()`
devolvia o nome em minúsculas e era com ele que o `ranking.gd` fazia login de
convidado no LootLocker. Ou seja, qualquer pessoa que digitasse "lucian"
entrava na conta do Lucian — inofensivo enquanto o ranking estava desligado,
impossível de manter no dia em que a temporada dá prêmio.

O desenho novo: a CONTA é o jogador do LootLocker (`public_uid`), e
"Entrar com Google", "convidado" e — amanhã — Apple/Game Center são só PORTAS
que abrem a mesma conta. Trocar de porta não é trocar de sistema: por isso a
App Store depois é um arquivo novo em `scripts/account/`, e nada mais.

Quem manda na SESSÃO do LootLocker agora é este autoload, não o `Ranking`:
existe um `LootLockerClient` só, pendurado aqui, e o resto do jogo pega com
`Account.client()`. O `Ranking` virou o que ele sempre deveria ter sido — só a
regra de pontos.

ORDEM DE AUTOLOAD IMPORTA: `Account` lê `PlayerProfile` no `_ready`, então
precisa vir DEPOIS dele e ANTES de `Ranking` no project.godot.
```

<a id="login-google"></a>
## `login-google`

```
O LootLocker só aceita **id_token do Google** (`POST /game/session/google`,
campos game_key/id_token/game_version/platform/development_mode). Ele NÃO
aceita o "server auth code" que o Play Games entrega — trocar aquele código
por token é trabalho de servidor, e servidor a gente não tem.

Foi por isso que o login NÃO é pelo Play Games, embora a primeira conversa
tenha começado por ele: sem servidor, entrar por Play Games seria de novo
acreditar no que o cliente disse. O Credential Manager ("Entrar com Google")
resolve com UM toque, sem senha, e entrega um token que o LootLocker confere
de verdade.

Play Games continua bem-vindo DEPOIS, por cima: conquista, nuvem, ranking
nativo da Play. Só não como prova de identidade.
```

<a id="google-web-client-id"></a>
## `google-web-client-id`

```
É o cliente OAuth do tipo **Web**, não o Android — mesmo rodando no Android.
O Credential Manager pede o Web client ID; o cliente Android existe em
paralelo só pra casar package name + SHA-1 da assinatura.

E são DOIS Android: um com o SHA-1 da chave de upload (o .jks, pro APK que
você instala pelo cabo) e outro com o SHA-1 da chave de assinatura do app que
o Play Console mostra — o Google reassina o .aab com a dele. Cadastrar só a de
upload dá o bug clássico: funciona no seu aparelho, falha pra todo mundo que
baixa da loja.
```
