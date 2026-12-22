# Notas de `scripts/account/door_guest.gd` e `door_google.gd`

As PORTAS da conta (ver `account__account.md#cabecalho`). Cada porta faz uma
coisa só: provar quem é o jogador. Quem abre sessão é o `Account`.

<a id="convidado"></a>
## `convidado`

```
Um id sorteado uma vez e guardado em `user://account.cfg`. Não é conta de
jogador: é conta de APARELHO. Reinstalou, virou outro convidado; trocou de
celular, perdeu tudo. Serve de piso pra PC, web e pra quem recusar a folha do
Google — e é o que mantém a partida offline funcionando com o ranking
desligado.

Enquanto ninguém entrou de verdade, `Account.key()` devolve `local:<uid>` com
prefixo, justamente pra nunca ser confundido com um id do LootLocker.
```

<a id="google"></a>
## `google`

```
Fala com o plugin de terceiro (Credential Manager) e devolve o id_token. Como
o plugin ainda NÃO estava instalado quando isto foi escrito, os nomes de
método e de sinal em `METODOS_*`/`SINAIS_*` são a primeira aposta de cada
papel, não a verdade.

`descrever()` imprime `get_method_list()` e `get_signal_list()` do plugin:
rodar UMA vez na primeira build Android e acertar as listas com o que sair.

`_recebedor()` existe porque o Godot recusa ligar um Callable com número de
argumentos diferente do sinal, e não dá pra saber de antemão se o plugin
emite o token com 0, 1 ou 2 argumentos — então há um recebedor por tamanho.

O prazo de `_esperar()` é desligado na saída de propósito: um `SceneTreeTimer`
sobrevivente entregaria "tempo esgotado" ao pedido SEGUINTE.
```

<a id="email"></a>
## `email` — a porta por E-MAIL E SENHA (White Label do LootLocker)

```
NASCEU EM 2026-09-22, e nasceu porque o Google NÃO FUNCIONOU. Nos dois
celulares de teste, com a mesma build assinada pela Play:
  • A7  -> [16] Account reauth failed (a conta do aparelho pede reautenticação)
  • LG  -> 10: [28444] Developer console is not set up correctly

Foi conferido, um por um, e está TUDO CERTO do lado do Google: pacote
com.rocksted.towerfeint nos dois clientes Android, SHA-1 da chave da Play
(B6:BE:E5:E7...) e da chave de upload (FB:30:B4:9D...) cadastrados, web client
id do jogo igual ao do projeto, consentimento em produção, branding completo,
e o plugin passa o client id certo pro Credential Manager. Erro diferente em
cada aparelho com a MESMA build = diferença de Google Play Services, e não há
o que consertar no nosso lado. Por isso a identidade base do jogo deixou de
ser o Google.

A PORTA: e-mail + senha, três chamadas REST (ver lootlocker_client.gd):
  1. /white-label-login/sign-up   (uma vez por jogador; senha de 8+ letras)
  2. /white-label-login/login     (confere a senha, devolve um token DE LOGIN)
  3. /game/v2/session/white-label (troca o token pela SESSÃO DE JOGO)
As duas primeiras não usam sessão e vão com o cabeçalho `domain-key`
(RankingTuning.white_label_domain_key, que NÃO é a game_key) e
`is-development` seguindo o development_mode.

POR QUE ESTA É A PORTA CERTA PRA MULTIPLATAFORMA: é HTTP puro. O mesmo código
roda em Android, iPhone, PC e web, sem plugin nativo nenhum — e é justamente
o plugin nativo que quebrou aqui. Google, Apple e Steam entram DEPOIS como
atalhos ligados à mesma conta do LootLocker.

FALTA LIGAR NO CONSOLE: White Label Login precisa ser habilitado no console do
LootLocker e a domain key copiada pro .tres. Com a chave vazia, o botão nem
aparece (Account.email_enabled) e o CONTA cai no Google, como antes.
```

<a id="email-repetido"></a>
## `email-repetido` — sign-up de e-mail que já tem conta

```
2026-09-24, conferido por curl: sign-up de e-mail que JÁ existe devolve 204
VAZIO (não 409) e NÃO troca a senha. O jogo tratava como sucesso e ia pro
login com a senha nova -> "E-MAIL OU SENHA ERRADOS" debaixo do CRIAR CONTA.
Agora: sign-up sem "id" no corpo = conta já existia; se o login falhar,
o recado vira "ESSE E-MAIL JÁ TEM CONTA" e a tela volta pro ENTRAR (onde
está o ESQUECI A SENHA). O reset também devolve 204 vazio — o e-mail sai
do LootLocker e costuma cair no SPAM.
```

<a id="teclado"></a>
## `teclado` — teclado de e-mail e de senha no celular

```
2026-09-24: os campos usavam o teclado PADRÃO do Android, com corretor e
sugestão ligados (tocar numa sugestão cola um espaço; o corretor troca
letra). Senha digitada no celular deixava de bater com a do PC. Agora
e-mail = KEYBOARD_TYPE_EMAIL_ADDRESS e senha = KEYBOARD_TYPE_PASSWORD
(sem corretor, sem sugestão, sem aprender a senha).
```

<a id="lembrar"></a>
## `lembrar` — por que o token fica guardado e a senha não

```
O login devolve um token ("remember"), e é ELE que vai pro user://account.cfg.
No boot seguinte, auto_sign_in troca esse token por uma sessão nova sem pedir
nada ao jogador. A senha nunca é guardada em lugar nenhum.

Token velho (expirou, ou a senha foi trocada em outro aparelho) NÃO é erro de
rede: cai pra convidado em silêncio, e a tela de conta pede a senha quando o
jogador for pra ranqueada.
```

<a id="ranqueada"></a>
## `ranqueada` — convidado não pontua

```
Pedido do usuário, 2026-09-22, literal: "eu nao quero que jogue ranqueada como
convidado..so cadastrado!!". Account.is_registered() é a pergunta única
(e-mail ou Google); o botão RANQUEADA do lobby consulta ela e, em vez de um
"não pode" seco, abre a tela de conta — a recusa e a solução no mesmo toque.

Sala de amigo e partida solo continuam livres pro convidado. O que a conta
protege é o PONTO, que é o que não pode morrer junto com o aparelho.
```

<a id="porta-unica"></a>
## `porta-unica` — o diagnóstico que fechou o caso do Google

```
RankingTuning.google_solo_button pula as duas portas do One Tap e vai direto no
botão. Serviu pra provar que o encadeamento das três tentativas não era a causa
(cada aparelho falha na SUA porta, com o SEU erro). Fica desligado; é bancada,
não regra de jogo. A trilha que a tela mostra quando dá "NÃO DEU"
(DoorGoogle.trilha) nasceu no mesmo dia e pelo mesmo motivo: sem cabo no
celular, era o único jeito de ver qual porta respondeu o quê.
```
