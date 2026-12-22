# Notas de `scripts/ui/hero_select/ultimate_loadout_row.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ultimate_loadout_row.gd — o seletor de ULTIMATE da janela de LOADOUT (ver
loadout_modal.gd). Mostra os golpes do herói lado a lado; tocar num deles
grava a escolha (Progression + MatchConfig.player_ultimate_index) e ela vai
pra partida.

Continua UM ultimate por partida — o loadout troca QUAL, não QUANTOS
(decisão do usuário 2026-09-02: dois botões simultâneos no dock dobrariam a
rede de segurança do herói, que é mudança de balanço e não de conteúdo).

─── O SLOT TRAVADO ───
Golpe do índice 1 em diante custa VITÓRIAS COM AQUELE HERÓI (ver
ProgressionTuning.ultimate_unlock_wins). Mesma regra visual das variantes de
torre travadas: cadeado, nome oculto, meta legível.

Enquanto um herói ainda não tiver a 2ª receita escrita (ver o cabeçalho de
HeroUltimates, "ESCREVENDO O 2º ULTIMATE DE UM HERÓI"), o slot aparece
mesmo assim como PROMESSA, controlado por
ProgressionTuning.show_upcoming_ultimate_slot. Ele diz a meta e nada sobre
o conteúdo — e some sozinho no dia em que a receita entrar na tabela,
porque aí ele vira o slot de verdade.

─── QUEM DESENHA O SLOT ───
MetaCard (2026-09-03): o desenho do cartão saiu daqui e virou peça
compartilhada com o Codex, porque as duas telas tinham cópias do mesmo
cartão e foram divergindo — ver o cabeçalho de meta_card.gd.
Ícone do slot liberado: o mesmo orbe do botão de ultimate dentro da partida
(ver HeroUltimateSystem.BUTTON_ICON). Não existe arte por golpe no projeto,
e inventar uma diferente aqui só faria o jogador procurar na partida um
ícone que não existe lá.
```

<a id="ready"></a>
## `_ready`

```
Montado no _ready (e não no _init) porque quem cria esta linha é o
LoadoutModal, que a adiciona na cena e só DEPOIS diz qual herói mostrar —
`show_hero` chamado antes disso apenas guarda o id e espera.
O TÍTULO da seção não é desenhado aqui: quem desenha o cabeçalho da coluna
é o LoadoutModal, que sabe qual categoria a trilha está mostrando — ver
loadout_modal.gd.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Grade de 2 colunas, e não HFlowContainer (2026-09-03): o flow empilhava
cartões de largura fixa e deixava sobra à direita, e com um cartão de
altura diferente do vizinho a linha saía torta. A grade dá colunas de
largura igual e os cartões, elásticos, preenchem a janela inteira.
UMA coluna, não duas (2026-09-08): são dois ou três cartões, e em duas
colunas o cartão fica com metade da largura da janela — estreito o
bastante pra "GIRO DE GORLAS" sair cortado em "GIRO DE G..." ao lado do
selo EQUIPADO (visto no teste desta tela). Em uma coluna o nome cabe
inteiro, que é o que o jogador precisa ler pra escolher.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Sem descrição do golpe quando já liberado (pedido do usuário
2026-09-02: "redundante, o próprio nome já explica" —
HeroUltimates.desc_for só entra quando TRAVADO, onde a frase é a META
de desbloqueio, não a explicação do efeito). desc_for continua
existindo pro codex, que é lugar de catálogo.
```
