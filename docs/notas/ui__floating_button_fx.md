# ui__floating_button_fx.gd — a vida dos botões soltos

Extraído em 2026-09-18 de `speed2x_button_fx.gd`, quando o botão de VENDER
pediu a mesma animação: *"faça efeito tb ao passar o mouse em cima ou clicar,
tá ruim assim estático... o speed2x tem movimento, veja como ele funciona,
faça igual pra ficar padrão"*.

## cabecalho

Três estados, e só três:

- **hop em loop** (`set_pulsing`) — sobe esticando, desce achatando, feito
  mola. Quer dizer "estou ligado, esperando você". No 2x é o voto aceso; no
  VENDER é o modo armado ("agora toque numa torre").
- **hover** — cresce 12% e clareia. O som vem de `MatchUI._add_ui_hover_sound`,
  não daqui.
- **flash** — hop maior de um tempo só, no clique (ou quando o parceiro
  confirma o 2x). Termina devolvendo o botão pro estado anterior.

## flash manda no botão

O defeito da 1ª versão: o `tick` chamava o flash e, logo em seguida, ligava o
hop — dois tweens brigando pela mesma `position:y`, e a confirmação sumia. Por
isso `_flashing`: um `set_pulsing` pedido durante o flash fica guardado em
`_pulse_after_flash` e entra quando ele acaba.

## cor

`set_base_color` é do DONO do botão (apagado sem torre, quente quando armado,
branco no normal). O hover multiplica em cima dela em vez de sobrescrever —
senão o botão voltava pro branco ao tirar o mouse, perdendo o "apagado".
