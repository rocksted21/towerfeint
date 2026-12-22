# Notas de `scripts/ui/war_hero_banner.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
A PLACA "+1 HERÓI DE GUERRA" (2026-09-16). Acende quando uma tropa coroada
pontua no núcleo (ver match__war_hero.md). Não é modal de verdade: não pausa
o mundo nem pede clique — mexer em Engine.time_scale mata a Fusion no online
(ver CLAUDE.md), e uma pausa no meio do combate cortaria a torcida que a
coroa existe pra criar.

COMPOSIÇÃO (de trás pra frente)
  raios    fatias de luz dourada girando devagar atrás da coroa
  fita     miolo na cor do time (escurecida), bordas anguladas, pontas em
           rabo de andorinha dobradas pra trás, filetes de ouro, um brilho
           que atravessa uma vez; "HEROI DE GUERRA" em PressStart2P 22
  coroa    o PNG do CraftPix × 4 (múltiplo inteiro = pixel nítido), cai com
           quique, respira, sombra dura
  brilhos  estrelinhas em cruz piscando em volta
  +1       PressStart2P 48 em ouro, entra depois da coroa com estouro de
           tamanho (ScaledText — zoom, nunca font_size animado)

TEMPO
Relógio de PAREDE: banner_seconds (3.0) de pé + banner_close_seconds saindo
pra cima. Dois heróis pontuando juntos entram em FILA, um de cada vez.

GATILHO
Borda de subida de WarHero.scores(team). O primeiro quadro só decora o valor,
pra não anunciar nada ao entrar.

CAMADA
CanvasLayer 7 próprio (a placa do JUNTAR também usa 7): acima da HUD, abaixo
da guia (8), do TutorialLayer (9) e da tela de fim (10).
```

## atropelo de modais (2026-09-26)

A placa entrava quase junto do palco do LEVEL UP da Forja. Agora, com um palco
de névoa de pé (STAGE_KINDS: level up, evento, cancelamento, leilão, baú...),
a placa sai de cena na hora e volta pra frente da fila; a próxima só entra
`banner_stage_gap_seconds` (1s) depois que a névoa sai.
