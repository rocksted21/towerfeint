# Notas de `scripts/ui/comeback_lane_modal.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
comeback_lane_modal.gd — a janela de aviso do evento FAIXA DE VIRADA (ver
scripts/match/comeback_lane_system.gd, 2026-09-01).

2026-09-09: mesma passada do EventIntroModal — fonte do jogo (Press Start 2P)
e janela 600x300 (era 340x176) pro texto caber GRANDE. Atualizada em
2026-09-15: a faixa agora duplica os reforços das torres da zona adjacente,
mantendo as levas normais no campo central.

Mesma mecânica dos outros dois avisos de evento do jogo (LEILÃO! e CÉLULA DE
ENERGIA!, ver MatchUI._begin_dual_confirm): o jogo PARA
(Engine.time_scale = 0) e a janela explica. Duas diferenças, as duas por
pedido do usuário depois de jogar:

  1) Ao fechar, o tempo CONTINUA parado enquanto a câmera afasta e as
     fileiras novas nascem (ver ComebackLaneSystem.on_intro_confirmed).
  2) A última linha destaca que as duas rotas recebem tropas, explicando a
     pressão extra criada pela faixa.

O botão OK e o cronômetro de 7s convivem, e isso foi decidido jogando: o
aviso chegou a ficar sem prazo nenhum ("é pro time stop ficar até clicarem no
OK, senão ninguém lê nada"), e o próprio usuário desfez no mesmo dia — "se o
oponente quiser trollar, ele pode não dar OK e o jogo fica nisso pra sempre".
Quem clica sai na hora; quem não clica sai em 7s.

O TEXTO é curto de propósito, e isso custou uma reescrita: a primeira versão
tinha três frases explicando faixa, portal, herói, canalização e preço, e o
usuário não conseguiu ler nada ("o texto está gigante, resuma 3 ou 4x").
Sobraram três linhas de uma frase cada: ONDE abriu, que as torres da zona
duplicam reforços, e que campo e faixa nova continuam recebendo tropas.

Por que em CÓDIGO e não em scenes/ui/MatchHUD.tscn, onde moram os outros
dois: a cena da HUD é do usuário (regra do projeto — usuário faz a cena,
Claude faz o código). Pra não inventar uma aparência nova, o painel COPIA o
StyleBox e o Theme do ContestIntroModal que já existe na cena: se o usuário
repintar os avisos no editor, este acompanha sozinho.

Nasce uma vez em MatchUI._make_ui e fica escondido até o evento disparar.
```

<a id="line1"></a>
## `line1`

```
A direção sorteada é a informação que faz o jogador saber pra onde olhar
quando a câmera afastar — mas o TEXTO só é escrito na hora de mostrar (ver
MatchUI._show_comeback_lane_intro). O painel nasce junto com a HUD, muito
antes de o lado ser sorteado.
```
