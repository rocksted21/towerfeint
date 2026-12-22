# Notas de `scripts/ui/screen_wake.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
screen_wake.gd — autoload (ver project.godot [autoload]).

PROBLEMA: o celular apaga a tela sozinho depois de ~30s sem toque. Na fase de
decisão o jogador fica parado olhando o combate, sem encostar no vidro — e a
tela apaga no meio da partida.

DOIS CAMINHOS, porque são dois sistemas diferentes:

1) Nativo (APK / desktop): DisplayServer.screen_set_keep_on(true). É o mesmo
   que a opção de projeto display/window/energy_saving/keep_screen_on, que já
   vem ligada por padrão no Godot — a chamada aqui é o cinto de segurança, pra
   valer mesmo se alguém desmarcar a opção. No Android isso vira a flag
   FLAG_KEEP_SCREEN_ON; não precisa de permissão no manifesto.

2) Web (que é como o jogo é jogado no celular hoje, ver
   docs/notas/... export web): screen_set_keep_on NÃO faz nada no navegador.
   Quem segura a tela ali é a Screen Wake Lock API do próprio navegador —
   navigator.wakeLock.request('screen'). Por isso o trecho de JS.

POR QUE O JS É ASSIM:
- O navegador SOLTA a trava sozinho toda vez que a aba sai de foco (trocar de
  app, bloquear o aparelho). Ao voltar ela NÃO volta sozinha — daí o
  visibilitychange pedindo de novo.
- O pedido só é aceito com a aba visível; com a aba escondida a promessa é
  rejeitada. O .catch vazio engole isso de propósito.
- iOS Safari só tem wakeLock a partir do 16.4, e alguns navegadores querem um
  gesto do usuário antes de liberar. Por isso o pedido também é refeito no
  primeiro touchend/click. Onde não existe wakeLock, o trecho não faz nada e
  não quebra — a tela apaga como apagava antes.
- A guarda window.__tfWakeLock evita empilhar listener se o eval rodar duas
  vezes (recarga da cena/autoload).
```
