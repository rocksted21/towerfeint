# lobby/gm_gift.gd

## cabecalho
Pedido de 2026-09-25: a conta ADM/GM (leandro.rocksted@gmail.com, porta
E-MAIL do LootLocker com sessão aberta) dá cristais pro outro jogador da sala
de amigo. Botão `+100 CRISTAIS` na linha da sala, só pro GM e só com alguém na
sala; cada toque = `GIFT_STEP`. Quem recebe soma via
`Progression.grant_crystals` (o save sobe pra nuvem sozinho).

2026-10-05: `is_gm()` reconhece a conta E-MAIL salva mesmo enquanto a
sessão está reconectando ou offline. Isso mantém o teste de Mykora e Aldran
disponível; dar cristais continua exigindo sessão aberta e outro jogador na
sala. Sair da conta ou trocar para outra conta remove o acesso GM. A seleção
escuta `Account.changed` e reavalia o palco e os botões após o login.

Rede: `MSG_GIFT_CRYSTALS` [amount] no NetManager (`_send_lobby`), teto de
`GIFT_MAX` por quadro no lado de quem recebe.

Limite honesto: quem recebe não confere a identidade de quem mandou (o relay não
conhece contas). Um cliente modificado conseguiria se dar cristais — o mesmo
risco de editar o save local, porque a carteira é local.
