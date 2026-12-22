# Notas de `scripts/ui/turn_phase_dock_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="bloco-1"></a>
## `bloco-1`

```
Alpha da moldura no COMBATE. Baixo de propósito: quem diz "não é aqui" são
os botões apagados (decisão do usuário 2026-09-06 — "se apagar os botões na
fase do fight vai dar pra saber que não é pra usar skills lá"), a moldura só
não pode sumir a ponto do dock parecer desligado.
```

<a id="interrupt-border-width"></a>
## `interrupt_border_width`

```
─────────── MOLDURA PULSANTE DO INTERROMPER (o botão vivo do combate) ───────
Com o dock inteiro apagado, este é o ÚNICO botão que responde na fase de
combate — e é ele que ensina a mecânica sem tutorial. Ele não está
competindo com nada na tela; está competindo com a BATALHA acontecendo no
tabuleiro logo ao lado, que é muito mais chamativa.

2026-09-06, pedido do usuário depois de jogar: "deixar um pouco mais
destacado esse efeito pulsante do cancelar". Três mudanças, e as três na
mesma direção — o pulso ficou uma linha fina e educada demais:
  • a moldura engrossou (3 -> 4.5) e afastou do botão (3 -> 5);
  • o vale do pulso desceu (0.35 -> 0.12): o que chama o olho é a AMPLITUDE
    do movimento, não o brilho máximo — uma moldura entre 0.35 e 1.0 parece
    "acesa piscando", entre 0.12 e 1.0 parece "respirando";
  • ganhou HALO (interrupt_glow_*): anéis externos que crescem e apagam,
    como o halo do nome do herói no hino. É o que dá presença sem precisar
    de mais espessura na linha de dentro.
```
