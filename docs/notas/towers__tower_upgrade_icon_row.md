# Notas de `scripts/towers/tower_upgrade_icon_row.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_upgrade_icon_row.gd — a dupla de botões do menu de uma torre sua:
EVOLUIR (real) e MENTIR (o blefe do mesmo upgrade). Substitui os dois
botões de texto que ficavam ali ("Upgrade Lvl 2" + "MENTIR: EVOLUIR • 40").

Criado 2026-09-07 a pedido do usuário ("menu de upgrade de torres está
defasado, vamos tirar esse menu e colocar ícone").

─── É UM BOTÃO DE DOCK, NÃO UM BOTÃO NOVO (2026-09-07, 2ª rodada) ───
Pedido do usuário depois do primeiro print: "está fora do padrão, faça
igual os botões das docks". Então este arquivo não inventa layout nenhum —
ele reproduz, à mão, exatamente o que MatchUI._style_dock_button monta nos
botões de arquétipo do dock esquerdo:
  ícone INTEIRO em cima  ·  chip escuro com o preço no canto superior
  direito  ·  tarja preta no rodapé com UMA palavra grande.
Reproduzir e não chamar: aquela função espera um Button que já vem do
MatchHUD.tscn com filhos NameLabel/CostLabel prontos, e estes nascem do
nada dentro do painel do menu. As MEDIDAS são as mesmas de propósito (tarja
de 25, chip -34/-4 × 4/26, contorno 5 no nome e 4 no preço) — é isso que faz
o menu parecer o dock, e é aqui que se olha se um dia o dock mudar.

─── O PREÇO EM CHIP ───
Primeiro print: "está ruim o gold ali, não dá pra ver direito, coloca uma
faixa atrás". É o mesmo problema que o dock já tinha resolvido — número
dourado com contorno sobre tarja escura, nunca solto por cima da arte.

─── DUAS ARTES DIFERENTES ───
A primeira versão usava o MESMO ícone nos dois botões, com a máscara
carimbada no canto do segundo. Saiu no mesmo print: "remove esse ícone
verde do feint, deixa apenas o ícone de feint, já é subentendido isso". E é
mesmo — a máscara já É o símbolo de mentir no dock direito, o jogador não
precisa que o botão soletre "mentir sobre ISTO AQUI"; o menu inteiro já é o
da torre que ele clicou.
```

<a id="real-tip"></a>
## `real_tip`

```
─── O REAL ───
Nunca apagado por ouro, de propósito: desde 2026-09-01 este botão também
AGENDA o upgrade seguinte enquanto o atual ainda está subindo ("com ouro
ou sem", ver tower_context_menu). Apagar por carteira aqui esconderia a
única ação que o jogador pode preparar justamente enquanto junta o ouro.

O NÍVEL DE DESTINO mora no tooltip e na linha de informação do menu
("Nv 1 · PORRADA · PÓLVORA", logo abaixo do título), não num carimbo em
cima do ícone: o "Lv2" da primeira versão era exatamente o "texto
minúsculo" que o usuário mandou tirar, e a tarja só cabe UMA palavra
grande. A palavra é o verbo, que é o que se está comprando.
```

<a id="dock-button"></a>
## `_dock_button`

```
Um botão no molde do dock: ícone inteiro, chip de preço no canto, tarja com
a palavra no rodapé. Ver o cabeçalho pra por que isto é escrito à mão em vez
de chamar MatchUI._style_dock_button.

`w`/`h`/`word_font` têm default no botão do menu de upgrade (dupla larga);
TowerBuildIconRow.build_pair passa medidas menores pra encaixar QUATRO
colunas do mesmo botão numa linha — pedido do usuário 2026-09-08: "use esse
botão pras [quatro], ações reais em cima e as de mentira abaixo".
```
