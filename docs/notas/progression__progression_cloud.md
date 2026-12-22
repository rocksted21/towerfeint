# Notas de `scripts/progression/progression_cloud.gd` e `progression_cloud_merge.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-09-24: o progresso (tutorial vencido -> Lumali, XP, vitórias, skins,
loadout) morava SÓ em `user://progression.cfg`. Celular novo ou reinstalar =
conta registrada voltava pra zero. Agora ele segue a conta de verdade
(`Account.is_registered()`: e-mail ou Google) no **Player Storage** do
LootLocker, chave `progressao`, valor = JSON (`JSON.from_native`, sem objetos).

- Entrou numa conta (Account.changed com public_uid novo): DESCE, junta com o
  do aparelho, grava no disco e SOBE a junção.
- Todo `ProgressionStore.save_to_disk()` emite `saved`; com a conta já
  juntada, sobe 3s depois (vários saves = uma subida).
- Nada sobe antes da primeira descida da sessão dar certo — senão o aparelho
  apagaria na nuvem o que veio de outro celular.
- Convidado: nada vai pra nuvem.

<a id="regras"></a>
## `regras` (junção)

- Contadores (xp, partidas, vitórias, ensinou, builds por torre, vitórias por
  herói): o MAIOR.
- Conquistas (`tutorial_won`): OU — feito uma vez, feito.
- Vistos e skins/cosméticos possuídos: UNIÃO.
- Escolhas (loadout, skins equipadas, emotes) e saldo de cristais: vale o save
  mais novo (`salvo_em` no .cfg, `saved_at` no JSON) — MAIS as compras de
  cristais que o save vencedor não tinha visto (ver `compras`).

Consequência aceita: progresso de convidado neste aparelho é somado à primeira
conta que entrar nele.

<a id="desce-antes-de-subir"></a>
## `desce-antes-de-subir` (2026-09-25)

Queixa: "gastei cristais em skins, fechei e abri, fiquei sem cristais e sem as
skins". Furo achado: a subida gravava o save DESTE aparelho por cima da nuvem
sem olhar o que estava lá. O editor no Mac fica logado na MESMA conta GM o dia
inteiro; qualquer save dele (fim de partida de teste) apagava da nuvem o que o
celular comprou depois da descida do Mac. Agora `_push` desce, junta
(`merge_into`) e só então sobe. O save da junção usa `_quiet` pra não agendar
outra subida.

Continua aberto: cristais seguem "o save mais novo inteiro" — dois aparelhos
gastando/ganhando na mesma conta ainda podem se sobrescrever no saldo.

<a id="dono-do-save"></a>
## `dono-do-save` (2026-09-25)

`ProgressionStore.owner_uid` (chave `dono` no .cfg) diz de qual conta é o save
do aparelho. Na descida, se o dono não é esta conta (convidado, aparelho limpo,
save antigo sem dono), a junção usa `prefer_remote`: saldo de cristais e
escolhas vêm da NUVEM mesmo que o save daqui seja mais novo. Posses (skins) e
contadores continuam somando/maior. Sem isto, jogar uma partida de convidado
depois do DESLOGAR e entrar de novo trocaria o saldo da conta pelo do convidado.

<a id="deslogar"></a>
## `deslogar` (2026-09-25)

Pedido dele: "quero ter tudo salvo na nuvem — formatar o PC/celular ou logar
em outro celular e ter minhas skins". O LootLocker (Player Storage) já é a
fonte; o `.cfg` do aparelho é cópia. DESLOGAR (`logout_and_forget`): desce,
junta, sobe e SÓ com o OK da nuvem sai da conta (`Account.sign_out`, antes do
reset pra o save limpo não subir) e zera o save do aparelho com
`save_to_disk(false)` (saved_at 0 = a nuvem vence ao entrar de novo). Sem
internet: não sai, não apaga, avisa.

<a id="compras"></a>
## `compras` (2026-09-25) — cristal PAGO nunca some

Com a venda de cristais por dinheiro de verdade (ver
`docs/notas/shop__crystal_shop.md`), "o save mais novo vence o saldo" podia
apagar uma compra: aparelho A compra, aparelho B (mais novo, sem ter descido)
sobe o saldo dele por cima. Agora `ProgressionStore.crystal_purchases` guarda
token da Play -> cristais e a junção faz:

- tokens = UNIÃO dos dois lados;
- o saldo continua sendo o do save vencedor (mais novo), MAIS a soma das
  compras que só o perdedor conhecia — o saldo vencedor nunca as contou.
- `prefer_remote` (save de convidado/outra conta): as compras vêm SÓ da nuvem;
  compra de outra conta nunca entra nesta.

O ganho por partida continua na regra antiga (o mais novo vence) — só o que foi
pago tem garantia.

Build ANTIGA (APK de antes da LOJA) não conhece `crystal_purchases`: o save que
ela sobe vem SEM o campo. Nesse caso a junção não soma nada — o saldo dela
desceu de uma nuvem que já contava as compras, e somar de novo dava cristal em
dobro (achado 2026-09-25, antes de acontecer). O livro local fica como está.

