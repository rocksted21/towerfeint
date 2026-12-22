# Notas de `scripts/ui/emote_catalog.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
emote_catalog.gd — a LISTA de provocações do jogo, e só a lista. Saiu de
dentro de emote_system.gd em 2026-09-02, quando os emotes viraram
desbloqueáveis: agora três lugares precisam ler o catálogo (o leque da
partida, o codex e o autoload Progression) e nenhum deles tem por que
carregar o motor de leque/popup junto.

O que ficou em emote_system.gd: o botão do dock, o leque, o cooldown e o
popup no meio da tela. O que veio pra cá: o texto, a cor e o id de cada
reação. Continua PURAMENTE COSMÉTICO — nenhum emote tem efeito na partida.

CUIDADO pra não confundir com o OUTRO sistema de provocação do jogo: os
banters automáticos do FEINT (Taunts.BLUFF_CANCEL_TAUNTS /
BLUFF_SURVIVED_TAUNTS em scripts/data/taunts.gd) são frases que o JOGO
solta sozinho; estas aqui o jogador escolhe e dispara.

─── ESCREVENDO UMA REAÇÃO NOVA ───
O texto é montado glifo a glifo pelo pack de fonte (ver PixelWordFont), que
tem A-Z, 0-9 e ! : , - . apenas. Não existe glifo de INTERROGAÇÃO — frase
com "?" perde o sinal e fica estranha, então as perguntas viram afirmação
("SÓ ISSO..." em vez de "SÓ ISSO?"). Acento pode: PixelWordFont.ACCENT_FOLD
rebaixa pro glifo base antes de montar.

Ordem = do mais "cumprimento" pro mais "provocação". `color` é uma CHAVE
(não um Color) porque as cores moram em VisualTheme e o leque da partida
resolve pelas constantes do próprio jogo.
visual_theme.gd não declara `class_name` (é um pedaço tirado do
arcane_feint_match.gd) — preload, igual faz o próprio match.
```

<a id="default-equipped"></a>
## `DEFAULT_EQUIPPED`

```
Os 4 que o jogador leva pra partida antes de mexer em qualquer coisa —
exatamente o leque que existia antes deste sistema, pra quem já jogava não
sentir nada mudar (ver Progression.equipped_emotes).

Array COMUM, não PackedStringArray: em GDScript o construtor de um
Packed*Array não é expressão constante (diferente de Color e Vector2, que
são — ver VisualTheme.BLUE), e um `const X := PackedStringArray([...])` não
chega a existir: quem tentar ler dá "Could not resolve external class
member". Quem precisa da versão empacotada chama default_equipped().
```

<a id="color-for"></a>
## `color_for`

```
Resolve a chave de cor contra a paleta do jogo. O leque da partida usa
game.BLUE/RED/GOLD/NEUTRAL, que são os MESMOS valores (ver
arcane_feint_match.gd, `const BLUE := VisualTheme.BLUE`) — então o codex,
que não tem partida nenhuma por perto, pode chamar isto direto.
```
