# Notas de `scripts/ui/display_settings.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
display_settings.gd — autoload (ver project.godot [autoload]).

TELA CHEIA: a preferência do jogador + o atalho ALT+ENTER, num lugar só.
Pedido do usuário 2026-09-07: caixinha nas opções pra marcar/desmarcar, e
ALT+ENTER pra entrar/sair sem precisar abrir menu nenhum.

Mesmo molde de health_bar_settings.gd: ConfigFile PRÓPRIO, pra salvar tela
cheia não apagar volume nem iluminação.

POR QUE UM AUTOLOAD E NÃO CÓDIGO DENTRO DE options_screen.gd: o ALT+ENTER
tem que valer em QUALQUER tela (título, seleção, partida), com ou sem o
painel de opções aberto — igual ao ESC de menu_hotkey.gd. E a preferência
precisa ser aplicada no boot, antes de existir painel algum.
```

<a id="exclusive-fullscreen"></a>
## `exclusive-fullscreen`

```
2026-09-10: usuário reportou (com print) que ao dar Cmd+R no editor a tela
INICIAL ANTIGA (Title.tscn puro, sem logo/heróis/botão pílula — o que está
salvo no .tscn antes de title_screen.gd reconstruir tudo com UIKit) aparecia
por alguns frames, esticando, até virar a tela nova.

Causa: _fullscreen fica salvo em user://display_settings.cfg de sessão
anterior (ALT+ENTER), então todo boot já nasce em tela cheia. No macOS,
WINDOW_MODE_FULLSCREEN normal troca de Space do sistema com animação de
zoom — o SO tira uma "foto" da janela ANTES do title_screen.gd terminar de
trocar os nós (ainda com a tela .tscn crua) e estica essa foto durante a
transição. O aviso nativo "Modo de Jogo: Ativado... tela cheia" que aparece
junto confirma que é fullscreen de verdade, não só maximizar.

Troquei pra WINDOW_MODE_EXCLUSIVE_FULLSCREEN: no macOS troca de tamanho na
hora, sem abrir Space novo nem animar — não há mais "foto antiga" pra
esticar. Efeito colateral aceito: perde o Space dedicado do fullscreen
comum (não dá pra fazer swipe entre esse e outro app com gesto de 3 dedos),
mas ninguém pediu isso; o jogo é sempre a única coisa rodando na tela.

Também removidos, no mesmo commit, window/size/window_width_override e
window_height_override do project.godot [display] — com window/size/mode=2
(maximizado) eles não servem pra nada e faziam o Godot abrir a janela em
960×540 antes de maximizar (mesmo sintoma, causa menor, resolvido mas não
era a causa principal).

NÃO TESTADO AO VIVO (ver feedback_no_game_testing) — quem confirma que
sumiu é o usuário no próximo Cmd+R.
```
