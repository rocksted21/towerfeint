# Notas de `scripts/data/hero_ultimates.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_ultimates.gd — registro herói -> golpes disponíveis (nome do botão +
faixa na tela, script que executa o efeito e cor da assinatura). Mesmo
espírito de scripts/data/troop_behaviors.gd: "tropa especial ganha um
script próprio", aqui é "herói ganha um golpe próprio", ver
scripts/heroes/ultimates/*.gd. Nenhuma lógica de golpe aqui, só a tabela —
o motor mora em scripts/heroes/hero_ultimate_system.gd e a encenação em
scripts/heroes/hero_ultimate_stage.gd.

─── LOADOUT (2026-09-02) ───
Cada herói tem uma LISTA de golpes, não mais um só. O jogador escolhe qual
leva pra partida na tela de herói (ver scripts/ui/hero_select/
ultimate_loadout_row.gd) e a escolha vira MatchConfig.player_ultimate_index.
Continua UM ultimate por partida, com a mesma carga e o mesmo uso único —
a decisão do usuário foi "loadout na seleção", não dois botões no dock,
justamente porque o ultimate é a rede de segurança que impede a derrota e
dobrar isso seria mudança de balanço, não de conteúdo.

O índice 0 é sempre liberado. Do 1 em diante, o desbloqueio é por VITÓRIAS
COM AQUELE HERÓI (ver ProgressionTuning.ultimate_unlock_wins e
Progression.ultimate_unlocked).

─── ESCREVENDO O 2º ULTIMATE DE UM HERÓI ───
1. Crie a receita em scripts/heroes/ultimates/<heroi>_<golpe>.gd seguindo o
   CONTRATO documentado no cabeçalho de hero_ultimate_system.gd (as
   constantes TICK_COUNT/TICK_INTERVAL/... e on_entry/run_tick/on_finish).
2. Acrescente uma entrada na lista do herói aqui embaixo:
       {"id": "chuva_de_cinzas", "name": "CHUVA DE CINZAS",
        "script": preload("res://scripts/heroes/ultimates/infernal_ashes.gd"),
        "desc": "Uma linha curta pro codex e pro seletor."},
Não precisa mexer em mais nada: o seletor da tela de herói, o codex e o
cadeado com a meta aparecem sozinhos a partir daqui.

Campos por entrada:
  id      chave estável (vai pro save; renomear zera a escolha do jogador)
  name    o que aparece no botão e na faixa do golpe (fonte de glifo, ver
          PixelWordFont — sem "?" e sem acento que o pack não tenha)
  script  a receita
  desc    frase curta pro seletor/codex (opcional)
  color   cor da faixa (opcional; sem ela usa a assinatura do herói)
```

<a id="colors"></a>
## `COLORS`

```
Cor da faixa com o nome do golpe (ver HeroUltimateStage._build_overlay) — a
cor do EXÉRCITO dele, não a do time: a faixa é a assinatura do herói, e o
azul de time já está no contorno do sprite (ver shaders/hero_outline).
Também é a cor da moldura do card dele na tela de escolha (ver
scripts/ui/hero_select/hero_card.gd).
```
