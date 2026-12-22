extends RefCounted
## gm_gift.gd — DAR CRISTAIS na sala de amigo (2026-09-25). Só a conta GM do
## jogo vê o botão; cada toque manda GIFT_STEP cristais pro outro lado.
## ver docs/notas/ui__lobby__gm_gift.md#cabecalho

## Contas GM, pelo e-mail da conta já autenticada e salva pela porta E-MAIL.
## O acesso de teste não depende da sessão de rede durante o boot/offline.
const GM_EMAILS := ["leandro.rocksted@gmail.com"]
const GIFT_STEP := 100
## Teto por quadro recebido: um quadro forjado não vira um milhão de cristais.
const GIFT_MAX := 1000

static func is_gm() -> bool:
	return Account.provider == Account.EMAIL \
		and GM_EMAILS.has(Account.account_email.strip_edges().to_lower())

static func paint(ui: Dictionary) -> void:
	var gift: Button = ui.get("gift")
	if gift != null:
		gift.visible = is_gm() and Account.signed_in() and NetManager.has_remote_peer()

## Devolve quantos cristais saíram (0 = não é GM ou não tem ninguém na sala).
static func give() -> int:
	if not is_gm() or not Account.signed_in() or not NetManager.has_remote_peer():
		return 0
	NetManager.send_gift_crystals(GIFT_STEP)
	return GIFT_STEP

## Quem recebe: soma na carteira (o save sobe pra nuvem sozinho).
static func receive(amount: int) -> int:
	var clean := clampi(amount, 0, GIFT_MAX)
	Progression.grant_crystals(clean)
	return clean
