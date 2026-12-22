# Notas de `scripts/ui/hero_select/anthem_loadout_row.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
anthem_loadout_row.gd — o seletor de HINO da janela de LOADOUT (ver
loadout_modal.gd). Gêmeo de ultimate_loadout_row.gd: o hino usa exatamente
a mesma moeda de desbloqueio do ultimate (vitórias com aquele herói, ver
ProgressionTuning.anthem_unlock_wins), e o usuário pediu 2026-09-02 pra
"encaixar as músicas na tela de cada herói pra metaprogressão" no mesmo
lugar que o ultimate já mora, não numa aba nova do Codex.

Mostra os hinos do herói selecionado; tocar num deles grava a escolha
(Progression + MatchConfig.player_anthem_index) e ela vai pra partida.
Continua UM hino por partida — variante é APRESENTAÇÃO (qual arquivo toca),
não escolha de "quantos".

─── O SLOT TRAVADO ───
A variante de índice 1 em diante custa VITÓRIAS COM AQUELE HERÓI. A 1ª
("hino padrão") é sempre livre. Mesma regra visual do ultimate: cadeado,
nome oculto, meta legível.

O DESENHO do cartão é MetaCard, a mesma peça do ultimate e do Codex
(2026-09-03) — antes disto havia uma terceira cópia de ~50 linhas aqui,
e era por isso que as telas iam divergindo. Ver meta_card.gd.
Sem arte própria de "hino" no projeto (nenhum pack tem nota musical) —
reaproveita o mesmo orbe do slot de ultimate em vez de puxar um ícone
estranho de outro pack só pra preencher espaço; a cor por herói (ver
HeroUltimates.color_for) já diferencia esta linha da de cima visualmente.
```

<a id="bloco-2"></a>
## `bloco-2`

```
UMA coluna, não duas (2026-09-08): são dois ou três cartões, e em duas
colunas o cartão fica com metade da largura da janela — estreito o
bastante pra "GIRO DE GORLAS" sair cortado em "GIRO DE G..." ao lado do
selo EQUIPADO (visto no teste desta tela). Em uma coluna o nome cabe
inteiro, que é o que o jogador precisa ler pra escolher.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Prévia: clicar num hino toca ele na hora, tomando a trilha do menu —
pedido do usuário 2026-09-04 ("qnd clicar no hino, para a música atual e
toca"). Mesmo play_hero_anthem que a partida usa (ver music_manager.gd),
então já corta a música do menu com o crossfade normal.
```
