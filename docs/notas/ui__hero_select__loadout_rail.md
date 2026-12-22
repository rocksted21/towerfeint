# Notas de `scripts/ui/hero_select/loadout_rail.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
loadout_rail.gd — a TRILHA de categorias da janela de LOADOUT: a coluna da
esquerda com TROPAS / TORRES / ULTIMATES / HINO / EMOTES (2026-09-08).

─── O QUE ELA SUBSTITUIU, E POR QUÊ ───
Até aqui as cinco categorias eram uma SANFONA: cinco pílulas do tamanho da
janela, empilhadas, e abrir uma ESCONDIA as outras quatro (era a única
forma de o conteúdo caber na altura). Duas queixas do usuário, no mesmo
print (2026-09-08):
  · "tá muito feio, não é intuitivo" — a janela inteira era uma pilha de
    cinco botões iguais, sem arte, sem conteúdo à vista;
  · "clico em TROPAS e troca instantaneamente pro menu das tropas, que é
    quase igual à tela anterior... às vezes eu até acho que não mudou de
    tela" — com as irmãs sumindo, entrar numa seção repintava a janela
    inteira com outra pilha de pílulas iguais.

A trilha resolve as duas de uma vez porque ela NUNCA SOME: escolher uma
categoria muda só a coluna da direita, e a esquerda continua na tela
dizendo onde o jogador está e o que mais existe. Não há "outra tela" pra
confundir com esta — é sempre a mesma, com um lado trocando.

Cabe na altura porque a categoria virou um bloco ESTREITO (206px) em vez de
uma faixa da largura da janela: cinco deles ocupam uma coluna, e sobra a
janela inteira pro conteúdo — que é o que estava faltando na tela.
```

<a id="icon-dir"></a>
## `ICON_DIR`

```
Ícones: todos do MESMO conjunto de linha do pack de UI
(ui/mobile-ui/Textures/Buttons/Icons), recoloridos pelo shader do kit. Um
conjunto só, de propósito — misturar ícone de linha com a pixel-art pintada
das torres na mesma coluna faria cinco itens de cinco lugares diferentes.
```
