# TAREFA — conta de verdade (Entrar com Google)

Pré-requisito da ranqueada (ver `docs/PLANO_ranqueada.md` §0). Hoje a conta é o
nome digitado: quem escrever "lucian" entra no ranking do Lucian.

**Já está no código** (2026-09-20): autoload `Account` com as portas
(convidado + Google), sessão do LootLocker mudou de dono (era do `Ranking`),
e `ranking.gd` passou a usar `Account.key()` no lugar do nome.

**Falta:** os cliques abaixo (são seus, envolvem suas contas) e o plugin.

---

## 1. Google Cloud — as credenciais

1. Console do Google Cloud → projeto do jogo (ou um novo).
2. **Tela de consentimento OAuth**: External, nome do app, e-mail de suporte.
3. **Credenciais → Criar → ID do cliente OAuth → Android**, uma por chave:
   - package: `com.rocksted.towerfeint`
   - SHA-1 da chave de **upload** (o `.jks`) — pra testar o APK no cabo:
     `FB:30:B4:9D:EA:49:8C:14:14:96:90:23:0F:A6:DD:37:41:4E:5B:3A`
   - SHA-1 da **chave de assinatura do app** (o Google reassina com ela):
     `B6:BE:E5:E7:91:21:7E:CE:16:F5:AF:E6:F5:D5:1F:17:3C:57:31:C8`

   Os dois saem de `play.google.com/console/u/0/developers/6961236521863693229/app/4972715379680544157/keymanagement`
   (o de upload também confere com `keytool -list -v -keystore keystore/towerfeint-release.jks`).

   > **A pedra em que todo mundo tropeça:** o Google REASSINA seu .aab com a
   > chave dele. Se só cadastrar a de upload, o login funciona no seu aparelho
   > e falha para 100% de quem baixar da loja.

4. **Credenciais → Criar → ID do cliente OAuth → Web.** Esse é o
   `google_web_client_id`. O Credential Manager pede o **Web** client ID mesmo
   rodando no Android — não é engano.

## 2. LootLocker — o painel

1. Criar o jogo → Settings → API Keys → copiar a **game key**.
2. Platforms → **Google** → ligar e colar o **Web client ID** do passo 1.4.
3. Leaderboards → criar um do tipo **player** com a chave `ranking_pontos`.

## 3. Godot — o que eu preencho depois que você me passar

Em `tuning/ranking_tuning.tres` (Inspector, grupo **Conta**):

| campo | de onde vem |
|---|---|
| `game_key` | LootLocker → API Keys |
| `google_web_client_id` | Google Cloud → cliente OAuth **Web** |
| `development_mode` | `true` enquanto testa, `false` no lançamento |

## 4. O plugin

AssetLib → **Godot Google Sign-In** (NiqueWrld, Godot 4.2+, Credential
Manager). Exige gradle build no export Android — o `build_aab.sh` já liga no
clone; pro APK de teste tem que ligar no preset também.

Na primeira build Android, rodar uma vez `Account._google.descrever()`: ele
imprime os métodos e sinais REAIS do plugin. As listas em `door_google.gd` são
um chute educado até isso.

## 5. Play Games (depois, opcional)

Play Console → Play Games Services → criar o jogo, vincular o app, usar a
credencial **Android**. Serve pra conquista, ranking nativo e salvar na nuvem —
**não** pro login: sem servidor ele não entrega token que o LootLocker aceite.

---

## O que isto NÃO resolve

Continua sendo o cliente que diz quantos pontos tem. A conta passa a ser real
(o Google assina, o LootLocker confere); o placar só fica à prova quando for
o servidor a calcular — ver `docs/PLANO_ranqueada.md` §7.

## Contas velhas

O ranking local salvo por nome (`user://ranking.cfg`, seção `conta_<nome>`)
não é migrado: a chave agora é a conta. Como o `game_key` nunca foi preenchido,
não existe placar de verdade pra perder.
