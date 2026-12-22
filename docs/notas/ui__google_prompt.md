# Notas de `scripts/ui/account/google_prompt.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
O convite do PRIMEIRO BOOT (2026-09-20). Não é tela de cadastro: não tem
campo, não tem senha, não tem "criar conta". São dois botões.

Ele decide sozinho se nasce — `Account.should_offer_google()`. No Mac, na web
e em qualquer aparelho sem o plugin a porta não existe, então o convite nunca
aparece e ninguém vê uma promessa que o jogo não cumpre.

Pergunta UMA vez. "Agora não" também é resposta e fica salva: o convite não
pode virar pedágio toda vez que o jogo abre. Quem recusou entra pelo botão
(ainda a fazer, na tela ONLINE).

Recusar não trava nada: o convidado continua valendo e o jogo segue. A única
coisa que o convidado não dá é permanência — é conta de aparelho, não de
pessoa. O texto do convite é exatamente isso, em três palavras.
```

<a id="onde-perguntar"></a>
## `onde-perguntar`

```
ONDE PERGUNTAR (mudado no mesmo dia em que nasceu, 2026-09-20).

Nasceu no primeiro boot e durou um teste. Ideia dele, e está certa: no boot o
pedido não tem motivo. A pessoa acabou de abrir o jogo, não sabe o que é
ranqueada e não tem nada pra perder — então clica AGORA NÃO no automático, e
aí você gastou a única pergunta que tinha.

Agora o convite mora na tela ONLINE, que é onde existe ranking pra guardar:
o pedido se explica sozinho. E quem só joga contra a máquina nunca é
incomodado.

Quem disse AGORA NÃO entra pelo botão CONTA, no cabeçalho da mesma tela. Esse
botão só existe enquanto a conta for de convidado.
```
