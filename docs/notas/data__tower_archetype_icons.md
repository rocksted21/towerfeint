# Notas de `scripts/data/tower_archetype_icons.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_archetype_icons.gd — os 4 ícones de ARQUÉTIPO de torre (PORRADA /
ELITE / DISTÂNCIA / ESPECIAL) num Resource editável pelo Inspector.

Criado 2026-09-05 a pedido do usuário: "onde eu posso alterar os ícones da
dock esquerda? Que pasta estão esses arquivos, ou faça uma cena pra eu poder
alterar eles no editor". Não precisou de cena: abrir
res://tuning/tower_archetype_icons.tres no editor e arrastar um PNG pra cada
campo já troca o ícone em TODOS os lugares de uma vez.

─── ONDE ESSES 4 PNGs APARECEM ───
Trocar aqui muda os quatro juntos, que é o ponto:
  • botão do dock esquerdo em partida  (MatchUI._apply_archetype_icon)
  • selo da torre construída no mapa   (TowerBaseBadges._identity_icon)
  • cartão do loadout e do codex       (ProgressionCatalog.archetype_icon_path)
Era exatamente esse laço que o usuário pediu pra fechar: "se eu mudar o
ícone da dock esquerda, automaticamente tem que mudar esses ícones na barra
de tipo e nível de torre do mapa".

─── POR QUE HERO-AGNÓSTICO ───
Um jogo de arquétipo, não por herói (ver TowerStats.hero_button_icon, o
caminho antigo, que continua no código parado). Com a torre construída
carregando o mesmo símbolo do botão, arte por herói viraria quatro alfabetos
diferentes pro jogador aprender.

Campo vazio cai no PNG de reserva de TowerStats.ARCHETYPE_ICONS — dá pra
trocar um só e deixar os outros três como estão.
```
